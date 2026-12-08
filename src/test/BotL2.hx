// the l2 balancing policy: a level 1 cult taken through Metamorphosis I (the library book) and II (the
// habitat ritual) the way a careful player does it, by the options the player has (Bot.options)
//
// the cult leader is the first thing: the fixtures ride it on the region map, where its energy drains by
// the turn and its death destroys the cult. So the bot steps off it in the first area it enters, rides
// ordinary NPC hosts from then on (swapping under SWAP_ENERGY) and walks out once the leader is calm, so the
// leader goes back to being data, which regenerates a little each cult turn (see LOG.md, Phase 3)
//
// null from step() leaves the step to the random fallback (Bot.step), which is also how a dead end (no path,
// no human in sight) is moved along

package test;

import game.Game;
import test.Bot;

class BotL2
{
  // Phase 3 stops the run at PHASE2; Phase 4 takes it from there and removes this
  public static var stopAtPhase2 = true;
  // a host under this energy is swapped for a fresh one before anything else
  static inline var SWAP_ENERGY = 25;
  // a region trip needs this much host energy per cell of distance (the wilderness costs 10 a step), plus
  // what the area at the other end takes
  static inline var TRIP_PER_CELL = 10;
  static inline var TRIP_BASE = 40;

  var bot: Bot;
  var game: Game;
  var foe: ai.AI = null; // the AI under attack (targeting spans several steps)
  var prev: ai.AI = null; // the host just left: not to be taken again
  var callIDs: Array<Int> = null; // the members to summon in the library (null: not chosen yet), emptied as each is called
  var called = 0; // how many were summoned
  var want: ai.AI = null; // the host to ride next, when it is a chosen one (a summoned member)
  var tTurn = -1; // the turn T was last pressed in
  var tCount = 0; // the presses of T in that turn
  var cmTurn = -1; // the turn the command menu was last opened in
  var rTurn = -1; // the turn targeting was last rotated in
  var rCount = 0; // the rotations in that turn
  var waited = 0; // the steps spent waiting for them

  public function new(b: Bot, g: Game)
    {
      bot = b;
      game = g;
    }

// one step of the policy, or null for the random fallback
  public function step(list: Array<_BotOption>): _BotOption
    {
      var ui = game.ui;
      var c = game.cults[0];
      for (o in list)
        if (o.kind == 'answer')
          return o;
      if (c.state != CULT_STATE_ACTIVE)
        return null;
      if (ui.state == UISTATE_CULT)
        return cultWindow(list);
      if (ui.state == UISTATE_BODY)
        return bodyWindow(list);
      if (ui.state != UISTATE_DEFAULT)
        return null;
      // the command menu, opened on a target: the followers are sent at it
      if (ui.hud.state == HUD_COMMAND_MENU)
        return first(list, 'command.attack', 'escape');
      if (ui.hud.state == HUD_TARGETING)
        return (foe != null && foe.state != AI_STATE_DEAD ? strike(list, foe) : bot.find(list, 'escape'));
      if (ui.hud.state == HUD_PICKUP_MENU)
        {
          for (o in list)
            if (o.id == 'get' &&
                (cast o.action.obj: objects.Pickup).item.id == 'necronomicon')
              return o;
          return bot.find(list, 'pickupMenu.abort');
        }
      if (ui.hud.state != HUD_DEFAULT)
        return bot.find(list, 'escape');
      if (game.location == LOCATION_REGION)
        return region(list);
      if (game.location == LOCATION_AREA)
        return area(list);
      return null;
    }

// the stage the cult is at: start1 (open Metamorphosis I), library (carry the book out), start2 (open II in
// the habitat), channel (the ritual's three stages), done
  function stage(): String
    {
      var c = game.cults[0];
      if (c.level >= 2)
        return 'done';
      if (!c.metamorphosisPhaseIComplete)
        return (ordeal(cult.ordeals.MetamorphosisPhaseI) == null ? 'start1' : 'library');
      return (ordeal(cult.ordeals.MetamorphosisPhaseII) == null ? 'start2' : 'channel');
    }

// the running ordeal of a class, or null
  function ordeal(cls: Class<cult.Ordeal>): cult.Ordeal
    {
      for (o in game.cults[0].ordeals.list)
        if (Std.isOfType(o, cls))
          return o;
      return null;
    }

// is the player riding the cult leader?
  function onLeader(): Bool
    {
      var p = game.player;
      return p.state == PLR_STATE_HOST &&
        p.host.id == game.cults[0].members[0].id;
    }

// ============================================================================================
// the Cult window: the ordeal the stage wants initiated or channelled, else out

