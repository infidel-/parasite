// console `cult stage` helper: one command builds a cult stage, running whatever earlier stage is missing
// first. Each step skips itself when its result is already there. In the live game the chain pauses
// after a step that changed something, so the view, the camera and the HUD catch up before the next
package console;

import ai.AIData;
import game.AreaGame;
import game.Game;
import const.Bazaar;
import const.CultConst;
import const.ItemsConst;
import cult.Ordeal;
import cult.RivalCult;
import cult.ordeals.*;
import render.RenderConfig;
import render.particles.OrganFx3D;
import ui.CultBazaar;

class CultStage
{
  // live-game waits after a step, in BASE_MS units
  static inline var PAUSE = 2.0;       // a roster or ordeal change: the HUD and the log redraw
  static inline var AREA_PAUSE = 8.0;  // a location change: the area builds and its intro zoom plays
  // the stages, in chain order, with their help lines
  public static var list = [
    { id: 'level1', note: 'start the cult (a human host first if needed) and add followers' },
    { id: 'level1-max', note: 'level1 + a full roster at the level caps, best BazaarNet gear and weapon skills' },
    { id: 'level1-library', note: 'level1 + Metamorphosis Phase I started, standing on the library in region mode' },
    { id: 'level1-ritual', note: 'level1 + Phase I done, standing in a microhabitat ready for Phase II' },
    { id: 'level2', note: 'level1-ritual + Phase II done: Cor Nefandum and the rivals, standing in the base' },
    { id: 'level2-rival', note: 'level2 + a rival cult added, the named one or a random one' },
    { id: 'level2-defense', note: 'level2 + a base defense against a random rival' },
    { id: 'level2-team-defense', note: 'level2 + a base defense against the group team' },
    { id: 'level2-rival-attack', note: 'level2 + Raze the False Altar on the named or a random rival, standing on its base in region mode' },
    { id: 'level2-max', note: 'level2 + a full roster at the level caps, random BazaarNet gear and weapon skills' },
  ];
  var console: Console;
  var cultConsole: Cult;
  var game: Game;
  // queued steps: each returns its live-game wait in BASE_MS units, 0 when it skipped itself, -1 to stop
  var steps: Array<Void -> Float>;
  var stage: String;

// sets up the cult stage helper
  public function new(c: Console, cc: Cult)
    {
      console = c;
      cultConsole = cc;
      game = console.game;
      steps = [];
    }

// cult stage [stage] [cult-name]: queues the stage's chain and runs it
  public function run(arr: Array<String>)
    {
      if (arr.length < 3)
        {
          log('Cult stages:');
          for (s in list)
            log('cult stage ' + s.id + ' - ' + s.note);
          return;
        }
      if (steps.length > 0)
        {
          log('Cult stage ' + stage + ' is still being set up.');
          return;
        }
      var infoID = (arr.length >= 4 ? arr[3] : null);
      if (infoID != null &&
          CultConst.info(infoID) == null)
        {
          log('Unknown rival cult: ' + infoID + '. Rival cults: ' + [ for (id in CultConst.infos.keys()) id ].join(', '));
          return;
        }
      stage = arr[2];
      switch (stage)
        {
          case 'level1':
            level1();
          case 'level1-max':
            level1();
            maxRoster(true);
          case 'level1-library':
            level1();
            steps.push(level3);
            steps.push(phaseI);
            steps.push(toLibrary);
          case 'level1-ritual':
            level1Ritual();
          case 'level2':
            level2();
          case 'level2-rival':
            level2();
            steps.push(function() return addRival(infoID));
          case 'level2-defense':
            level2();
            steps.push(defense);
          case 'level2-team-defense':
            level2();
            steps.push(teamDefense);
          case 'level2-rival-attack':
            level2();
            steps.push(function() return rivalAttack(infoID));
          case 'level2-max':
            level2();
            maxRoster(false);
          default:
            log('Unknown cult stage: ' + stage);
            return;
        }
      game.importantMessagesEnabled = false;
      next();
    }

// level1 chain: a human host, the cult, its first followers
  function level1()
    {
      steps.push(host);
      steps.push(start);
      steps.push(members);
    }

// level1-ritual chain: level1, a level 3 follower, Phase I done, inside a habitat
  function level1Ritual()
    {
      level1();
      steps.push(level3);
      steps.push(phaseIDone);
      steps.push(habitat);
      steps.push(enterHabitat);
    }

// level2 chain: the ritual and Phase II only for a cult with no base yet, then the rivals and the base
  function level2()
    {
      if (game.cults[0].base == null)
        {
          level1Ritual();
          steps.push(phaseII);
        }
      steps.push(rivals);
      steps.push(enterBase);
    }

// a full roster raised to the level caps and armed from BazaarNet (best or random gear)
  function maxRoster(best: Bool)
    {
      steps.push(fill);
      steps.push(upgrade);
      steps.push(function() return equip(best));
    }

// runs the queued steps; in the live game a step that changed something pauses the chain
  function next()
    {
      while (steps.length > 0)
        {
          var wait = steps.shift()();
          if (wait < 0)
            {
              steps = [];
              game.importantMessagesEnabled = true;
              log('Cult stage ' + stage + ' stopped.');
              return;
            }
          // the headless tests run the chain at once: their console commands must be done when run returns
#if !headless
          if (wait > 0)
            {
              haxe.Timer.delay(next, Std.int(wait * RenderConfig.BASE_MS / RenderConfig.ANIM_SPEED));
              return;
            }
#end
        }
      game.importantMessagesEnabled = true;
      game.updateHUD();
      log('Cult stage ' + stage + ' is ready.');
    }

// a human host to lead the cult: the s1 preset, which needs area mode
  function host(): Float
    {
      if (game.cults[0].state == CULT_STATE_ACTIVE ||
          (game.player.state == PLR_STATE_HOST &&
           game.player.host.isHuman))
        return 0;
      if (game.location != LOCATION_AREA)
        {
          log('Needs a human host, or area mode to make one.');
          return -1;
        }
      console.stageConsole.run('s1');
      game.importantMessagesEnabled = false;
      return AREA_PAUSE;
    }

// starts the cult with the host as its leader
  function start(): Float
    {
      if (game.cults[0].state == CULT_STATE_ACTIVE)
        return 0;
      cultConsole.startCult();
      return (game.cults[0].state == CULT_STATE_ACTIVE ? PAUSE : -1);
    }

// adds the first followers to a cult that has only its leader
  function members(): Float
    {
      if (game.cults[0].members.length > 1)
        return 0;
      cultConsole.addRandomFollowers();
      return PAUSE;
    }

// raises one follower to level 3, the highest first, within the level caps
  function level3(): Float
    {
      var c = game.cults[0];
      if (c.countMembers(3) > 0)
        return 0;
      var followers = c.members.slice(1);
      followers.sort(function(a, b) return jobLevel(b.job) - jobLevel(a.job));
      for (m in followers)
        {
          while (jobLevel(m.job) < 3 &&
              c.canAddMemberAtLevel(jobLevel(m.job) + 1) &&
              UpgradeFollower.upgradeMember(game, c, m))
            {}
          if (jobLevel(m.job) == 3)
            return PAUSE;
        }
      log('No follower can reach level 3.');
      return -1;
    }

// starts Metamorphosis Phase I, as its cult window action does
  function phaseI(): Float
    {
      var c = game.cults[0];
      if (c.metamorphosisPhaseIComplete ||
          findOrdeal(MetamorphosisPhaseI) != null)
        return 0;
      c.ordeals.list.push(new MetamorphosisPhaseI(game));
      c.recalc();
      log('Started Metamorphosis, Phase I.');
      return PAUSE;
    }

// stands on the library, the Phase I mission's area, in region mode
  function toLibrary(): Float
    {
      var o = findOrdeal(MetamorphosisPhaseI);
      if (o == null)
        {
          log('Metamorphosis Phase I is already complete.');
          return -1;
        }
      return toRegionSpot(o);
    }

// completes Phase I through the ordeal's own success, the running one or a new one
  function phaseIDone(): Float
    {
      var c = game.cults[0];
      if (c.metamorphosisPhaseIComplete)
        return 0;
      var o = findOrdeal(MetamorphosisPhaseI);
      if (o == null)
        {
          o = new MetamorphosisPhaseI(game);
          c.ordeals.list.push(o);
        }
      o.success();
      return PAUSE;
    }

// creates a microhabitat under the player's region cell when there is none at all
  function habitat(): Float
    {
      if (game.region.getHabitatsCount() > 0)
        return 0;
      if (game.player.evolutionManager.getLevel(IMP_MICROHABITAT) == 0)
        game.player.evolutionManager.addImprov(IMP_MICROHABITAT, 1);
      if (game.location == LOCATION_AREA)
        game.setLocation(LOCATION_REGION);
      game.playerRegion.action({
        id: 'createHabitat',
        type: ACTION_REGION,
        name: 'Create habitat',
        energy: 0
      });
      return AREA_PAUSE;
    }

// enters a habitat: the one under the player's region cell, else the first
  function enterHabitat(): Float
    {
      if (game.location == LOCATION_AREA &&
          game.area.isHabitat)
        return 0;
      var here = game.region.getXY(game.playerRegion.x, game.playerRegion.y);
      return enter(here != null && here.hasHabitat ?
        game.region.get(here.habitatAreaID) : game.region.getHabitatsList()[0]);
    }

// Phase II's result at once, as its last channelled stage gives it: the base and the two rivals
  function phaseII(): Float
    {
      var c = game.cults[0];
      if (c.base != null)
        return 0;
      var o = new MetamorphosisPhaseII(game);
      c.ordeals.list.push(o);
      o.success();
      // the heart rises out of the floor before anything else happens
      return PAUSE + OrganFx3D.BIRTH_T;
    }

// two rivals for a level 2 cult that has none left
  function rivals(): Float
    {
      if (game.getRivalCults(true).length > 0)
        return 0;
      RivalCult.generate(game, RIVAL_COMBAT);
      RivalCult.generate(game, RIVAL_NON_COMBAT);
      log('Added a combat and a non-combat rival cult.');
      return PAUSE;
    }

// enters the cult base's habitat
  function enterBase(): Float
    {
      return enter(game.region.get(game.cults[0].base.areaID));
    }

// adds the named rival cult, or a random one
  function addRival(infoID: String): Float
    {
      if (infoID != null &&
          activeRival(infoID) != null)
        {
          log(activeRival(infoID).customName() + ' is already a rival.');
          return -1;
        }
      var rival = (infoID != null ?
        RivalCult.generate(game, CultConst.info(infoID).tactic, infoID) :
        RivalCult.generate(game, Std.random(2) == 0 ? RIVAL_COMBAT : RIVAL_NON_COMBAT));
      log('Added rival cult ' + rival.customName() + ' (' + rival.rivalInfoID + ').');
      return PAUSE;
    }

// starts a base defense against a random rival
  function defense(): Float
    {
      var rivals = game.getRivalCults(true);
      return (cultConsole.addBaseDefenseOrdeal(rivals[Std.random(rivals.length)]) ? PAUSE : -1);
    }

// starts a base defense against the group team
  function teamDefense(): Float
    {
      return (cultConsole.addTeamBaseDefenseOrdeal() ? PAUSE : -1);
    }

// unmasks the named rival (added if it is not one) or a random one, raises Raze the False Altar on it
// and stands on its base in region mode
  function rivalAttack(infoID: String): Float
    {
      var rival = null;
      if (infoID != null)
        {
          rival = activeRival(infoID);
          if (rival == null)
            rival = RivalCult.generate(game, CultConst.info(infoID).tactic, infoID);
        }
      else
        {
          var rivals = game.getRivalCults(true);
          rival = rivals[Std.random(rivals.length)];
        }

      // the game's own three-step unmasking; the ordeal never enters the list, so it locks no one
      var research = new RivalResearch(game, rival.id);
      for (i in 0...3)
        if (rival.rivalRevealedLevel < 3)
          research.onSuccess();
      if (rival.rivalBaseAreaID < 0)
        {
          log('No city area is left for the base of ' + rival.customName() + '.');
          return -1;
        }

      // one raid per rival
      var c = game.cults[0];
      var attack: RivalAttack = null;
      for (o in c.ordeals.list)
        if (Std.isOfType(o, RivalAttack) &&
            (cast o: RivalAttack).rivalCultID == rival.id)
          attack = cast o;
      if (attack == null)
        {
          attack = new RivalAttack(game, rival.id);
          c.ordeals.list.push(attack);
          c.recalc();
          log('Added ordeal: ' + attack.coloredName());
        }
      return toRegionSpot(attack);
    }

// fills the roster to the cult's size with recruits of random powers
  function fill(): Float
    {
      var c = game.cults[0];
      if (c.members.length >= c.maxSize())
        return 0;
      // a recruit refused by the level caps is retried, but not forever
      var tries = 0;
      while (c.members.length < c.maxSize() &&
          tries++ < 50)
        new RecruitFollower(game, Cult.powers[Std.random(Cult.powers.length)]).onSuccess();
      return PAUSE;
    }

// raises followers (never the leader) as far as the level caps allow: level 1s to level 2, level 2s on
// to level 3, then level 1s into the level 2 places that freed
  function upgrade(): Float
    {
      var raised = raise(1) + raise(2) + raise(1);
      return (raised > 0 ? PAUSE : 0);
    }

// raises each follower at a level by one while the next level has room; returns how many rose
  function raise(level: Int): Int
    {
      var c = game.cults[0];
      var raised = 0;
      for (m in c.members.slice(1))
        if (jobLevel(m.job) == level &&
            c.canAddMemberAtLevel(level + 1) &&
            UpgradeFollower.upgradeMember(game, c, m))
          raised++;
      return raised;
    }

// arms every follower but the leader from the BazaarNet catalogue: the best melee and ranged weapon,
// armour and both weapon skills at the training cap, or a random melee roll, a random ranged weapon or
// none, armour on a coin flip and random weapon skills
  function equip(best: Bool): Float
    {
      // the catalogue: the random melee pool, then the priced items split by slot
      var melee = [ for (e in Bazaar.bazaarRandomMelee) e.id ];
      var ranged = [];
      var armor = [];
      for (id in Bazaar.bazaarPrices.keys())
        {
          var info = ItemsConst.tryGetInfo(id);
          if (info == null)
            continue;
          if (info.armor != null)
            armor.push(id);
          else if (info.weapon != null &&
              info.weapon.isRanged)
            ranged.push(id);
        }

      var c = game.cults[0];
      for (m in c.members.slice(1))
        {
          arm(m, 'melee', (best ? strongest(melee) : CultBazaar.pickRandomMeleeID()), best);
          // a random loadout draws among the ranged weapons and none
          if (best)
            arm(m, 'ranged', strongest(ranged), best);
          else if (Std.random(ranged.length + 1) > 0)
            arm(m, 'ranged', ranged[Std.random(ranged.length)], best);
          if (best ||
              Std.random(2) == 0)
            {
              var armorID = armor[Std.random(armor.length)];
              if (m.inventory.clothing == null ||
                  m.inventory.clothing.id != armorID)
                {
                  game.player.addKnownItem(armorID);
                  m.inventory.addID(armorID, true);
                }
            }
        }
      c.recalc();
      log('Armed ' + (c.members.length - 1) + ' followers from BazaarNet.');
      return PAUSE;
    }

// replaces a follower's weapon in a slot and trains its skill: to the cap, or to a random level under it.
// a skill already higher stays
  function arm(m: AIData, slot: String, itemID: String, best: Bool)
    {
      CultBazaar.removeSlotItem(m, slot);
      game.player.addKnownItem(itemID);
      var item = m.inventory.addID(itemID);
      var skillID = item.info.weapon.skill;
      var level = (best ? Bazaar.TRAINING_CAP : 10 + Std.random(Bazaar.TRAINING_CAP - 10));
      var current = m.skills.getLevel(skillID);
      if (current >= level)
        return;
      if (m.skills.has(skillID))
        m.skills.increase(skillID, level - current);
      else m.skills.addID(skillID, level);
    }

// the weapon with the highest max damage
  function strongest(ids: Array<String>): String
    {
      var best = ids[0];
      for (id in ids)
        if (ItemsConst.getInfo(id).weapon.maxDamage > ItemsConst.getInfo(best).weapon.maxDamage)
          best = id;
      return best;
    }

// leaves for the region map and stands on an ordeal's mission spot
  function toRegionSpot(o: Ordeal): Float
    {
      if (game.location == LOCATION_AREA)
        game.setLocation(LOCATION_REGION);
      cultConsole.moveToOrdealMissionSpotInRegion(o);
      game.updateHUD();
      game.scene.updateCamera();
      return AREA_PAUSE;
    }

// enters an area through the region map, as a habitat is entered from its cell
  function enter(area: AreaGame): Float
    {
      if (game.location == LOCATION_AREA &&
          game.area.id == area.id)
        return 0;
      if (game.location == LOCATION_AREA)
        game.setLocation(LOCATION_REGION);
      var parent = game.region.get(area.parentID);
      game.playerRegion.moveTo(parent.x, parent.y, false);
      game.setLocation(LOCATION_AREA, area);
      game.updateHUD();
      game.scene.updateCamera();
      game.area.updateVisibility();
      return AREA_PAUSE;
    }

// the player cult's running ordeal of a class, if any
  function findOrdeal<T: Ordeal>(cl: Class<T>): T
    {
      for (o in game.cults[0].ordeals.list)
        if (Std.isOfType(o, cl))
          return cast o;
      return null;
    }

// the active rival with a rival info id, if any
  function activeRival(infoID: String): RivalCult
    {
      for (r in game.getRivalCults(true))
        if (r.rivalInfoID == infoID)
          return r;
      return null;
    }

// a job's level (0 for an unknown job)
  function jobLevel(job: String): Int
    {
      var info = game.jobs.getJobInfo(job);
      return (info != null ? info.level : 0);
    }

// log shortcut
  inline function log(s: String)
    {
      console.log(s);
    }
}
