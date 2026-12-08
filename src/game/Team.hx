// group team

package game;

import ai.AI;
import const.*;
import cult.ordeals.TeamBaseDefense;

class Team extends FSM<_TeamState, _TeamFlag>
{
  static var _ignoredFields = [ 'ambushedHabitat',
  ];
  public var level: Int; // team level
  public var size: Int; // current size
  public var maxSize: Int; // total size
  public var distance(get, set): Float; // distance to parasite (0-100)
  public var ambushedHabitat: Habitat; // habitat with ambush
  public var ambushedHabitatAreaID: Int;
  public var lastAlertTurn: Int;
  var _distance: Float;

  public var timer: Int; // generic state timer

  public function new(g: Game)
    {
      super(g, 'team');

      lastAlertTurn = 0;
      state = TEAM_SEARCH;
      level = Std.int(4 * game.group.priority / 100.0) + 1;
      if (level > 4)
        level = 4;
      size = 4 + Std.random(3);
      maxSize = size;
      _distance = game.group.teamStartDistance;
      init();
      initPost(false);
    }

// init object before loading/post creation
  public function init()
    {
      timer = 0;
      ambushedHabitat = null;
      ambushedHabitatAreaID = -1;
    }

// called after load or creation
  public function initPost(onLoad: Bool)
    {
    }

// called after loading
  public function loadPost()
    {
      if (state == TEAM_AMBUSH &&
          ambushedHabitatAreaID >= 0)
        ambushedHabitat = game.world.get(0).get(ambushedHabitatAreaID).habitat;
    }

// TURN: team turn logic
  public function turn()
    {
      // an ambush laid before the base grew (or the final team): the team turns on Cor Nefandum
      // instead, and waits while another attack on it runs
      if (state == TEAM_AMBUSH &&
          game.cults[0].base != null &&
          !isBaseSafe())
        {
          spawnBaseDefenseOrdeal();
          return;
        }
      if (state == TEAM_SEARCH)
        turnSearch();
      else if (state == TEAM_AMBUSH)
        turnAmbush();
      else if (state == TEAM_FIGHT)
        turnFight();
      // the cult it attacks is gone (Cult.destroy clears the base defense): the attack is called off
      else if (state == TEAM_BASE_DEFENSE)
        {
          var base = game.cults[0].base;
          if (base == null ||
              base.activeDefenseMissionID < 0)
            game.group.deactivateTeam(0);
        }
    }

// is the cult base in a safe habitat the team cannot reach (RegionGame.isSafeHabitat)
  function isBaseSafe(): Bool
    {
      return game.region.isSafeHabitat(
        game.region.get(game.cults[0].base.areaID).parent);
    }

// spawns team attack as a cult base defense ordeal
  public function spawnBaseDefenseOrdeal(): Bool
    {
      var base = game.cults[0].base;
      if (base == null ||
          base.activeDefenseMissionID >= 0)
        return false;

      state = TEAM_BASE_DEFENSE;
      ambushedHabitat = null;
      ambushedHabitatAreaID = -1;
      timer = 0;

      base.startDefense(new TeamBaseDefense(game));
      game.message({
        text: T('The team closes on Cor Nefandum. Defend the Sanctum before the timer expires.'),
        col: 'alert'
      });
      return true;
    }

// TURN: spawn ambush at random habitat
  function spawnAmbush()
    {
      // if player has cult base, spawn base defense ordeal instead of regular ambush
      // (a base in a safe habitat is out of reach: the regular ambush then)
      if (game.cults[0].base != null &&
          !isBaseSafe())
        {
          spawnBaseDefenseOrdeal();
          return;
        }

      state = TEAM_AMBUSH;
      ambushedHabitat = null; // clear just in case
      ambushedHabitatAreaID = -1;

      // set ambush timer
      // if player is currently in a habitat the team can reach, skip timer
      timer = 40 + 10 * Std.random(5);
      if (game.location == LOCATION_AREA &&
          game.area.isHabitat &&
          !game.region.isSafeHabitat(game.area.parent))
        timer = 0;

      // the habitats the team can reach: safe mountain caves are ignored
      var tmp = [ for (area in game.region.getHabitatsList())
        if (!game.region.isSafeHabitat(area.parent)) area ];
      // SPOON: no ambushes in habitats
      if (game.config.spoonHabitatAmbush)
        tmp = [];
      // no habitats, skip
      if (tmp.length == 0)
        {
          ambushedHabitat = null;
          ambushedHabitatAreaID = -1;
          return;
        }

      // pick random habitat
      // L2 watcher attracts ambush
      for (area in tmp)
        if (area.habitat.watcherLevel >= 2)
          {
            ambushedHabitat = area.habitat;
            ambushedHabitatAreaID = area.id;
            break;
          }
      if (ambushedHabitat == null)
        {
          ambushedHabitat = tmp[Std.random(tmp.length)].habitat;
          ambushedHabitatAreaID = ambushedHabitat.areaID;
        }

      // watcher notification
      if (ambushedHabitat.hasWatcher)
        {
          game.scene.sounds.play('watcher-ambush');
          game.message({
            text: T("The watcher warns they are waiting for me."),
            img: 'pedia/team_ambush',
            col: 'alert'
          });
        }
    }


// TURN: search for player
  function turnSearch()
    {
      // distance is zero, switch state and set timer
      if (distance <= 0)
        {
          spawnAmbush();
          return;
        }

      // passive distance decrease
      var mod = 0.0;
      if (level == 1)
        mod = 0.1;
      else if (level == 2)
        mod = 0.2;
      else if (level == 3)
        mod = 0.5;
      else if (level == 4)
        mod = 1.0;

      var prevDistance = _distance;
      _distance -= mod;
      _distance = Const.clampFloat(distance, 0, 150.0);

      // reduce info message amount
      if (Const.round(distance) == Math.floor(distance))
        game.infoChange('Team distance', - mod, distance);
      checkAlert(prevDistance, distance);
    }

// check for distance alert
  function checkAlert(prev: Float, val: Float)
    {
      if (state == TEAM_SEARCH &&
          (game.group.difficulty == EASY ||
            game.group.difficulty == NORMAL) &&
          prev >= 9.91 && val < 9.91 &&
          game.turns - lastAlertTurn > 10)
        {
          game.message({
            text: T("They are getting very close to me."),
            col: 'alert'
          });
          lastAlertTurn = game.turns;
        }
    }

// TURN: wait in ambush
  function turnAmbush()
    {
      // decrease timer until the team decides to torch the place and start over
      timer--;
      if (timer > 0)
        return;

      // player in correct habitat, spawn blackops
      if (game.location == LOCATION_AREA &&
          game.area.isHabitat &&
          ambushedHabitat != null &&
          game.area.habitat == ambushedHabitat)
        {
          game.message({
            text: T("Something is wrong here... It's an ambush!"),
            img: 'pedia/team_ambush',
            col: 'alert'
          });
          game.scene.sounds.play('event-ambush');
          onEnterHabitat();
          return;
        }
      // SPOON: no ambushes in habitats
      if (game.config.spoonHabitatAmbush &&
          game.location == LOCATION_AREA &&
          game.area.isHabitat)
        return;

      // no ambushed habitat, spawn ambush right on player
      if (ambushedHabitat == null)
        {
          // player is in the sewers, or in a safe habitat the team cannot reach
          if (game.location == LOCATION_REGION ||
              (game.area.isHabitat &&
               game.region.isSafeHabitat(game.area.parent)))
            return;

          // spawn blackops
          state = TEAM_FIGHT;
          timer = 3; // 3 turns until exit is available (in habitat)

          var x = game.playerArea.x;
          var y = game.playerArea.y;

          game.message({
            text: T("Something is wrong here... They're after me!"),
            img: 'pedia/team_basics',
            col: 'alert'
          });
          game.scene.sounds.play('event-ambush');
          for (_ in 0...4)
            {
              var loc = game.area.findLocation({
                near: { x: x, y: y },
                radius: 10,
                isUnseen: true
              });
              if (loc == null)
                {
                  loc = game.area.findEmptyLocationNear(x, y, 2);
                  if (loc == null)
                    {
                      Const.todo('Could not find free spot for spawn x2!');
                      return;
                    }
                }

              var ai = game.area.spawnAI('blackops', loc.x, loc.y);
              // send ambushers to the player's last seen tile immediately
              ai.lastSeenX = x;
              ai.lastSeenY = y;
              ai.setState(AI_STATE_SEARCH_LAST_SEEN);
              ai.timers.alert = AI.ALERTED_TIMER;
              ai.alertness = 75;
            }

          return;
        }

      // habitat ambushed but player is not in it, destroy habitat
      destroyHabitat(ambushedHabitat.area.parent);
    }


// TURN: fight in progress
  function turnFight()
    {
      updateHabitatFightTargets();

      // decrease fight timer (to allow player to leave)
      if (timer > 0)
        timer--;

      // check if it is over
      checkFightFinish(false);
    }

// seed visible player cultists into blackops enemy lists in habitat fights
  function updateHabitatFightTargets()
    {
      if (game.location != LOCATION_AREA ||
          !game.area.isHabitat)
        return;

      var blackops = game.area.getAIWithType('blackops');
      if (blackops.length == 0)
        return;

      var cultists = [];
      for (ai in game.area.getAllAI())
        if (ai.isPlayerCultist())
          cultists.push(ai);
      if (cultists.length == 0)
        return;

      for (blackopsAI in blackops)
        for (cultist in cultists)
          {
            if (!blackopsAI.seesPosition(cultist.x, cultist.y))
              continue;
            blackopsAI.addEnemy(cultist);
          }
    }


// event: player entered habitat with an active team
  public function onEnterHabitat()
    {
      // a cult base is attacked instead of ambushing a habitat (Team.turn)
      if (state != TEAM_AMBUSH ||
          game.cults[0].base != null)
        return;

      // wrong habitat
      if (ambushedHabitat == null ||
          game.area.id != ambushedHabitat.area.id)
        return;

      state = TEAM_FIGHT;
      timer = 3; // 3 turns until exit is available (in habitat)

      // team was in ambush, spawn blackops
      var exit = getHabitatAmbushExit();
      for (_ in 0...4)
        {
          var loc = (exit != null ?
            game.area.findEmptyLocationNear(exit.x, exit.y, 4) :
            null);
          if (loc == null)
            loc = game.area.findEmptyLocation();
          var ai = game.area.spawnAI('blackops', loc.x, loc.y);
          // send ambushers to the player's last seen tile immediately
          ai.lastSeenX = game.playerArea.x;
          ai.lastSeenY = game.playerArea.y;
          ai.setState(AI_STATE_SEARCH_LAST_SEEN);
          ai.timers.alert = AI.ALERTED_TIMER;
          ai.alertness = 75;
        }
    }

// check whether player can leave current habitat during team activity
  public function leaveHabitat(): _TeamLeaveHabitatResult
    {
      if (state != TEAM_FIGHT)
        return {
          canLeave: true,
          skipOutsiderCheck: false
        };
      if (hasHabitatExit())
        return {
          canLeave: true,
          skipOutsiderCheck: true
        };
      if (timer > 0)
        {
          game.actionFailed(T('You try to leave but the exit is blocked! You can leave the area in {n, plural, one{# turn} other{# turns}}.', { n: timer }));
          return {
            canLeave: false,
            skipOutsiderCheck: true
          };
        }
      return {
        canLeave: true,
        skipOutsiderCheck: true
      };
    }

// get one random habitat exit to anchor ambush spawns
  function getHabitatAmbushExit(): { x: Int, y: Int }
    {
      var exits = [];
      for (o in game.area.getObjects())
        if (o.type == 'habitat_exit')
          exits.push(o);
      if (exits.length == 0)
        return null;

      var exit = exits[Std.random(exits.length)];
      return {
        x: exit.x,
        y: exit.y
      };
    }

// check whether current habitat has any habitat exit
  function hasHabitatExit(): Bool
    {
      for (o in game.area.getObjects())
        if (o.type == 'habitat_exit')
          return true;
      return false;
    }

// check if ambush is over
// happens when all blackops are either dead or removed from the area
  public function checkFightFinish(onDeath: Bool)
    {
      // must be during the ambush
      if (state != TEAM_FIGHT)
        return;
      // habitat fight should only resolve from actual blackops deaths
      if (!onDeath &&
          game.location == LOCATION_AREA &&
          game.area.isHabitat)
        return;
      // check how many are left living
      var ai = game.area.getAIWithType('blackops');
      if (ai.length > 0)
        return;
      // last one alive and under control
      if (ai.length == 1 &&
          game.player.host == ai.first())
        return;
      // no more free blackops, ambush failed
      game.message({
        text: (onDeath ?
          T("I've eliminated the aggressors. It will be some time before they will be able to get on my trail again.") :
          T("I've successfully evaded the aggressors. It will be some time before they will be able to get on my trail again.")),
        img: 'pedia/team_deactivation'
      });
      game.group.onRepelAmbush();
    }

// event: player leaves area with an active team
  public function onLeaveArea()
    {
      if (state != TEAM_FIGHT)
        return;

      // the file is closed: slipping away from their last attempt ends the hunt
      if (game.group.isNeutralized)
        {
          game.group.onFinalEscape();
          return;
        }

      // since blackops deaths should trigger the good outcome
      // this one is for when some of them are alive - habitat is burned
      if (game.area.isHabitat)
        {
          game.log(T("You've managed to escape the ambush."));
          destroyHabitat(game.area.parent);
        }

      // street ambush, avoidance
      else
        {
          game.log(T("You've managed to avoid the ambush."));
          // team distance is increased a little providing a buffer
          distance = 10;
          // team goes back to search
          state = TEAM_SEARCH;
        }
    }


// destroy current player habitat
// called either on ambush timeout or when player leaves ambushed habitat
// NOTE: area is habitat's parent area
  function destroyHabitat(area: AreaGame)
    {
      var habitatArea = game.region.get(area.habitatAreaID);
      var watcherLevel = habitatArea.habitat.watcherLevel;

      // team distance is reset providing a buffer
      // 50, 60, 75
      distance = 50 + EvolutionConst.getParams(IMP_WATCHER, watcherLevel).distanceBonus;

      // team goes back to search
      state = TEAM_SEARCH;
      ambushedHabitat = null;
      ambushedHabitatAreaID = -1;

      // the base habitat is never burned (an ambush laid there before the base grew): the team
      // turns on Cor Nefandum instead, or keeps searching while another attack on it runs
      var base = game.cults[0].base;
      if (base != null &&
          base.areaID == area.habitatAreaID)
        {
          spawnBaseDefenseOrdeal();
          return;
        }

      // cleanup habitat links
      area.hasHabitat = false;
      game.region.removeArea(area.habitatAreaID);

      // SPOON: disable habitat death shock
      if (game.config.spoonHabitats)
        {
          game.scene.sounds.play('event-habitat-destroy');
          game.message({
            text: T('You sense that the habitat at {x},{y} was destroyed.', { x: area.x, y: area.y }),
            img: 'pedia/habitat_destruction',
            col: 'alert'
          });
          return;
        }

      var msg = (watcherLevel >= 2 ?
        T('You feel nagging pain as the habitat at {x},{y} is destroyed.', { x: area.x, y: area.y }) :
        T('You feel great pain as the habitat at {x},{y} is destroyed.', { x: area.x, y: area.y })) + ' ';
      var img = 'pedia/habitat_destruction';
      if (game.player.vars.habitatsLeft == 1)
        {
          msg += T('This is the end...');
          img = 'event/death';
        }
      else msg += T('This will leave a permanent mark.');
      game.message({
        text: msg,
        img: img,
        col: 'alert'
      });

      // habitat shock death
      game.player.vars.habitatsLeft--;
      if (game.player.vars.habitatsLeft == 0)
        {
          game.player.death('habitatShock');
          return;
        }
      game.scene.sounds.play('event-habitat-destroy');

      // reduce max energy
      var maxEnergy = 0;
      var energyReduction = 0;
      var shock1 = 0; // control
      var shock2 = 0; // attach hold
      if (game.group.difficulty == EASY)
        {
          maxEnergy = 50;
          shock1 = 10;
          shock2 = 10;
          energyReduction = 5;
          if (watcherLevel >= 2)
            energyReduction = 1;
        }
      else if (game.group.difficulty == NORMAL)
        {
          maxEnergy = 30;
          shock1 = 30;
          shock2 = 20;
          energyReduction = 10;
          if (watcherLevel >= 2)
            energyReduction = 2;
        }
      else if (game.group.difficulty == HARD)
        {
          maxEnergy = 10;
          shock1 = 50;
          shock2 = 50;
          energyReduction = 10;
          if (watcherLevel >= 2)
            energyReduction = 5;
        }
      if (game.player.maxEnergy > maxEnergy)
        {
          game.player.maxEnergy -= energyReduction;
          game.player.energy = game.player.energy; // clamp current value
        }

      // control reduced
      if (game.player.state == PLR_STATE_HOST)
        {
          game.player.hostControl -= shock1;
          game.log(T('You feel your control slipping.'));
        }

      // attach hold reduced
      else if (game.player.state == PLR_STATE_ATTACHED)
        {
          game.playerArea.attachHold -= shock2;
          game.log(T('You feel your grip slipping.'));
        }
      game.profile.addPediaArticle('habitatDestruction');
    }


  public function toString()
    {
      return '{ level: ' + level +
        ', size: ' + size + '/' + maxSize +
        ', distance: ' + Const.round(distance) +
        ', state: ' + state +
        ', timer: ' + timer +
        ' }';
    }


  function get_distance()
    {
      return _distance;
    }

  function set_distance(v: Float)
    {
      var mod = v - _distance;
      v = Const.clampFloat(v, 0, 150.0);
      game.infoChange('Team distance', mod, v);
      checkAlert(_distance, v);
      _distance = v;
      return v;
    }
}

typedef _TeamLeaveHabitatResult = {
  var canLeave: Bool;
  var skipOutsiderCheck: Bool;
}

enum _TeamState
{
  TEAM_SEARCH; // team searching for parasite
  TEAM_AMBUSH; // team lies in ambush in one of the habitats
  TEAM_FIGHT; // team is fighting with parasite
  TEAM_BASE_DEFENSE; // team attacks the cult base
}

enum _TeamFlag
{
}