  function cultWindow(list: Array<_BotOption>): _BotOption
    {
      var st = stage();
      var o: _BotOption = null;
      // members summoned to the library
      if (callIDs != null &&
          callIDs.length > 0)
        {
          // the root entry opens the member list, whose entries carry the member
          var root: _BotOption = null;
          for (x in list)
            if (x.id == 'callMember')
              {
                if (x.action.obj == null)
                  root = x;
                else if (callIDs.indexOf(x.action.obj.memberID) >= 0)
                  {
                    callIDs.remove(x.action.obj.memberID);
                    called++;
                    return x;
                  }
              }
          if (root != null)
            return root;
          return bot.find(list, 'escape');
        }
      if (st == 'start1')
        o = first(list, 'metamorphosisPhaseI', 'initiateOrdeal');
      else if (st == 'start2')
        o = first(list, 'metamorphosisPhaseII', 'initiateOrdeal');
      else if (st == 'channel')
        {
          o = bot.find(list, 'channelRitual');
          if (o == null)
            for (x in list)
              if (x.id != null &&
                  StringTools.startsWith(x.id, 'ordeal_') &&
                  x.action.obj.ordeal == ordeal(cult.ordeals.MetamorphosisPhaseII))
                o = x;
        }
      return (o != null ? o : bot.find(list, 'escape'));
    }

// the first of two ids on offer
  function first(list: Array<_BotOption>, a: String, b: String): _BotOption
    {
      var o = bot.find(list, a);
      return (o != null ? o : bot.find(list, b));
    }

// the Body window: an item the host carries and the parasite does not know is learned, a full pocket
// loses its first loose item so the book fits
  function bodyWindow(list: Array<_BotOption>): _BotOption
    {
      // the gun first: learned, then marked active, or the host keeps swinging its blade
      var g = gun();
      if (g != null)
        for (o in list)
          if (o.id == 'learn.' + g.id ||
              o.id == 'active.' + g.id)
            return o;
      for (o in list)
        if (o.id != null &&
            StringTools.startsWith(o.id, 'learn.'))
          return o;
      if (needsRoom())
        for (o in list)
          if (o.id != null &&
              StringTools.startsWith(o.id, 'drop.'))
            return o;
      return bot.find(list, 'escape');
    }

// the host's ranged weapon that is not what it fires yet (unlearned, or not the active one), or null
  function gun(): game._Item
    {
      var p = game.player;
      if (p.state != PLR_STATE_HOST ||
          !p.host.isHuman ||
          !p.vars.inventoryEnabled)
        return null;
      for (item in p.host.inventory)
        if (item.info.weapon != null &&
            item.info.weapon.isRanged &&
            (!p.knowsItem(item.id) ||
             p.host.inventory.weaponID != item.id))
          return item;
      return null;
    }

// does the host carry something unlearned (weapons must be learned to be used), or a gun not at hand?
  function unlearned(): Bool
    {
      var p = game.player;
      if (p.state != PLR_STATE_HOST ||
          !p.host.isHuman ||
          !p.vars.inventoryEnabled)
        return false;
      if (gun() != null)
        return true;
      for (item in p.host.inventory.withWorn())
        if (!p.knowsItem(item.id))
          return true;
      return false;
    }

// is the host's pocket full (the book needs a free place)?
  function needsRoom(): Bool
    {
      var p = game.player;
      return p.state == PLR_STATE_HOST &&
        p.host.inventory.length() >= p.host.maxItems;
    }

// ============================================================================================
// the region map

