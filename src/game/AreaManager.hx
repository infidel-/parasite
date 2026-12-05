// area event manager - timer-related stuff, spawn stuff, despawn stuff, etc

package game;

import ai.AI;
import objects.AreaObject;

class AreaManager extends _SaveObject
{
  var game: Game;
  var _list: List<AreaEvent>;
  var lastEventID: Int;

  var area(get, null): AreaGame; // current area link

  public function new(g: Game)
    {
      game = g;

      _list = new List<AreaEvent>();
      lastEventID = 1;
    }

// called after loading
  public function loadPost()
    {
      for (ev in _list)
        if (ev.aiID >= 0)
          ev.ai = area.getAIByID(ev.aiID);
    }

  public function debugInfo(buf: StringBuf)
    {
      if (_list.length > 0)
        buf.add('<hr>');
      for (e in _list)
        buf.add(e.type + ': ' + e.turns + '<br>');
    }

// add event originating from x,y, returns it
// NOTE: params must be serializable!
  public inline function add(
      type: _AreaManagerEventType, x: Int, y: Int,
      turns: Int, ?params: _SaveObject = null): AreaEvent
    {
      var e: AreaEvent = {
        id: lastEventID++,
        ai: null,
        objectID: -1,
        details: null,
        type: type,
        x: x,
        y: y,
        turns: turns,
        params: params
      };
//      Const.p(game.turns + ': AreaManager.add(): ' + e);

      _list.push(e);
      return e;
    }


// add event by type originating from this object
  public inline function addObject(o: AreaObject, type: _AreaManagerEventType,
      turns: Int)
    {
      var e: AreaEvent = {
        id: lastEventID++,
        ai: null,
        objectID: o.id,
        type: type,
        x: -1,
        y: -1,
        details: null,
        turns: turns,
        params: null,
      };
 //     Const.p(game.turns + ': AreaManager.addObject(): ' + e);

      _list.push(e);
    }



// add event by type originating from this ai
  public inline function addAI(ai: AI, type: _AreaManagerEventType, turns: Int)
    {
      var e: AreaEvent = {
        id: lastEventID++,
        ai: ai,
        objectID: -1,
        type: type,
        x: ai.x,
        y: ai.y,
        details: '' + ai.reason,
        turns: turns,
        params: null,
      };
//      Const.p(game.turns + ': AreaManager.addAI(): ' + e);

      _list.push(e);
    }

// returns true if there is this event from this ai
  public function hasAI(ai: AI, type: _AreaManagerEventType): Bool
    {
      for (e in _list)
        if (e.ai == ai && e.type == type)
          return true;
      return false;
    }


// clean old events on leaving area
  public function onLeaveArea()
    {
      _list.clear();
    }


// area manager new turn
  public function turn()
    {
      for (e in _list)
        {
          // turns counter
          e.turns--;
          if (e.turns > 0)
            continue;

          // if ai origin is dead now, we skip this event
          if (e.ai != null && e.ai.state == AI_STATE_DEAD)
            {
              _list.remove(e);
              continue;
            }

          // if object origin is not in area now, we skip this event
          var o = (e.objectID >= 0 ? area.getObject(e.objectID) : null);
          if (e.objectID >= 0 && o == null)
            {
              _list.remove(e);
              continue;
            }

          // paralyzed caller cannot phone/radio: postpone the call until the effect ends
          if (e.ai != null &&
              (e.ai.effects.has(EFFECT_PARALYSIS) ||
               e.ai.effects.has(EFFECT_SLEEP)) &&
              (e.type == AREAEVENT_CALL_LAW ||
               e.type == AREAEVENT_CALL_BACKUP ||
               e.type == AREAEVENT_CALL_TEAM_BACKUP))
            {
              e.turns = 1;
              continue;
            }

          // run this event
//      Const.p(game.turns + ': AreaManager.run(): ' + e.id + ' ' + e.type);

          switch (e.type)
            {
              // someone called the law
              case AREAEVENT_CALL_LAW:
                onCallLaw(e);
              // law enforcement in area is alerted
              case AREAEVENT_ALERT_LAW:
                onAlertLaw(e);
              // law arrives
              case AREAEVENT_ARRIVE_LAW:
                onArriveLaw(e);
              // police/security/army called for backup
              case AREAEVENT_CALL_BACKUP:
                onCallBackup(e);
              // backup arrives
              case AREAEVENT_ARRIVE_BACKUP:
                onArriveBackup(e);
              // team called for backup
              case AREAEVENT_CALL_TEAM_BACKUP:
                onCallTeamBackup(e);
              // team backup arrives
              case AREAEVENT_ARRIVE_TEAM_BACKUP:
                onArriveTeamBackup(e);
              // object decay
              case AREAEVENT_OBJECT_DECAY:
                onObjectDecay(o);
              // cultist help arrives
              case AREAEVENT_ARRIVE_CULTIST:
                game.cults[0].onArriveCultist(e);
            }
          _list.remove(e);
        }
    }

// event: attack noise (called immediately)
  public function onAttackNoise(attacker: Attacker, target: AttackTarget)
    {
      var radius = (attacker.weapon.isRanged ?
        AI.HEAR_DISTANCE : AI.VIEW_DISTANCE);
      if (area.info.isSmall == true)
        radius *= 2;
      // only NPCs on both ends make an NPC fight
      var reason = (target.type == TARGET_AI ?
        AI.witnessReason(target.ai) : REASON_WITNESS);
      if (reason == REASON_NPC_FIGHT)
        reason = AI.witnessReason(attacker.ai);
      var tmp = area.getAIinRadius(attacker.x, attacker.y, radius, false);
      for (ai in tmp)
        {
          // skip attacker hearing own shot
          if (ai == attacker.ai)
            continue;
          // same-cult listeners ignore: prevents friendly-fire noise from
          // dragging cultists to chase each other (law/cops keep helping
          // each other so noise propagates among them)
          if (attacker.ai != null &&
              ai.isSameCult(attacker.ai))
            continue;
          if (ai.isAggressive)
            ai.onHearNoise(attacker.x, attacker.y, reason);
          else if (ai.state == AI_STATE_IDLE ||
              ai.state == AI_STATE_MOVE_TARGET)
            ai.setState(AI_STATE_ALERT, reason);
        }
    }

// event: civilian calls the law
  function onCallLaw(e: AreaEvent)
    {
      // attached parasite can stop phone/radio calls
      if (game.player.difficulty == UNSET ||
          game.player.difficulty == EASY)
        {
          if ((game.player.state == PLR_STATE_HOST &&
                game.player.host == e.ai) ||
              (game.player.state == PLR_STATE_ATTACHED &&
               game.playerArea.attachHost == e.ai))
            {
              game.log(T('You have managed to stop {ai:the} from calling the authorities.', { ai: e.ai }));
              return;
            }
        }

      // pick reason and area alertness/group prio points
      var sdetails;
      var apts = 0;
      var pts = 0;
      if (e.details == '' + REASON_HOST)
        {
          sdetails = 'a suspicious individual';
          apts = 5;
          pts = 2;
        }
      else if (e.details == '' + REASON_BODY)
        {
          sdetails = 'a dead body';
          apts = 10;
          pts = 0;
        }
      else if (e.details == '' + REASON_WITNESS)
        {
          sdetails = 'an attack';
          apts = 5;
          pts = 1;
        }
      else if (e.details == '' + REASON_DAMAGE)
        {
          sdetails = 'an attack';
          apts = 10;
          pts = 2;
        }
      else if (e.details == '' + REASON_NPC_FIGHT)
        {
          sdetails = 'a fight';
          apts = 5;
          pts = 1;
        }
      else
        {
          sdetails = 'wild animal sighting';
          apts = 5;
          pts = 1;
        }

      game.scene.sounds.play('ai-phone', {
        x: e.ai.x,
        y: e.ai.y,
        canDelay: true,
        always: false,
      });
      // high crime area has a chance of not responding
      if (area.highCrime && Std.random(100) < 80)
        {
          log(Const.capitalize(area.info.lawType) +
            ' has received reports about ' + sdetails +
            '. Units were not dispatched.');
          return;
        }
      log(Const.capitalize(area.info.lawType) +
        ' has received reports about ' + sdetails +
        '. Dispatching units to the location.');

      // raise group priority, an NPC fight is not the parasite's doing
      if (e.details == '' + REASON_NPC_FIGHT)
        game.group.skipPriority(pts);
      else game.group.raisePriority(pts);

      if (game.playerArea.hears(e.ai.x, e.ai.y))
        {
          if (game.player.skills.getLevel(KNOW_SOCIETY) < 5)
            e.ai.log(T('{ai:The} calls someone!', { ai: e.ai }));
          else e.ai.log(T('{ai:The} calls {law, select, security{the security} other{the police}}!', {
            ai: e.ai,
            law: area.info.lawType,
          }), COLOR_ALERT);
        }

      // increase area alertness
      area.alertness += apts;

      // alert all police already in area (NPC trouble leaves the parasite out of it)
      var alert = add(AREAEVENT_ALERT_LAW, e.ai.x, e.ai.y, 2);
      if (e.ai.isNPCTrouble)
        alert.details = '' + REASON_NPC_FIGHT;

      // move on to arriving
      add(AREAEVENT_ARRIVE_LAW, e.ai.x, e.ai.y, area.info.lawResponseTime);
    }

// event: alert law enf. in area
  function onAlertLaw(e: AreaEvent)
    {
      var list = area.getAllAI();
      for (ai in list)
        if (Lambda.has([ 'police', 'security', 'soldier', 'officer' ], ai.type) &&
            ai.state == AI_STATE_IDLE)
          ai.setState(AI_STATE_ALERT,
            (e.details == '' + REASON_NPC_FIGHT ? REASON_NPC_FIGHT : REASON_BACKUP));
    }

// event: law arrives
  function onArriveLaw(e: AreaEvent)
    {
      // check for max law
      var cnt = getLawCount();
      if (cnt >= area.info.lawResponseMax)
        return;

      log(Const.capitalize(area.info.lawType) +
        ' arrives on scene!');
      game.scene.sounds.play('ai-arrive-' + area.info.lawType, {
        x: e.x,
        y: e.y,
        canDelay: true,
        always: false,
      });

      // spawn ai
      for (_ in 0...area.info.lawResponseAmount)
        {
          var loc = area.findArriveLocation({
            near: { x: e.x, y: e.y },
            radius: 5,
            fallbackRadius: 0
          });
          if (loc == null)
            {
              Const.todo('Could not find free spot for spawn (law)!');
              return;
            }

          // spawn ai, set move target
          var ai = area.spawnAI(area.info.lawType, loc.x, loc.y);
          ai.roamTargetX = e.x;
          ai.roamTargetY = e.y;

          // called law has guns
          ai.inventory.clear();
          ai.inventory.addID('pistol');
          ai.skills.addID(SKILL_PISTOL, 25 + Std.random(25));

          // and arrives already alerted
          ai.alertness = 50;
        }
    }

// event: police/security/army calls for backup
  function onCallBackup(e: AreaEvent)
    {
      game.scene.sounds.play('ai-radio', {
        x: e.ai.x,
        y: e.ai.y,
        canDelay: true,
        always: false,
      });
      log((e.ai.type == 'police' ? 'Officer' : 'Unit') +
        ' calling for backup. Dispatching units to the location.');

      if (game.playerArea.hears(e.ai.x, e.ai.y))
        e.ai.log(T('{ai:The} calls for backup!', { ai: e.ai }));

      // an NPC fight is not the parasite's doing
      var isNPCFight = e.ai.isNPCTrouble;
      if (isNPCFight)
        game.group.skipPriority(1);
      else game.group.raisePriority(1);

      // increase area alertness
      area.alertness += 20;

      // alert all law already in area (an NPC fight leaves the parasite out of it)
      var alert = add(AREAEVENT_ALERT_LAW, e.ai.x, e.ai.y, 2);
      if (isNPCFight)
        alert.details = '' + REASON_NPC_FIGHT;

      // move on to arriving
      var params: _AreaManagerEventParamsArriveBackup = {
        type: e.ai.type,
      };
      var arrive = add(AREAEVENT_ARRIVE_BACKUP, e.ai.x, e.ai.y,
        area.info.lawResponseTime, params);
      if (isNPCFight)
        arrive.details = '' + REASON_NPC_FIGHT;
    }

// helper: get law ai number around player
// NOTE: the trick is that we're counting the AI near player, not event
// and we ignore los
  function getLawCount(): Int
    {
      var list = area.getAIinRadius(game.playerArea.x, game.playerArea.y,
        15, false);
      var cnt = 0;
      for (ai in list)
        if (ai.type == 'police' ||
            ai.type == 'security' ||
            ai.type == 'soldier' ||
            ai.type == 'officer')
          cnt++;
      return cnt;
    }

// event: law enf. backup arrives
  function onArriveBackup(e: AreaEvent)
    {
      // check for max law
      var cnt = getLawCount();
      if (cnt >= area.info.lawResponseMax)
        return;

      log('Backup arrives on scene!');
      game.scene.sounds.play('ai-arrive-' + e.params.type, {
        x: e.x,
        y: e.y,
        canDelay: true,
        always: false,
      });
      for (i in 0...2)
        {
          var loc = area.findArriveLocation({
            near: { x: e.x, y: e.y },
            radius: 5,
            fallbackRadius: 0
          });
          if (loc == null)
            {
              Const.todo('Could not find free spot for spawn (area)!');
              return;
            }

          var ai = area.spawnAI(e.params.type, loc.x, loc.y);
          ai.isCommon = false;

          // backup has better equipment
          ai.inventory.clear();
          if (e.params.type == 'police')
            {
              ai.inventory.addID('pistol');
              ai.skills.addID(SKILL_PISTOL, 25 + Std.random(25));
            }

          else if (e.params.type == 'security')
            {
              ai.inventory.addID('pistol');
              ai.skills.addID(SKILL_PISTOL, 50 + Std.random(25));
            }

          else if (e.params.type == 'soldier')
            {
              ai.inventory.addID('assaultRifle');
              ai.skills.addID(SKILL_RIFLE, 50 + Std.random(25));
            }

          // and arrive already alerted
/*
          ai.alertness = 70;
*/
          ai.timers.alert = 10;
          ai.state = AI_STATE_ALERT;
          ai.isNPCTrouble = (e.details == '' + REASON_NPC_FIGHT);
          untyped ai.isBackup = true;
          if (e.params.targetX != null)
            {
              ai.lastSeenX = e.params.targetX;
              ai.lastSeenY = e.params.targetY;
            }
        }
    }

// event: team member calls for backup
  function onCallTeamBackup(e: AreaEvent)
    {
      // team already at full strength on the field: ignore the call (no dispatch, no radio
      // spam). the hard cap is re-checked on arrival below
      if (game.group.team == null ||
          getGroupCount() >= game.group.team.size)
        return;

      game.scene.sounds.play('ai-radio', {
        x: e.ai.x,
        y: e.ai.y,
        canDelay: true,
        always: false,
      });
      log('Team member calling for backup. Dispatching units to the location.');

      if (game.playerArea.hears(e.ai.x, e.ai.y))
        e.ai.log(T('{ai:The} calls for backup!', { ai: e.ai }));

      game.group.raisePriority(5);

      // move on to arriving
      add(AREAEVENT_ARRIVE_TEAM_BACKUP, e.ai.x, e.ai.y, 3, null);
    }

// helper: get blackops ai number around player
// NOTE: the trick is that we're counting the AI near player, not event
// and we ignore los
  function getTeamCount(): Int
    {
      var list = area.getAIinRadius(game.playerArea.x, game.playerArea.y,
        15, false);
      var cnt = 0;
      for (ai in list)
        if (ai.type == 'blackops')
          cnt++;
      return cnt;
    }

// count group units (team member + blackops) on the field, for the team-size backup cap.
// mirrors the team-member spawn cap in AreaGame (excludes parasite-attached units)
  function getGroupCount(): Int
    {
      var cnt = 0;
      for (ai in area.getAllAI())
        if (ai.isGroup() &&
            !ai.parasiteAttached)
          cnt++;
      return cnt;
    }

// event: team backup arrives
  function onArriveTeamBackup(e: AreaEvent)
    {
      // in rare case, team can get deleted by raiseTeamDistance() while backup is on the way
      if (game.group.team == null)
        return;
      // hard cap: never exceed team.size group units (team member + blackops) on the field.
      // only fill the remaining slots (was mistakenly counting law units vs a flat 4)
      var free = game.group.team.size - getGroupCount();
      if (free <= 0)
        return;

      log('Backup arrives on scene!');
      game.scene.sounds.play('ai-arrive-security', {
        x: e.x,
        y: e.y,
        canDelay: true,
        always: false,
      });

      for (i in 0...(free < 2 ? free : 2))
        {
          var loc = area.findArriveLocation({
            near: { x: e.x, y: e.y },
            radius: 10,
            fallbackRadius: 5
          });
          if (loc == null)
            {
              Const.todo('Could not find free spot for spawn (team backup)!');
              return;
            }

          var ai = area.spawnAI('blackops', loc.x, loc.y);

          // arrives already alerted
          ai.timers.alert = 10;
          ai.state = AI_STATE_ALERT;

          // chase call origin as last seen
          ai.lastSeenX = e.x;
          ai.lastSeenY = e.y;
        }
    }

// event: object decay
// NOTE: despawn != decay
  function onObjectDecay(o: AreaObject)
    {
      o.onDecay();
      area.removeObject(o);
    }

// log shortcut
  inline function log(s: String)
    {
      // TODO: add switch between debug mode and actual radio comms?
//      game.log(s, COLOR_AREA);
      game.debug(s);
    }

// get list of events
  public function getList(): List<AreaEvent>
    {
      return _list;
    }

  function get_area(): AreaGame
    {
      return game.area;
    }
}


@:structInit
class _AreaManagerEventParamsArriveBackup extends _SaveObject
{
  public var type: String;
  // the cell the backup heads for on arrival (its last-seen hint), null: they wait where they spawn
  public var targetX: Null<Int>;
  public var targetY: Null<Int>;

  public function new(type: String, ?targetX: Int, ?targetY: Int)
    {
      this.type = type;
      this.targetX = targetX;
      this.targetY = targetY;
    }

  public function init()
    {}
}
