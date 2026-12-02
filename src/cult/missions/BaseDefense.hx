// mission that attacks the player cult base
package cult.missions;

import ai.*;
import cult.Mission;
import game.Game;

class BaseDefense extends Mission
{
  public var targetIDs: Array<Int>;
  public var spawned: Bool;
  public var cultID: Int;

  public function new(g: Game, areaID: Int, ?cultID: Int = -1)
    {
      super(g);
      init();
      this.cultID = cultID;
      initPost(false);
      this.areaID = areaID;
      setMarkerAreaID(areaID);
    }

// init mission fields
  public override function init()
    {
      super.init();
      type = MISSION_COMBAT;
      name = N('Sanctum Defense');
      note = N('Defeat all attackers before Cor Nefandum falls.');
      targetIDs = [];
      spawned = false;
      cultID = -1;
    }

// spawns attackers before area AI turns, again when the wave vanished without dying
  public override function turnPreAI()
    {
      if (spawned &&
          BaseDefenseLogic.waveGone(game, targetIDs))
        {
          targetIDs = [];
          spawned = false;
        }
      if (!spawned)
        spawnAttackers();
    }

// drive one base attacker during its AI turn
  public override function turnAI(ai: AI): Bool
    {
      for (id in targetIDs)
        if (id == ai.id)
          {
            BaseDefenseLogic.commandAttacker(game, ai);
            return true;
          }
      return false;
    }

// check mission progress
  public override function turn()
    {
      if (game.location != LOCATION_AREA ||
          game.area == null ||
          game.area.id != areaID)
        return;
      checkComplete();
    }

// handles AI death events
  public override function onEventAI(type: _MissionEvent, ai: AI)
    {
      if (type != ON_AI_DEATH)
        return;
      // the mission ends on the next turn(): the dead attacker's body is made after this event
      targetIDs.remove(ai.id);
    }

// completes linked base-defense ordeal
  public override function onSuccess()
    {
      var base = game.cults[0].base;
      if (base == null)
        return;
      base.activeDefenseMissionID = -1;
      base.activeDefenseTimer = 0;
      base.defensesSurvived++;
      BaseDefenseLogic.calmAreaAI(game);
      BaseDefenseLogic.loadBodiesIntoStorage(game);
    }

// spawns attackers from sewer-style arrival points
  function spawnAttackers()
    {
      spawned = true;
      var base = game.cults[0].base;
      var heart = base != null ? base.getHeart() : null;
      var near = heart != null ?
        { x: heart.x, y: heart.y } :
        { x: game.playerArea.x, y: game.playerArea.y };
      var attackers = rivalAttackers();
      for (i in 0...4)
        {
          if (attackers != null &&
              i >= attackers.length)
            break;
          var loc = game.area.findArriveLocation({
            near: near,
            radius: 10,
            fallbackRadius: 5
          });
          if (loc == null)
            continue;
          var data = attackers != null ? attackers[i] : null;
          var ai = spawnRivalAttacker(i, loc.x, loc.y, data);
          if (ai != null)
            targetIDs.push(ai.id);
        }
      var rival = game.getCultByID(cultID);
      if (rival != null)
        game.logsg(T('{cult} attackers enter the Sanctum.', { cult: rival.customName() }));
      else
        game.logsg(T('Attackers enter the Sanctum.'));
    }

// spawns one rival cultist or generic fallback attacker
  function spawnRivalAttacker(index: Int, x: Int, y: Int,
      data: AIData): AI
    {
      var rival = game.getCultByID(cultID);
      var ai = game.area.spawnAI(data != null ? data.type :
        (index < 2 ? 'thug' : 'security'), x, y, false);
      if (data != null)
        {
          ai.updateData(data, 'on base defense spawn');
          ai.setCult(rival);
          equipByLevel(ai, game.jobs.getJobInfo(data.job).level);
        }
      ai.isAggressive = true;
      ai.isRelentless = true;
      ai.setState(AI_STATE_ALERT);
      game.area.addAI(ai);
      return ai;
    }

// arms a rival attacker by its member level: 1 a knife when it has no weapon, 2 a pistol and a one in four
// kevlar vest, 3 a pistol and a vest
  public static function equipByLevel(ai: AI, level: Int)
    {
      if (level <= 1)
        {
          if (!ai.inventory.hasWeapon())
            ai.inventory.addID('knife');
          return;
        }
      if (ai.inventory.getCurrentRangedWeapon() == null)
        {
          ai.inventory.addID('pistol');
          ai.skills.addID(SKILL_PISTOL, 40 + 10 * level + Std.random(10));
        }
      if (level >= 3 ||
          Std.random(100) < 25)
        ai.inventory.addID('kevlarArmor', true);
    }

// returns available rival cultists for this attack
  function rivalAttackers(): Array<AIData>
    {
      var rival = game.getCultByID(cultID);
      if (rival == null)
        return null;
      var members = [];
      for (i in 0...rival.members.length)
        if (i > 0 ||
            rival.members.length == 1)
          members.push(rival.members[i]);
      members.sort(function(a, b) return Std.random(3) - 1);
      if (members.length > 4)
        members.resize(4);
      return members;
    }

// completes mission when all attackers are gone
  function checkComplete()
    {
      if (!spawned ||
          targetIDs.length > 0)
        return;
      success();
    }
}