  function region(list: Array<_BotOption>): _BotOption
    {
      var p = game.player;
      var pr = game.playerRegion;
      if (pr.target != null)
        return follow('follow region path');
      var st = stage();
      if (st == 'done')
        return null;
      // a host that cannot make the trip, a bare parasite, the leader: into the nearest calm area, where
      // a fresh host is found (Bot.region picks it and enters)
      var spent = (p.state != PLR_STATE_HOST ||
        p.host.energy < SWAP_ENERGY ||
        onLeader());
      if (spent)
        return bot.region(list);
      // the cult window opens Metamorphosis I wherever the player is
      if (st == 'start1')
        {
          var o = bot.openOnce(list, UISTATE_CULT);
          return (o != null ? o : bot.find(list, 'skipTurn'));
        }
      var goal = (st == 'library' ? libraryCell() : habitatCell());
      if (goal == null)
        return null;
      // the trip's cost against the host's energy: a fresh host first
      var dist = Std.int(Math.max(Math.abs(goal.x - pr.x), Math.abs(goal.y - pr.y)));
      if (p.host.energy < TRIP_BASE + TRIP_PER_CELL * dist &&
          pr.currentArea.info.isInhabited)
        return bot.region(list);
      var o = bot.first(list, [ 'enterMissionArea', 'enterHabitat' ]);
      if (o != null &&
          dist == 0)
        return o;
      if (dist == 0)
        {
          // the cell of the area, no entry action: in it
          var e = bot.find(list, 'enterArea');
          return (e != null ? e : bot.find(list, 'skipTurn'));
        }
      return {
        kind: 'move',
        label: 'travel ' + goal.x + ',' + goal.y + ' (' + st + ')',
        f: function() pr.setTarget(goal.x, goal.y),
      };
    }

// a walk under way goes on: one waypoint a step, as Game.update steps a clicked path
  function follow(label: String): _BotOption
    {
      return {
        kind: 'move',
        label: label,
        f: game.update,
      };
    }

// the region cell of the library the Phase I mission points at
  function libraryCell(): { x: Int, y: Int }
    {
      var o = ordeal(cult.ordeals.MetamorphosisPhaseI);
      if (o == null)
        return null;
      var m = o.missions[0];
      for (a in game.region)
        if (a.x >= 0 &&
            (a.id == m.markerAreaID ||
             (m.markerAreaID < 0 &&
              a.x == m.x &&
              a.y == m.y)))
          return { x: a.x, y: a.y };
      return null;
    }

// the region cell of the player's habitat: the one Phase II was begun in, else any
  function habitatCell(): { x: Int, y: Int }
    {
      var o: cult.ordeals.MetamorphosisPhaseII = cast ordeal(cult.ordeals.MetamorphosisPhaseII);
      for (a in game.region)
        if (a.x >= 0 &&
            a.hasHabitat &&
            (o == null ||
             o.areaID < 0 ||
             a.habitatAreaID == o.areaID))
          return { x: a.x, y: a.y };
      return null;
    }

// ============================================================================================
// an area

  function area(list: Array<_BotOption>): _BotOption
    {
      var p = game.player;
      var pa = game.playerArea;
      var st = stage();
      // the target was out of reach: a random step moves things on
      if (bot.walkFailed)
        {
          bot.walkFailed = false;
          return bot.find(list, 'skipTurn');
        }
      if (pa.path != null)
        return follow('follow path');
      // no host, or one in the grip: a host is taken first
      if (p.state == PLR_STATE_PARASITE)
        return parasite(list);
      if (p.state == PLR_STATE_ATTACHED)
        return bot.first(list, (p.energy <= 15 &&
          pa.attachHold >= 50 &&
          p.health > 2 ?
          [ 'invadeHost', 'invadeEarly', 'hardenGrip' ] :
          [ 'invadeHost', 'hardenGrip', 'invadeEarly' ]));
      // an armed foe beside the host is fought, whatever the plan: running with it at the back is worse
      // with the book in hand the way out comes first: only a guard in the way is answered, the followers hold the rest
      var foeNear = (onLeader() ? null : adjacentFoe(cult.ordeals.MetamorphosisPhaseI.isHeld(game)));
      if (foeNear != null)
        {
          foe = foeNear;
          return engage(list, foeNear);
        }
      if (p.hostControl < 50)
        {
          var o = bot.find(list, 'reinforceControl');
          if (o != null)
            return o;
        }
      if (st == 'done')
        return null;
      // the library: the keeper killed, the book taken, the stairs
      if (game.area.typeID == AREA_LIBRARY &&
          st == 'library')
        return library(list);
      // what the host carries, learned
      if (unlearned())
        {
          var o = bot.openOnce(list, UISTATE_BODY);
          if (o != null)
            return o;
        }
      // a habitat refuses to be left with a free AI in it, the leader included: out first, to a city
      if (onLeader() &&
          game.area.isHabitat)
        return leaveArea(list);
      // the leader is left only in a quiet area: police shoot it dead as an area AI, and that ends the cult
      if (onLeader() &&
          unsafe())
        {
          // not to be entered again straight away (Bot.region skips it)
          bot.fled = game.area;
          return leaveArea(list);
        }
      // the leader, or a host about to expire: a human to ride next
      if (onLeader() ||
          p.host.energy < SWAP_ENERGY ||
          !p.host.isHuman ||
          p.host.health <= 3)
        return swap(list);
      // in the habitat: the ritual
      if (game.area.isHabitat)
        {
          if (st == 'start2' ||
              st == 'channel')
            {
              var o = bot.openOnce(list, UISTATE_CULT);
              return (o != null ? o : bot.find(list, 'skipTurn'));
            }
          return leaveArea(list);
        }
      if (st == 'start1')
        {
          var o = bot.openOnce(list, UISTATE_CULT);
          return (o != null ? o : bot.find(list, 'skipTurn'));
        }
      // out to the region map, and on to the library or the habitat
      return leaveArea(list);
    }

// a host to take: not the leader (its death ends the cult), not the host just left, not what the sign
// guards; a member is fine, and the one the bot picked
  function takeable(ai: ai.AI): Bool
    {
      return ai == want ||
        (ai.id != game.cults[0].members[0].id &&
         ai != prev &&
         ai.canAttach());
    }

// how well an AI would carry the library fight: a gun counts most, then health
  function fightScore(ai: ai.AI): Int
    {
      return ai.health + (ai.inventory.getCurrentRangedWeapon() != null ? 100 : 0);
    }

// the nearest alerted armed AI the host can answer: any in sight with a gun in hand, else one beside it
  function adjacentFoe(close: Bool): ai.AI
    {
      var p = game.player;
      var pa = game.playerArea;
      var ranged = (p.state == PLR_STATE_HOST &&
        p.host.inventory.getCurrentRangedWeapon() != null &&
        game.playerArea.getCurrentWeapon().isRanged);
      var best: ai.AI = null;
      var bestD = 99;
      for (ai in game.area.getAllAI())
        if (ai.state == AI_STATE_ALERT &&
            ai.isAggressive &&
            !ai.isPlayerCultist() &&
            ai != p.host)
          {
            var d = Std.int(Math.max(Math.abs(ai.x - pa.x), Math.abs(ai.y - pa.y)));
            if (d < bestD &&
                (d <= 1 ||
                 (ranged &&
                  !close &&
                  d <= 12 &&
                  game.area.isVisible(pa.x, pa.y, ai.x, ai.y))))
              {
                best = ai;
                bestD = d;
              }
          }
      return best;
    }

// is the area too hot to leave the leader in: hot with alertness, or an armed AI on the alert
  function unsafe(): Bool
    {
      if (game.area.alertness >= Bot.FLEE)
        return true;
      for (ai in game.area.getAllAI())
        if (ai.isAggressive &&
            ai.state == AI_STATE_ALERT)
          return true;
      return false;
    }

// a bare parasite: onto the nearest calm human (a dog when no human is about)
  function parasite(list: Array<_BotOption>): _BotOption
    {
      var pa = game.playerArea;
      if (want != null &&
          (want.state == AI_STATE_DEAD ||
           game.area.getAIByID(want.id) == null))
        want = null;
      var human = (want != null ? want : nearestMember());
      if (human == null)
        human = bot.nearestAI(true, takeable);
      var here = game.area.getAI(pa.x, pa.y);
      var o = bot.find(list, 'attachHost');
      if (o != null &&
          here != null &&
          takeable(here) &&
          (human == null ||
           here.isHuman))
        return o;
      var ai = (human != null ? human : bot.nearestAI(false, takeable));
      if (ai == null)
        return leaveArea(list);
      return bot.walk(ai.x, ai.y);
    }

// the nearest living follower the parasite may take: a member body is the safe pick, a cultist accepts it
  function nearestMember(): ai.AI
    {
      var pa = game.playerArea;
      var best: ai.AI = null;
      var bestD = 99;
      for (ai in game.area.getAllAI())
        if (ai.isPlayerCultist() &&
            ai.state != AI_STATE_DEAD &&
            takeable(ai))
          {
            var d = Std.int(Math.max(Math.abs(ai.x - pa.x), Math.abs(ai.y - pa.y)));
            if (d < bestD)
              {
                best = ai;
                bestD = d;
              }
          }
      return best;
    }

// a host to be swapped: the nearest human, stepped out beside
  function swap(list: Array<_BotOption>): _BotOption
    {
      var pa = game.playerArea;
      var human = bot.nearestAI(true, takeable);
      if (human == null)
        return leaveArea(list);
      if (Math.max(Math.abs(human.x - pa.x), Math.abs(human.y - pa.y)) <= 1)
        {
          prev = game.player.host;
          return bot.find(list, 'leaveHost');
        }
      return bot.walk(human.x, human.y);
    }

// out of the area, once nothing of the cult is fighting in it: a leader that dies as an area AI ends the
// cult, and an alerted follower left behind is lost one time in ten (Cult.leavePre)
  function leaveArea(list: Array<_BotOption>): _BotOption
    {
      for (ai in game.area.getAllAI())
        if (ai.isPlayerCultist() &&
            ai != game.player.host &&
            ai.state == AI_STATE_ALERT)
          return bot.find(list, 'skipTurn');
      return bot.leave(list);
    }

// ============================================================================================
// the library

  function library(list: Array<_BotOption>): _BotOption
    {
      var p = game.player;
      var pa = game.playerArea;
      // the book in hand: the stairs, which stand in a wall niche and are reached from beside
      if (cult.ordeals.MetamorphosisPhaseI.isHeld(game))
        {
          var o = bot.first(list, [ 'leaveArea' ]);
          if (o != null)
            return o;
          var st = bot.nearestObject('stairs');
          var w = (st != null ? bot.walkNear(st.x, st.y) : null);
          return (w != null ? w : bot.find(list, 'skipTurn'));
        }
      if (unlearned())
        {
          var o = bot.openOnce(list, UISTATE_BODY);
          if (o != null)
            return o;
        }
      // the armed members summoned first, and waited for: a careful player brings muscle to the library
      if (callIDs == null)
        {
          callIDs = muscle();
        }
      // one summon at a time: the next waits until the last member has arrived
      if (callIDs.length > 0)
        {
          var o = (game.cults[0].canCallHelp() ? bot.openOnce(list, UISTATE_CULT) : null);
          return (o != null ? o : bot.find(list, 'skipTurn'));
        }
      if (called > 0 &&
          waited < 40 &&
          followersHere() < called)
        {
          waited++;
          return bot.find(list, 'skipTurn');
        }
      // the hardiest summoned member as the host for the fight: the sign burns 2 a turn
      var best: ai.AI = null;
      for (ai in game.area.getAllAI())
        if (ai.isPlayerCultist() &&
            ai.state != AI_STATE_DEAD &&
            ai != p.host &&
            (best == null ||
             fightScore(ai) > fightScore(best)))
          best = ai;
      if (best != null &&
          fightScore(best) >= fightScore(p.host) + 3)
        {
          want = best;
          var d = Std.int(Math.max(Math.abs(best.x - pa.x), Math.abs(best.y - pa.y)));
          if (d > 1)
            return bot.walk(best.x, best.y);
          prev = p.host;
          return bot.find(list, 'leaveHost');
        }
      // the keeper first: its sign burns the host within reach and the parasite cannot attach to it
      var keeper: ai.AI = null;
      for (ai in game.area.getAllAI())
        if (ai.type == 'librarian' &&
            ai.state != AI_STATE_DEAD)
          keeper = ai;
      if (keeper != null)
        {
          foe = keeper;
          var d = Std.int(Math.max(Math.abs(keeper.x - pa.x), Math.abs(keeper.y - pa.y)));
          // a gun when the keeper is in sight, else the fists beside it
          if (p.host.inventory.getCurrentRangedWeapon() != null &&
              game.area.isVisible(pa.x, pa.y, keeper.x, keeper.y))
            return engage(list, keeper);
          if (d > 1)
            return bot.walkNear(keeper.x, keeper.y);
          return engage(list, keeper);
        }
      // the book from the lectern: room in the pocket, then Get from beside it
      if (needsRoom())
        {
          var o = bot.openOnce(list, UISTATE_BODY);
          if (o != null)
            return o;
        }
      var l = gen.library.LibraryGen.lectern(game.area.getCells());
      var o = bot.first(list, [ 'get', 'pickupMenu', 'learnObject' ]);
      if (o != null &&
          Math.max(Math.abs(l.x - pa.x), Math.abs(l.y - pa.y)) <= 1)
        return o;
      var w = bot.walkNear(l.x, l.y);
      return (w != null ? w : bot.find(list, 'skipTurn'));
    }

// the free members to summon: every armed one (a gun in the pocket), else the three hardiest; never the
// leader, whose death ends the cult
  function muscle(): Array<Int>
    {
      var c = game.cults[0];
      var ids = [];
      for (id in c.getFreeMembers(1))
        if (id != c.members[0].id &&
            c.getMemberByID(id).inventory.getCurrentRangedWeapon() != null)
          ids.push(id);
      if (ids.length > 0)
        return ids;
      for (id in c.getFreeMembers(1))
        if (id != c.members[0].id)
          ids.push(id);
      ids.sort(function(a, b) return c.getMemberByID(b).health - c.getMemberByID(a).health);
      return ids.slice(0, 3);
    }

// how many of the cult's followers stand in the area
  function followersHere(): Int
    {
      var n = 0;
      for (ai in game.area.getAllAI())
        if (ai.isPlayerCultist() &&
            ai != game.player.host &&
            ai.state != AI_STATE_DEAD)
          n++;
      return n;
    }

// the followers sent at a target first (target it, open the command menu, Destroy), then the host's own
// shot or blow; the menu is tried once a turn, it fails when the target is off screen
  function engage(list: Array<_BotOption>, target: ai.AI): _BotOption
    {
      var t = game.ui.hud.targeting;
      if (followersHere() > 0 &&
          !ordered(target) &&
          cmTurn != game.turns &&
          t.target != null &&
          t.target.ai == target)
        {
          var o = bot.find(list, 'commandMenu');
          if (o != null)
            {
              cmTurn = game.turns;
              return o;
            }
        }
      return strike(list, target);
    }

// do all the followers in the area have the attack order on this target?
  function ordered(target: ai.AI): Bool
    {
      for (ai in game.area.getAllAI())
        if (ai.isPlayerCultist() &&
            ai != game.player.host &&
            ai.state != AI_STATE_DEAD &&
            (ai.command.type != CMD_ATTACK ||
             ai.command.attackTargetID != target.id))
          return false;
      return true;
    }

// hit or shoot an AI: T into targeting, rotate to it, confirm, then `s` for a gun in range, else `a`
  function strike(list: Array<_BotOption>, target: ai.AI): _BotOption
    {
      var t = game.ui.hud.targeting;
      if (game.ui.hud.state == HUD_TARGETING)
        {
          // the target never comes round (out of the list): out of targeting, the turn passes
          if (rTurn != game.turns)
            {
              rTurn = game.turns;
              rCount = 0;
            }
          if (++rCount > 8)
            return bot.find(list, 'escape');
        }
      if (game.ui.hud.state == HUD_TARGETING)
        return bot.press('target ' + target.id, (t.targetingTarget != null &&
          t.targetingTarget.ai == target ? 'Enter' : 'Numpad6'), '', false);
      if (t.target != null &&
          t.target.ai == target)
        {
          if (t.canShootTarget())
            return bot.press('key s shoot ' + target.id, 'KeyS', 's', false);
          if (t.canAttackTarget())
            return bot.press('key a hit ' + target.id, 'KeyA', 'a', false);
        }
      // targeted but out of reach (it backed off): close in
      if (t.target != null &&
          t.target.ai == target)
        {
          var w = bot.walkNear(target.x, target.y);
          return (w != null ? w : bot.find(list, 'skipTurn'));
        }
      // T finds nothing (off screen, no line): the turn passes instead of T again
      if (tTurn != game.turns)
        {
          tTurn = game.turns;
          tCount = 0;
        }
      if (++tCount > 2)
        return bot.find(list, 'skipTurn');
      return bot.press('key t target ' + target.id, 'KeyT', 't', true);
    }
}
