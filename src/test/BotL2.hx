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

import const.Bazaar;
import const.CultBaseConst;
import game.Game;
import test.Bot;

// the numbers of one fight in a mission area, printed as @stat lines when it ends
typedef _Fight = {
  var mission: cult.Mission; // the mission whose area it is
  var areaID: Int; // the area it is fought in
  var kind: String; // raid, defense, heresy, strike, library
  var rival: String; // the rival's info id ('' when none)
  var turn0: Int; // the turn it began on
  var hp: Int; // the health the hosts lost
  var hostsLost: Int; // the hosts that died
  var rebirths: Int; // the parasite's own deaths
  var membersIn: Int; // the most followers in the area at once
  var membersLost: Int; // the followers that died
  var killsOurs: Int; // the enemies that died
  var altarFrom: Int; // the turn the altar was first hit (-1: not yet)
  var altarTurns: Int; // the turns from the first hit to its fall (-1: not yet)
  var host: ai.AI; // the host of the last step
  var hostHP: Int; // its health then
  var rebirthing: Bool; // a rebirth under way
  var foes: Map<Int, ai.AI>; // the enemies seen alive
  var gone: Map<Int, Bool>; // the dead ones already counted, ours and theirs
  var heartFrom: Int; // the base heart's health when a defense began
  var custodesFrom: Int; // the custodes standing when a defense began
}

// one thing the base grows in Forma: an organ (with the way a turret faces) or a custos
typedef _Build = {
  var organ: _CultBaseOrganType; // the organ to grow (ignored for a custos)
  var custos: String; // the custos type to craft, null for an organ
  var x: Int; // the tile
  var y: Int;
  var dir: Int; // the way a turret faces: 0 north, 1 east, 2 south, 3 west
  var tend: Int; // the tend row to run on the organ standing on the tile (0 upgrade, 1 repair), -1 to grow one
}

class BotL2
{
  // the policy of the run in play, for Headless to flush the last fight's numbers
  public static var current: BotL2 = null;
  // the damage and kills in the fight in hand by who dealt them, and what the custodes soaked (null
  // between fights); filled by the harness's own wrap of AI.onDamage, no game code
  static var dealt: Map<String, Int> = null;
  static var wrapped = false;
  // the level the bot raises its Caldarium to (2 custodes a level); the harness start step
  // `bot-caldarium3` sets 3
  public static var caldariumLevel = 1;
  // the level the bot raises its passage Porta to right after the turrets' second; the harness start step
  // `bot-porta3` sets 3
  public static var portaLevel = 1;
  // the bot rings the heart with ribwalls once its turrets stand; the harness start step `bot-walls`
  public static var walls = false;
  // research and culls wait while they would leave fewer than 3 free members for a defense; the harness start
  // step `bot-garrison` sets it (off by default: measured, it slowed the reveals 3x and freed no one, as the
  // other ordeals hold the members)
  public static var garrison = false;
  // a host under this energy is swapped for a fresh one before anything else
  static inline var SWAP_ENERGY = 25;
  // a region trip needs this much host energy per cell of distance (the wilderness costs 10 a step), plus
  // what the area at the other end takes
  static inline var TRIP_PER_CELL = 10;
  static inline var TRIP_BASE = 40;
  // research, a cull and a recruit are started only below this base pressure (a defense at 30 finds the
  // followers locked in them else), and an unpaid one is annulled from the second on, or in a defense
  static inline var HOLD_PRESSURE = 12;
  static inline var ANNUL_PRESSURE = 22;
  // a raid waits for the free members to heal to this percent, or this many steps of rest
  static inline var REST_HEALTH = 85;
  static inline var REST_STEPS = 60;
  // the steps a leaving host waits for followers still fighting
  static inline var LEAVE_WAIT = 12;
  // the turns an AI the parasite could not attach to is left alone
  static inline var BAD_TURNS = 30;
  // the turns between calls of the faithful for want of a host
  static inline var RE_MUSTER = 20;
  // the turrets the base grows round its heart, and the free ring left round it
  static inline var TURRETS = 4;
  static inline var RING_MIN = 2;
  // how far out a turret (or any organ) may stand
  static inline var RING_FAR = 8;
  // a Caldarium and custodes are grown too, once the base has turrets round the heart
  static inline var CUSTODES = true;
  // the Tardans pools laid on the attackers' way, and the level the heart is raised to
  static inline var TRAPS = 2;
  static inline var HEART_LEVEL = 3;
  // the steps from every habitat exit the ritual (the heart) is held at least, where the habitat has them
  static inline var EXIT_WALK = 8;
  // the members kept free for a defense while research and culls run (with `bot-garrison`), and the members
  // each of those takes
  static inline var GARRISON = 3;
  static inline var ORDEAL_MEMBERS = 2;
  // the steps one purchase or recruit may take in the Cult window before it is given up on
  static inline var PREP_STEPS = 14;
  // the Seek the pure price (RecruitFollower): money and combat power
  static inline var RECRUIT_MONEY = 10000;
  static inline var RECRUIT_COMBAT = 2;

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
  var leaveWait = 0; // the steps spent waiting to leave for a follower still fighting
  var areaID = -1; // the area of the last step (the muster starts again in a new one)
  var fight: _Fight = null; // the fight under way in a mission area
  var culled = new Map<Int, Bool>(); // the rivals struck once already, by cult id
  var rested = 0; // the steps spent resting before a raid
  var reMuster = -100; // the turn the faithful were last called again for want of a host
  var bad = new Map<Int, Int>(); // the AIs the parasite failed to attach to (clothing it cannot pierce), by the turn
  var aTurn = -1; // the turn attachHost was last chosen in
  var aID = -1; // and the AI it was for
  var spot: { x: Int, y: Int } = null; // the open cell the habitat ritual is channelled on (null: not chosen yet)
  var equipFor = -1; // the follower the Bazaar's equip list is open for
  var prepTries = new Map<String, Int>(); // the Cult window steps spent on each purchase or recruit, by plan key
  var bought = 0; // the Bazaar items bought
  var recruited = 0; // the followers sought
  var mended = 0; // the organs mended in Forma
  var built = 0; // the organs and custodes grown in Forma
  var badBuild = new Map<String, Bool>(); // the Forma tiles a build did not take on, by type and tile
  var defenses = 0; // the base defenses begun so far: the stats of the Nth are under kind prepN
  var annulPage: cult.Ordeal = null; // the ordeal whose page was opened to annul it
  var spend = new Map<String, Int>(); // what the cult paid, by '<money|power|stock>_<what for>'
  var spendFor = ''; // what the next payment is for (set when the payment is chosen)
  var ledgerFrom: { money: Int, power: Int, stock: Int } = null; // the cult's purses at the last step
  var econFrom = -1; // the turn PHASE2 was first seen on (-1: not yet)
  var econBucket = -1; // the 200-turn bucket the combat resource was last sampled in

  public function new(b: Bot, g: Game)
    {
      bot = b;
      game = g;
      current = this;
    }

// one step of the policy, or null for the random fallback
  public function step(list: Array<_BotOption>): _BotOption
    {
      var ui = game.ui;
      var c = game.cults[0];
      track();
      ledger();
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
        {
          return first(list, 'command.attack', 'escape');
        }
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
      if (ui.hud.state == HUD_BASE_BUILDING)
        return forma(list);
      if (ui.hud.state != HUD_DEFAULT)
        return bot.find(list, 'escape');
      if (game.location == LOCATION_REGION)
        return region(list);
      if (game.location == LOCATION_AREA)
        return area(list);
      return null;
    }

// the cult's purses since the last step: a drop in money or power is a payment for what the last choice was
// (`spendFor`), a drop in the base stockpile with Forma open is the base's growing; plus the combat resource
// sampled every 200 turns after PHASE2 (kind econ)
  function ledger()
    {
      var c = game.cults[0];
      var r = c.resources;
      var now = {
        money: r.money,
        power: r.combat + r.media + r.lawfare + r.corporate + r.political + r.occult,
        stock: (c.base != null ? c.base.resources.flesh + c.base.resources.blood + c.base.resources.bone : 0),
      };
      if (ledgerFrom != null)
        {
          var pay = function(kind: String, what: String, n: Int)
            {
              if (n > 0)
                spend[kind + '_' + what] = (spend.exists(kind + '_' + what) ? spend[kind + '_' + what] : 0) + n;
            };
          pay('money', spendFor == '' ? 'other' : spendFor, ledgerFrom.money - now.money);
          pay('power', spendFor == '' ? 'other' : spendFor, ledgerFrom.power - now.power);
          if (game.ui.hud.state == HUD_BASE_BUILDING)
            pay('stock', 'forma', ledgerFrom.stock - now.stock);
        }
      ledgerFrom = now;
      spendFor = '';
      if (stage() == 'done')
        {
          if (econFrom < 0)
            econFrom = game.turns;
          var b = Std.int((game.turns - econFrom) / 200);
          if (b != econBucket)
            {
              econBucket = b;
              Headless.stat('econ', 'combat_t' + (b * 200), r.combat);
              Headless.stat('econ', 'money_t' + (b * 200), r.money);
            }
        }
    }

// what an ordeal's payment is for, in the ledger's words
  function spendKind(o: cult.Ordeal): String
    {
      return Std.isOfType(o, cult.ordeals.HereticalOrdeal) ? 'heresy' :
        Std.isOfType(o, cult.ordeals.RecruitFollower) ? 'recruit' :
        Std.isOfType(o, cult.ordeals.RivalResearch) ? 'research' :
        Std.isOfType(o, cult.ordeals.RivalStrike) ? 'cull' : 'other';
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
                    // one already here (the call for help brought it) is not called again
                    if (game.area.getAIByID(x.action.obj.memberID) != null)
                      return bot.find(list, 'escape');
                    called++;
                    return x;
                  }
              }
          if (root != null)
            return root;
          return bot.find(list, 'escape');
        }
      if (st == 'done')
        return loopCult(list);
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
      // a host that cannot make the trip, a bare parasite, the leader: into the nearest calm area, where
      // a fresh host is found (Bot.region picks it and enters)
      var spent = (p.state != PLR_STATE_HOST ||
        p.host.energy < SWAP_ENERGY ||
        onLeader());
      if (spent)
        return bot.region(list);
      if (st == 'done')
        return loopRegion(list);
      // the cult window opens Metamorphosis I wherever the player is
      if (st == 'start1')
        {
          var o = bot.openOnce(list, UISTATE_CULT);
          return (o != null ? o : bot.find(list, 'skipTurn'));
        }
      var goal = (st == 'library' ? libraryCell() : habitatCell());
      if (goal == null)
        return null;
      return trip(list, goal, st);
    }

// a trip to a region cell and into its area: a fresh host first when the one in hand cannot make it
  function trip(list: Array<_BotOption>, goal: { x: Int, y: Int }, label: String): _BotOption
    {
      var p = game.player;
      var pr = game.playerRegion;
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
        label: 'travel ' + goal.x + ',' + goal.y + ' (' + label + ')',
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
      return (o != null ? missionCell(o.missions[0]) : null);
    }

// the region cell a mission's marker stands on: its marker area (a habitat's own area counts), else its
// own coordinates
  function missionCell(m: cult.Mission): { x: Int, y: Int }
    {
      for (a in game.region)
        if (a.x >= 0 &&
            (a.id == m.markerAreaID ||
             (m.markerAreaID >= 0 &&
              a.hasHabitat &&
              a.habitatAreaID == m.markerAreaID) ||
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
          return wait(list, 'walk failed at ' + game.playerArea.x + ',' + game.playerArea.y);
        }
      // a host put to sleep or paralysed (a Pharaonic Slumber altar's eye) refuses every action: the turn passes
      if (p.state == PLR_STATE_HOST &&
          (p.host.effects.has(EFFECT_SLEEP) ||
           p.host.effects.has(EFFECT_PARALYSIS)))
        return wait(list, 'host held');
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
      // a mission area after the metamorphoses is fought in; once it is won (or anywhere else) the way on
      // is the generic one below: a fresh host, out
      if (st == 'done')
        {
          var m = game.cults[0].ordeals.getAreaMission(game.area);
          if (m != null)
            return fightMission(list, m);
        }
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
      // the leader ridden in a habitat: out first, to a city (a free human host is taken there)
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
              // the heart grows beside the player: an open cell first, a corner would wall the player in
              if (spot == null)
                spot = openSpot();
              if (spot != null &&
                  (pa.x != spot.x ||
                   pa.y != spot.y) &&
                  ordeal(cult.ordeals.MetamorphosisPhaseII) == null)
                return bot.walk(spot.x, spot.y);
              var o = bot.openOnce(list, UISTATE_CULT);
              return (o != null ? o : bot.find(list, 'skipTurn'));
            }
          if (st == 'done')
            return restInBase(list);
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
      return (!bad.exists(ai.id) ||
         game.turns - bad[ai.id] >= BAD_TURNS) &&
        ai.command.type != CMD_LEAVE_AREA &&
        (ai == want ||
         (ai.id != game.cults[0].members[0].id &&
          ai != prev &&
          ai.canAttach()));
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
            !ai.isCustos &&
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
            !ai.isCustos &&
            ai.state == AI_STATE_ALERT)
          return true;
      return false;
    }

// a bare parasite: onto the nearest calm human (a dog when no human is about)
  function parasite(list: Array<_BotOption>): _BotOption
    {
      var pa = game.playerArea;
      var p0 = game.player;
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
        {
          // the same attach refused twice in a turn (its clothing): not that one
          if (aTurn == game.turns &&
              aID == here.id)
            bad.set(here.id, game.turns);
          else
            {
              aTurn = game.turns;
              aID = here.id;
              return o;
            }
        }
      var ai = (human != null ? human : bot.nearestAI(false, takeable));
      if (ai == null)
        {
          if (!p0.inMissionArea())
            return leaveArea(list);
          // nobody left to ride in a fight: the faithful are called again, every so often
          if (game.turns - reMuster >= RE_MUSTER &&
              (callIDs == null ||
               callIDs.length == 0))
            {
              reMuster = game.turns;
              callIDs = null;
              called = 0;
              waited = 0;
            }
          var su = summon(list);
          return (su != null ? su : wait(list, 'no host to take'));
        }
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
            ai.state == AI_STATE_ALERT &&
            leaveWait++ < LEAVE_WAIT)
          return wait(list, 'alerted follower');
      // the way out on offer (beside its object): taken; else the walk to beside the exit object, which
      // is no cell to stand on (a habitat's ladder, a sewer hatch)
      if (bot.first(list, [ 'leaveArea', 'enterSewers', 'learnObject' ]) != null)
        {
          var o = bot.leave(list);
          return (o != null ? o : wait(list, 'leave refused'));
        }
      var exit = bot.nearestObject(game.area.isHabitat ? 'habitat_exit' : game.area.info.exit);
      if (exit == null)
        return wait(list, 'no way out');
      var w = (game.area.isWalkable(exit.x, exit.y) ? bot.walk(exit.x, exit.y) : bot.walkNear(exit.x, exit.y));
      return (w != null ? w : wait(list, 'beside the exit'));
    }

// ============================================================================================
// after the metamorphoses: research, cull, raze, heresies and base defenses
// the rival the loop works on: the combat one while it stands, then the other, or null
// the combat rival still standing, or null
  function combatRival(): cult.RivalCult
    {
      var rivals = game.getRivalCults(true);
      // the combat rival first, once it is wiped the other one
      for (r in rivals)
        if (r.rivalTactic == RIVAL_COMBAT)
          return r;
      return (rivals.length > 0 ? rivals[0] : null);
    }

// the rival an ordeal is about, -1 when it is about none
  function rivalIDOf(o: cult.Ordeal): Int
    {
      if (Std.isOfType(o, cult.ordeals.RivalResearch))
        return cast(o, cult.ordeals.RivalResearch).rivalCultID;
      if (Std.isOfType(o, cult.ordeals.RivalStrike))
        return cast(o, cult.ordeals.RivalStrike).rivalCultID;
      if (Std.isOfType(o, cult.ordeals.RivalAttack))
        return cast(o, cult.ordeals.RivalAttack).rivalCultID;
      if (Std.isOfType(o, cult.ordeals.HereticalOrdeal))
        return cast(o, cult.ordeals.HereticalOrdeal).rivalCultID;
      if (Std.isOfType(o, cult.ordeals.BaseDefense))
        return cast(o, cult.ordeals.BaseDefense).cultID;
      return -1;
    }

// is an ordeal of this class running against the rival?
  function running(cls: Class<cult.Ordeal>, r: cult.RivalCult): Bool
    {
      for (o in game.cults[0].ordeals.list)
        if (Std.isOfType(o, cls) &&
            rivalIDOf(o) == r.id)
          return true;
      return false;
    }

// are the free members healed enough for a raid (or has the wait run its length)?
  function isRested(): Bool
    {
      var c = game.cults[0];
      for (id in c.getFreeMembers(1))
        {
          var m = c.getMemberByID(id);
          if (m.health * 100 < m.maxHealth * REST_HEALTH)
            return rested >= REST_STEPS;
        }
      return true;
    }

// the ordeal the loop starts next, as the id of its Initiate entry (research the combat rival to its base,
// cull it once under pressure, raze it), or null
  function initiateWant(): String
    {
      var r = combatRival();
      if (r == null)
        return null;
      var base = game.cults[0].base;
      var quiet = quiet();
      if (r.rivalRevealedLevel < 3 &&
          quiet &&
          keepsGarrison() &&
          !running(cult.ordeals.RivalResearch, r))
        return 'rivalResearch';
      if (!culled.exists(r.id) &&
          quiet &&
          keepsGarrison() &&
          r.rivalRevealedLevel >= 1 &&
          r.members.length >= 2 &&
          !running(cult.ordeals.RivalStrike, r))
        return 'rivalStrike';
      if (r.rivalRevealedLevel >= 3 &&
          !running(cult.ordeals.RivalAttack, r) &&
          isRested())
        return 'rivalAttack';
      return null;
    }

// would the free members left once a research or a cull takes its own still hold the garrison: 3 besides the
// leader, or as many as a small roster can spare beside the ordeal
  function keepsGarrison(): Bool
    {
      if (!garrison)
        return true;
      var c = game.cults[0];
      var free = [ for (id in c.getFreeMembers(1)) if (id != c.members[0].id) id ].length;
      return free - ORDEAL_MEMBERS >= Std.int(Math.min(GARRISON, c.members.length - 1 - ORDEAL_MEMBERS));
    }

// is the base quiet: no defense under way and its pressure low, so an ordeal started now is paid before the next
  function quiet(): Bool
    {
      var base = game.cults[0].base;
      return base.activeDefenseMissionID < 0 &&
        base.attackPressure < HOLD_PRESSURE;
    }

// an unpaid ordeal to annul so its followers are free for a defense close at hand or under way, or null
  function annulTarget(): cult.Ordeal
    {
      var c = game.cults[0];
      if (c.base == null ||
          (c.base.activeDefenseMissionID < 0 &&
           c.base.attackPressure < ANNUL_PRESSURE))
        return null;
      var pay = payable();
      for (o in c.ordeals.list)
        if ((Std.isOfType(o, cult.ordeals.RivalResearch) ||
             Std.isOfType(o, cult.ordeals.RecruitFollower) ||
             Std.isOfType(o, cult.ordeals.RivalStrike)) &&
            o != pay &&
            o.getLockedCultists().length > 0)
          return o;
      return null;
    }

// an ordeal the loop pays for (a heresy, the combat rival's research) that the cult can pay now, or null
  function payable(): cult.Ordeal
    {
      var r = combatRival();
      for (o in game.cults[0].ordeals.list)
        if (Std.isOfType(o, cult.ordeals.HereticalOrdeal) ||
            Std.isOfType(o, cult.ordeals.RecruitFollower) ||
            (Std.isOfType(o, cult.ordeals.RivalResearch) &&
             r != null &&
             rivalIDOf(o) == r.id))
          for (a in o.getActions())
            if (StringTools.startsWith(a.id, 'spend.'))
              return o;
      return null;
    }

// the Cult window after the metamorphoses: an ordeal's page pays its price (power before money), the root
// opens the ordeal that can be paid, else starts the one the loop wants
  function loopCult(list: Array<_BotOption>): _BotOption
    {
      var money: _BotOption = null;
      for (x in list)
        if (x.id != null &&
            StringTools.startsWith(x.id, 'spend.'))
          {
            spendFor = spendKind(payable());
            if (x.id == 'spend.money')
              money = x;
            else return x;
          }
      if (money != null)
        return money;
      var o = payable();
      if (o != null)
        for (x in list)
          if (x.id != null &&
              StringTools.startsWith(x.id, 'ordeal_') &&
              x.action.obj.ordeal == o)
            return x;
      // an unpaid ordeal that holds the followers a defense needs: its page, then Annul
      var an = annulTarget();
      if (an != null)
        {
          var a = bot.find(list, 'annul');
          if (a != null &&
              annulPage == an)
            {
              annulPage = null;
              return a;
            }
          for (x in list)
            if (x.id != null &&
                StringTools.startsWith(x.id, 'ordeal_') &&
                x.action.obj.ordeal == an)
              {
                annulPage = an;
                return x;
              }
        }
      var want = initiateWant();
      if (want != null)
        {
          for (x in list)
            if (x.id == want &&
                x.action.obj.rivalCultID == combatRival().id)
              {
                if (want == 'rivalStrike')
                  culled[combatRival().id] = true;
                return x;
              }
          var i = bot.find(list, 'initiateOrdeal');
          if (i != null)
            return i;
        }
      // the preparation: followers armed from BazaarNet, a follower sought
      var plan = equipPlan();
      if (plan != null)
        return bazaar(list, plan);
      if (recruitWanted())
        return recruit(list);
      return bot.find(list, 'escape');
    }

// the region map after the metamorphoses: the Cult window when it has business, the next mission's area,
// else a turn of rest
  function loopRegion(list: Array<_BotOption>): _BotOption
    {
      if (initiateWant() != null ||
          payable() != null ||
          annulTarget() != null ||
          prepWants())
        {
          var o = bot.openOnce(list, UISTATE_CULT);
          if (o != null)
            return o;
        }
      var m = nextMission();
      var cell = (m == null ? null :
        isDefense(m) ? habitatCell() : missionCell(m));
      if (cell != null)
        return trip(list, cell, 'mission');
      // nothing to do: home, to rest in the base
      var home = habitatCell();
      if (home != null)
        return trip(list, home, 'home');
      rested++;
      return bot.find(list, 'skipTurn');
    }

// the mission to run next: a base defense under way, a heresy that cannot be paid, a cull, the raid (once
// the cult is rested)
  function nextMission(): cult.Mission
    {
      var c = game.cults[0];
      if (c.base != null &&
          c.base.activeDefenseMissionID >= 0)
        {
          var d = c.ordeals.getMissionByID(c.base.activeDefenseMissionID);
          if (d != null)
            return d;
        }
      var pay = payable();
      var classes: Array<Class<cult.Ordeal>> = [ cult.ordeals.HereticalOrdeal, cult.ordeals.RivalStrike, cult.ordeals.RivalAttack ];
      for (cls in classes)
        for (o in c.ordeals.list)
          if (Std.isOfType(o, cls) &&
              o != pay &&
              o.missions.length > 0 &&
              !o.missions[0].isCompleted &&
              (cls != cult.ordeals.RivalAttack ||
               isRested()))
            return o.missions[0];
      return null;
    }

// is the mission a base defense: a rival's attackers or the Group's team
  function isDefense(m: cult.Mission): Bool
    {
      return Std.isOfType(m, cult.missions.BaseDefense) ||
        Std.isOfType(m, cult.missions.TeamBaseDefense);
    }

// the enemies of a mission still alive in its area: the raid's defenders, the marked targets, a base
// defense's attackers
  function enemies(m: cult.Mission): Array<ai.AI>
    {
      var foes = [];
      var p = game.player;
      var raid: cult.missions.RivalBase = (Std.isOfType(m, cult.missions.RivalBase) ? cast m : null);
      for (ai in game.area.getAllAI())
        if (ai.state != AI_STATE_DEAD &&
            ai.state != AI_STATE_PRESERVED &&
            ai != p.host &&
            !ai.isPlayerCultist() &&
            !ai.isCustos &&
            (raid != null ? (ai.isCultist && ai.cultID == raid.rivalCultID) :
             isDefense(m) ? ai.isAggressive :
             m.isTarget(ai)))
          foes.push(ai);
      return foes;
    }

// the nearest of the raid's altar parts still standing, or null
  function altarObject(): objects.base.RivalBaseOrganObject
    {
      var pa = game.playerArea;
      var best: objects.base.RivalBaseOrganObject = null;
      var bestD = 0;
      for (o in game.area.getObjects())
        if (o.type == 'rival_base_organ')
          {
            var part: objects.base.RivalBaseOrganObject = cast o;
            var d = Std.int(Math.max(Math.abs(o.x - pa.x), Math.abs(o.y - pa.y)));
            if (part.organType == RIVAL_SANCTUM &&
                !part.destroyed &&
                (best == null ||
                 d < bestD))
              {
                best = part;
                bestD = d;
              }
          }
      return best;
    }

// a step in a mission area: the muster, what the host carries learned, the nearest enemy (shot from where
// it is seen, else closed in on), then the raid's altar; a turn passes while nothing shows
  function fightMission(list: Array<_BotOption>, m: cult.Mission): _BotOption
    {
      var p = game.player;
      var pa = game.playerArea;
      rested = 0;
      var foes = enemies(m);
      // a defense under fire is fought with the host at hand: the summons go out (the Cult window costs no
      // turn), but no turn is spent waiting for them or changing hosts while the heart is shot at
      if (isDefense(m) &&
          foes.length > 0)
        {
          if (callIDs == null)
            callIDs = muscle();
          if (callIDs.length > 0 &&
              game.cults[0].canCallHelp())
            {
              var o = bot.openOnce(list, UISTATE_CULT);
              if (o != null)
                return o;
            }
        }
      else
        {
          var mu = muster(list);
          if (mu != null)
            return mu;
        }
      if (unlearned())
        {
          var o = bot.openOnce(list, UISTATE_BODY);
          if (o != null)
            return o;
        }
      var near: ai.AI = null;
      var nearD = 0;
      for (ai in foes)
        {
          var d = Std.int(Math.max(Math.abs(ai.x - pa.x), Math.abs(ai.y - pa.y)));
          if (near == null ||
              d < nearD)
            {
              near = ai;
              nearD = d;
            }
        }
      if (near != null)
        {
          foe = near;
          if (nearD <= 1 ||
              (p.host.inventory.getCurrentRangedWeapon() != null &&
               game.area.isVisible(pa.x, pa.y, near.x, near.y)))
            return engage(list, near);
          var w = bot.walkNear(near.x, near.y);
          return (w != null ? w : wait(list, 'beside ' + near.type + ' ' + near.id));
        }
      if (Std.isOfType(m, cult.missions.RivalBase))
        {
          var altar = altarObject();
          if (altar != null)
            {
              var a = bot.find(list, 'attackRivalBaseOrgan');
              if (a != null)
                return a;
              var w = bot.walkNear(altar.x, altar.y);
              return (w != null ? w : wait(list, 'beside the altar'));
            }
        }
      return wait(list, 'no enemy in ' + m.name);
    }

// a turn passes, the reason in the trail
  function wait(list: Array<_BotOption>, why: String): _BotOption
    {
      var o = bot.find(list, 'skipTurn');
      return (o == null ? null : {
        kind: o.kind,
        label: o.label + ' (' + why + ')',
        f: o.f,
        id: o.id,
      });
    }

// the habitat cell for the ritual (the heart grows beside the player): the most open (a corner or a corridor
// would be walled in) of those at least EXIT_WALK steps from every habitat exit, so the attackers have a way in
// for the turrets to cover (the farthest walk when none is that far), nearer the player on a tie; null when the
// habitat has none
  function openSpot(): { x: Int, y: Int }
    {
      var exits: Array<_Point> = [ for (o in game.area.getObjects()) if (o.type == 'habitat_exit') { x: o.x, y: o.y } ];
      var fromExit = walkDist(exits);
      // each free cell's openness: the walkable cells round it
      var cells = [];
      for (x in 0...game.area.width)
        for (y in 0...game.area.height)
          if (game.area.isWalkable(x, y) &&
              !game.area.hasObjectAt(x, y) &&
              game.area.getAI(x, y) == null)
            {
              var n = 0;
              for (dx in -3...4)
                for (dy in -3...4)
                  if (game.area.isWalkable(x + dx, y + dy) &&
                      !game.area.hasObjectAt(x + dx, y + dy))
                    n++;
              cells.push({ x: x, y: y, n: n });
            }
      var far = 0;
      for (c in cells)
        if (fromExit.exists(c.x * 1000 + c.y) &&
            fromExit[c.x * 1000 + c.y] > far)
          far = fromExit[c.x * 1000 + c.y];
      var need = (far < EXIT_WALK ? far : EXIT_WALK);
      // the most open of the cells far enough out
      var pa = game.playerArea;
      var best: { x: Int, y: Int } = null;
      var bestScore = 0;
      for (c in cells)
        {
          var d = fromExit.get(c.x * 1000 + c.y);
          var score = c.n * 1000 - Std.int(Math.max(Math.abs(c.x - pa.x), Math.abs(c.y - pa.y)));
          if (d != null &&
              d >= need &&
              (best == null ||
               score > bestScore))
            {
              best = { x: c.x, y: c.y };
              bestScore = score;
            }
        }
      return best;
    }

// ============================================================================================
// the preparation: what the cult buys, seeks and grows before the first base defense

// the follower the BazaarNet equips next and with what (everyone a rifle, then everyone armour), or null
// when none is lacking or the cult cannot pay
  function equipPlan(): { memberID: Int, itemID: String }
    {
      var c = game.cults[0];
      for (item in [ 'assaultRifle', 'kevlarArmor' ])
        {
          var price = Bazaar.bazaarPrices.get(item);
          if (c.resources.money < price.money ||
              c.resources.combat < price.combat)
            continue;
          for (m in c.members)
            if (m != c.members[0] &&
                c.getMemberStatus(m.id) == '' &&
                (prepTries.get(m.id + '/' + item) == null ||
                 prepTries.get(m.id + '/' + item) <= PREP_STEPS) &&
                (item == 'kevlarArmor' ?
                  (m.inventory.clothing == null ||
                   m.inventory.clothing.id != item) :
                  m.inventory.getCurrentRangedWeapon() == null))
              return {
                memberID: m.id,
                itemID: item,
              };
        }
      return null;
    }

// is a follower worth seeking (a combat one): the roster has room, a free member to send, the price in hand,
// everyone armed already, none being sought
  function recruitWanted(): Bool
    {
      var c = game.cults[0];
      if (c.members.length >= c.maxSize() ||
          !quiet() ||
          c.getFreeMembers(1).length == 0 ||
          c.resources.money < RECRUIT_MONEY ||
          c.resources.combat < RECRUIT_COMBAT ||
          equipPlan() != null ||
          (prepTries.get('recruit/' + c.members.length) != null &&
           prepTries.get('recruit/' + c.members.length) > PREP_STEPS))
        return false;
      for (o in c.ordeals.list)
        if (Std.isOfType(o, cult.ordeals.RecruitFollower))
          return false;
      return true;
    }

// has the preparation business in the Cult window
  function prepWants(): Bool
    {
      return equipPlan() != null ||
        recruitWanted();
    }

// one step towards buying the planned item: BazaarNet, Equip member, the member, the item
  function bazaar(list: Array<_BotOption>, plan: { memberID: Int, itemID: String }): _BotOption
    {
      var key = plan.memberID + '/' + plan.itemID;
      prepTries[key] = (prepTries.exists(key) ? prepTries[key] : 0) + 1;
      var buy = bot.find(list, 'bazaarBuy.' + plan.itemID);
      if (buy != null)
        {
          // the list opened for another follower: back to the member list
          if (equipFor != plan.memberID)
            return bot.first(list, [ 'back', 'escape' ]);
          bought++;
          spendFor = 'bazaar';
          return buy;
        }
      for (x in list)
        if (x.id == 'bazaarMember' &&
            x.action.obj.memberID == plan.memberID)
          {
            equipFor = plan.memberID;
            return x;
          }
      return bot.first(list, [ 'bazaarEquip', 'bazaar', 'back', 'escape' ]);
    }

// one step towards seeking a combat follower: Initiate, Seek the pure, Combat
  function recruit(list: Array<_BotOption>): _BotOption
    {
      var key = 'recruit/' + game.cults[0].members.length;
      prepTries[key] = (prepTries.exists(key) ? prepTries[key] : 0) + 1;
      for (x in list)
        if (x.id == 'recruit' &&
            x.action.obj != null &&
            x.action.obj.type == 'combat')
          {
            recruited++;
            return x;
          }
      for (x in list)
        if (x.id == 'recruit')
          return x;
      return bot.first(list, [ 'initiateOrdeal', 'escape' ]);
    }

// the next thing the base grows with what its stockpile holds, in this order: a Nidus Murium (the stockpile has
// no bone income else), a turret, a second Nidus, the other turrets, the Porta across the attackers' way (or,
// with bot-walls, the ribwall ring round the heart), the Tardans pools, the heart's second level, the turrets' second (piercing), a Caldarium,
// custodes to its cap, the heart's third level, then the upgrades; null when nothing is to grow or the
// stockpile cannot pay for the next one yet
  function buildPlan(): _Build
    {
      var base = game.cults[0].base;
      if (base == null ||
          game.area == null ||
          game.area.id != base.areaID)
        return null;
      // what the last defense broke is mended first: the heart, then the broken organs, defenses before the rest
      var hurt = base.organs.filter(function(o) return o.broken || o == base.getHeart() && o.health < o.maxHealth());
      hurt.sort(function(a, b) return (a.type == COR_NEFANDUM ? 0 : a.type == SPINE_TURRET ? 1 : 2) - (b.type == COR_NEFANDUM ? 0 : b.type == SPINE_TURRET ? 1 : 2));
      for (o in hurt)
        if (!badBuild.exists('tend/' + o.id + '/' + o.health + '/' + o.level) &&
            base.validateRepair(o) == '')
          return {
            organ: o.type,
            custos: null,
            x: o.x,
            y: o.y,
            dir: 0,
            tend: 1,
          };
      var turrets = [ for (o in base.organs) if (o.type == SPINE_TURRET) o ];
      var nests = [ for (o in base.organs) if (o.type == RAT_NEST) o ].length;
      var afford = function(type: _CultBaseOrganType) return base.resources.canAfford(CultBaseConst.buildCost(type));
      if (nests == 0)
        return (afford(RAT_NEST) ? ringSpot(base, RAT_NEST, RING_MIN) : null);
      // (a spot not found, a short way's cover full or a cramped heart: on to the rest, never stalled there)
      var t = (turrets.length < TURRETS ? turretSpot(base, turrets) : null);
      if (turrets.length == 0 &&
          t != null)
        return (afford(SPINE_TURRET) ? t : null);
      var n = (nests == 1 ? ringSpot(base, RAT_NEST, RING_MIN) : null);
      if (n != null)
        return (afford(RAT_NEST) ? n : null);
      if (t != null)
        return (afford(SPINE_TURRET) ? t : null);
      var heart = base.getHeart();
      // the passage Porta: a ribwall cut across the attackers' way, paid for only with the gate's price beside
      // it, and the gate grown over it the step after (a ribwall out past the first ring is only ever this one)
      if (!walls)
        {
          for (o in base.organs)
            if (o.type == RIBWALL &&
                ring(heart, o.x, o.y) >= 2 &&
                !badBuild.exists('tend/' + o.id + '/' + o.health + '/' + o.level))
              return (afford(RIBGATE) ? {
                organ: RIBGATE,
                custos: null,
                x: o.x,
                y: o.y,
                dir: 0,
                tend: 2,
              } : null);
          if (!base.hasWorkingOrgan(RIBGATE))
            {
              var g = gateSpot(base, turrets);
              var wall = CultBaseConst.buildCost(RIBWALL);
              var gate = CultBaseConst.buildCost(RIBGATE);
              if (g != null)
                return (base.resources.canAfford(new cult.base.CultBaseResources(wall.flesh + gate.flesh, wall.blood + gate.blood, wall.bone + gate.bone)) ? g : null);
            }
        }
      // the Tardans pools where the turrets' lines cross the way
      if ([ for (o in base.organs) if (o.type == BLOOD_TRAP) o ].length < TRAPS)
        {
          var t = trapSpot(base, turrets);
          if (t != null)
            return (afford(BLOOD_TRAP) ? t : null);
        }
      // the heart's second level, saved up for: 20 more health to lose before the base falls
      if (heart.level < 2)
        return upgrade(base, heart);
      // the turrets to level 2, where a spine pierces worn armor (the Group's kevlar), saved up for
      for (t in turrets)
        if (t.level < 2)
          return upgrade(base, t);
      // the Porta to the bot's target level, saved up for
      for (o in base.organs)
        if (o.type == RIBGATE &&
            o.isWorking() &&
            o.level < portaLevel)
          return upgrade(base, o);
      // the ring of cells touching the heart walled off, a ribwall at a time
      if (walls)
        {
          for (x in heart.x - 1...heart.x + 3)
            for (y in heart.y - 1...heart.y + 3)
              if (ring(heart, x, y) == 1 &&
                  buildable(base, RIBWALL, x, y))
                return (afford(RIBWALL) ? {
                  organ: RIBWALL,
                  custos: null,
                  x: x,
                  y: y,
                  dir: 0,
                  tend: -1,
                } : null);
        }
      if (!CUSTODES)
        return null;
      // (no room for it: no custodes, on to the rest)
      if (!base.hasWorkingOrgan(CAULDRON))
        {
          var c = ringSpot(base, CAULDRON, RING_MIN);
          if (c != null)
            return (afford(CAULDRON) ? c : null);
        }
      if (base.custodes.length < base.custosCap() &&
          base.resources.canAfford(CultBaseConst.custosCost))
        {
          var b = custosSpot(base, turrets);
          if (b != null)
            {
              b.custos = (base.custodes.length % 2 == 0 ? 'firmus' : 'mordax');
              return b;
            }
        }
      // the Caldarium raised to the bot's target level, ahead of the turrets, from what the stockpile
      // holds above a heart's mending
      var reserve = new cult.base.CultBaseResources(10, 8, 8);
      for (o in base.organs)
        {
          if (o.type != CAULDRON ||
              o.level >= caldariumLevel ||
              !o.isWorking() ||
              base.validateUpgrade(o) != '')
            continue;
          var cost = o.upgradeCost();
          if (base.resources.canAfford(new cult.base.CultBaseResources(cost.flesh + reserve.flesh, cost.blood + reserve.blood, cost.bone + reserve.bone)))
            return {
              organ: CAULDRON,
              custos: null,
              x: o.x,
              y: o.y,
              dir: 0,
              tend: 0,
            };
        }
      // the heart's third level, saved up for
      if (heart.level < HEART_LEVEL)
        return upgrade(base, heart);
      // the turrets hit harder, from what the stockpile holds above a heart's mending
      for (t in turrets)
        {
          var cost = t.upgradeCost();
          if (t.level < 3 &&
              t.isWorking() &&
              base.validateUpgrade(t) == '' &&
              base.resources.canAfford(new cult.base.CultBaseResources(cost.flesh + reserve.flesh, cost.blood + reserve.blood, cost.bone + reserve.bone)))
            return {
              organ: SPINE_TURRET,
              custos: null,
              x: t.x,
              y: t.y,
              dir: 0,
              tend: 0,
            };
        }
      // the Porta bites and the Tardans clings harder
      for (o in base.organs)
        if (o.type == RIBGATE ||
            o.type == BLOOD_TRAP)
          {
            var b = upgrade(base, o);
            if (b != null)
              return b;
          }
      return null;
    }

// the organ's next level as a Forma tend, when the stockpile pays it above a heart's mending; else null
  function upgrade(base: cult.base.CultBase, o: cult.base.CultBaseOrgan): _Build
    {
      var cost = o.upgradeCost();
      if (!o.isWorking() ||
          base.validateUpgrade(o) != '' ||
          badBuild.exists('tend/' + o.id + '/' + o.health + '/' + o.level) ||
          !base.resources.canAfford(new cult.base.CultBaseResources(cost.flesh + 10, cost.blood + 8, cost.bone + 8)))
        return null;
      return {
        organ: o.type,
        custos: null,
        x: o.x,
        y: o.y,
        dir: 0,
        tend: 0,
      };
    }

// can a build be tried on the tile: the base's own check, the player's cell, a tile not given up on, and a habitat
// that stays whole (an organ that cuts the room in two, or the exit off, is the player's own wall; cut skips that
// for a Tardans, walked over, and the passage Porta's ribwall, opened again by the gate grown over it)
  function buildable(base: cult.base.CultBase, type: _CultBaseOrganType, x: Int, y: Int, ?cut = false): Bool
    {
      var pa = game.playerArea;
      return base.canUseCursorTile(x, y) &&
        !badBuild.exists(type + '/' + x + '/' + y) &&
        (x != pa.x ||
         y != pa.y) &&
        (type == null ?
          base.validateCustos(x, y) == '' :
          base.validateBuild(type, x, y) == '') &&
        (cut ||
         keepsOpen(type, x, y));
    }

// true when the floor reached from the exit loses nothing but the footprint of a build laid on it
  function keepsOpen(type: _CultBaseOrganType, x: Int, y: Int): Bool
    {
      var w = (type == null ? 1 : CultBaseConst.info(type).w);
      var h = (type == null ? 1 : CultBaseConst.info(type).h);
      var before = reach(0, 0, 0, 0);
      var after = reach(x, y, w, h);
      var covered = 0;
      for (cx in x...x + w)
        for (cy in y...y + h)
          if (before.exists(cx * 1000 + cy))
            covered++;
      return Lambda.count(after) == Lambda.count(before) - covered;
    }

// the floor cells reached on foot from beside the habitat's exit, a rectangle of them laid with an organ
  function reach(x: Int, y: Int, w: Int, h: Int): Map<Int, Bool>
    {
      var a = game.area;
      var open = function(cx: Int, cy: Int) return (a.isWalkable(cx, cy) &&
        !(cx >= x && cx < x + w && cy >= y && cy < y + h));
      var exit = bot.nearestObject('habitat_exit');
      var seen = new Map<Int, Bool>();
      var queue = [];
      for (dx in -1...2)
        for (dy in -1...2)
          if (open(exit.x + dx, exit.y + dy))
            {
              seen[(exit.x + dx) * 1000 + exit.y + dy] = true;
              queue.push({ x: exit.x + dx, y: exit.y + dy });
            }
      while (queue.length > 0)
        {
          var c = queue.pop();
          for (dx in -1...2)
            for (dy in -1...2)
              {
                var nx = c.x + dx;
                var ny = c.y + dy;
                // no squeezing between two diagonal corners
                if ((dx == 0 &&
                     dy == 0) ||
                    (dx != 0 &&
                     dy != 0 &&
                     (!open(c.x + dx, c.y) ||
                      !open(c.x, c.y + dy))) ||
                    !open(nx, ny) ||
                    seen.exists(nx * 1000 + ny))
                  continue;
                seen[nx * 1000 + ny] = true;
                queue.push({ x: nx, y: ny });
              }
        }
      return seen;
    }

// how far a tile is from the heart's footprint, in rings (1 is the cells touching it)
  function ring(heart: cult.base.CultBaseOrgan, x: Int, y: Int): Int
    {
      return Std.int(Math.max(Math.max(heart.x - x, x - (heart.x + 1)), Math.max(heart.y - y, y - (heart.y + 1))));
    }

// where the next turret goes: the tile and facing whose line covers the most of the attackers' way in (the
// tiles on a shortest walk from the exit they arrive by to the heart) that no turret covers yet, never on
// that way itself so the way stays as it is
  function turretSpot(base: cult.base.CultBase, turrets: Array<cult.base.CultBaseOrgan>): _Build
    {
      var heart = base.getHeart();
      var way = attackWay(heart);
      // the way's tiles already in a turret's line count for less
      var covered = new Map<Int, Bool>();
      for (t in turrets)
        for (k in lineOf(t.x, t.y, t.direction))
          covered[k] = true;
      var best: _Build = null;
      var bestScore = 0;
      for (x in heart.x - RING_FAR...heart.x + 2 + RING_FAR)
        for (y in heart.y - RING_FAR...heart.y + 2 + RING_FAR)
          {
            // the free ring beside the heart stays free: its repairs and the way round it
            var r = ring(heart, x, y);
            if (r < RING_MIN ||
                r > RING_FAR ||
                way.exists(x * 1000 + y) ||
                !buildable(base, SPINE_TURRET, x, y))
              continue;
            for (dir in 0...4)
              {
                var score = -r;
                for (k in lineOf(x, y, dir))
                  if (way.exists(k))
                    score += (covered.exists(k) ? 3 : 10);
                if (score > bestScore)
                  {
                    bestScore = score;
                    best = {
                      organ: SPINE_TURRET,
                      custos: null,
                      x: x,
                      y: y,
                      dir: dir,
                      tend: -1,
                    };
                  }
              }
          }
      return best;
    }

// the tiles a turret at x, y facing dir shoots down, up to what blocks its sight (keys x * 1000 + y)
  function lineOf(x: Int, y: Int, dir: Int): Array<Int>
    {
      var dx = [ 0, 1, 0, -1 ][dir];
      var dy = [ -1, 0, 1, 0 ][dir];
      var keys = [];
      var tx = x + dx;
      var ty = y + dy;
      while (game.area.canSeeThrough(tx, ty))
        {
          keys.push(tx * 1000 + ty);
          tx += dx;
          ty += dy;
        }
      return keys;
    }

// the floor tiles on any shortest walk from the habitat exit nearest the heart (where a base defense
// spawns its attackers) to a tile touching the heart (keys x * 1000 + y)
  function attackWay(heart: cult.base.CultBaseOrgan): Map<Int, Bool>
    {
      var exit = arrivalExit(heart);
      var goals = [ for (x in heart.x - 1...heart.x + 3) for (y in heart.y - 1...heart.y + 3) if (ring(heart, x, y) == 1) { x: x, y: y } ];
      var fromExit = walkDist([ exit ]);
      var toHeart = walkDist(goals);
      var best = 999999;
      for (g in goals)
        if (fromExit.exists(g.x * 1000 + g.y) &&
            fromExit[g.x * 1000 + g.y] < best)
          best = fromExit[g.x * 1000 + g.y];
      var way = new Map<Int, Bool>();
      for (k in fromExit.keys())
        if (toHeart.exists(k) &&
            fromExit[k] + toHeart[k] == best)
          way[k] = true;
      return way;
    }

// the habitat exit nearest the heart, where a base defense spawns its attackers
  function arrivalExit(heart: cult.base.CultBaseOrgan): _Point
    {
      var exit: objects.AreaObject = null;
      for (o in game.area.getObjects())
        if (o.type == 'habitat_exit' &&
            (exit == null ||
             Const.distanceSquared(o.x, o.y, heart.x, heart.y) <
             Const.distanceSquared(exit.x, exit.y, heart.x, heart.y)))
          exit = o;
      return {
        x: exit.x,
        y: exit.y,
      };
    }

// where the passage Porta goes: the way tile that the fewest way tiles share its step from the exit with (at best
// one every shortest walk passes), whose front tile a turret line covers and whose ribwall cuts no turret's line
// (a working gate blocks sight), two rings out at least; null when no way tile is buildable
  function gateSpot(base: cult.base.CultBase, turrets: Array<cult.base.CultBaseOrgan>): _Build
    {
      var heart = base.getHeart();
      var way = attackWay(heart);
      var fromExit = walkDist([ arrivalExit(heart) ]);
      var width = new Map<Int, Int>();
      for (k in way.keys())
        width[fromExit[k]] = (width.exists(fromExit[k]) ? width[fromExit[k]] : 0) + 1;
      var lines = [ for (t in turrets) lineOf(t.x, t.y, t.direction) ];
      var best: _Build = null;
      var bestScore = -999999;
      for (k in way.keys())
        {
          var x = Std.int(k / 1000);
          var y = k % 1000;
          if (ring(heart, x, y) < RING_MIN ||
              !buildable(base, RIBWALL, x, y, true))
            continue;
          var d = fromExit[k];
          var score = -20 * width[d];
          for (line in lines)
            {
              if (line.indexOf(k) >= 0)
                score -= 10;
              for (f in line)
                if (way.exists(f) &&
                    fromExit[f] == d - 1 &&
                    Math.abs(Std.int(f / 1000) - x) <= 1 &&
                    Math.abs(f % 1000 - y) <= 1)
                  {
                    score += 10;
                    break;
                  }
            }
          if (score > bestScore)
            {
              bestScore = score;
              best = {
                organ: RIBWALL,
                custos: null,
                x: x,
                y: y,
                dir: 0,
                tend: -1,
              };
            }
        }
      return best;
    }

// the steps from the exit to the working Porta, -1 when there is none
  function gateStep(base: cult.base.CultBase, fromExit: Map<Int, Int>): Int
    {
      for (o in base.organs)
        if (o.type == RIBGATE &&
            o.isWorking() &&
            fromExit.exists(o.x * 1000 + o.y))
          return fromExit[o.x * 1000 + o.y];
      return -1;
    }

// where the next Tardans goes: the way tile in the most turret lines, never the Porta's step nor the one before it
// (a foe biting at the gate stands still anyway, and slime there only saves it bites), two rings out; null when no
// way tile is in a line
  function trapSpot(base: cult.base.CultBase, turrets: Array<cult.base.CultBaseOrgan>): _Build
    {
      var heart = base.getHeart();
      var way = attackWay(heart);
      var fromExit = walkDist([ arrivalExit(heart) ]);
      var gateD = gateStep(base, fromExit);
      var lines = [ for (t in turrets) lineOf(t.x, t.y, t.direction) ];
      var best: _Build = null;
      var bestScore = 0;
      for (k in way.keys())
        {
          var x = Std.int(k / 1000);
          var y = k % 1000;
          if (ring(heart, x, y) < RING_MIN ||
              (gateD >= 0 &&
               (fromExit[k] == gateD ||
                fromExit[k] == gateD - 1)) ||
              !buildable(base, BLOOD_TRAP, x, y, true))
            continue;
          var score = 0;
          for (line in lines)
            if (line.indexOf(k) >= 0)
              score += 10;
          if (score > bestScore)
            {
              bestScore = score;
              best = {
                organ: BLOOD_TRAP,
                custos: null,
                x: x,
                y: y,
                dir: 0,
                tend: -1,
              };
            }
        }
      return best;
    }

// where the next custos stands guard: beside the attackers' way, never on it (a custos in a corridor blocks the
// cult's own walk), in the most turret lines, two rings out, past the Porta on the heart's side when one stands;
// the old post beside the heart when no tile fits
  function custosSpot(base: cult.base.CultBase, turrets: Array<cult.base.CultBaseOrgan>): _Build
    {
      var heart = base.getHeart();
      var way = attackWay(heart);
      var fromExit = walkDist([ arrivalExit(heart) ]);
      var gateD = gateStep(base, fromExit);
      var lines = [ for (t in turrets) lineOf(t.x, t.y, t.direction) ];
      var best: _Build = null;
      var bestScore = -999999;
      for (x in heart.x - RING_FAR...heart.x + 2 + RING_FAR)
        for (y in heart.y - RING_FAR...heart.y + 2 + RING_FAR)
          {
            var k = x * 1000 + y;
            var r = ring(heart, x, y);
            if (r < RING_MIN ||
                r > RING_FAR ||
                way.exists(k) ||
                !fromExit.exists(k) ||
                fromExit[k] <= gateD ||
                !besideWay(way, x, y) ||
                !buildable(base, null, x, y))
              continue;
            var score = -r;
            for (line in lines)
              if (line.indexOf(k) >= 0)
                score += 10;
            if (score > bestScore)
              {
                bestScore = score;
                best = {
                  organ: null,
                  custos: null,
                  x: x,
                  y: y,
                  dir: 0,
                  tend: -1,
                };
              }
          }
      return (best != null ? best : ringSpot(base, null, 1));
    }

// does the tile touch a tile of the way
  function besideWay(way: Map<Int, Bool>, x: Int, y: Int): Bool
    {
      for (dx in -1...2)
        for (dy in -1...2)
          if (way.exists((x + dx) * 1000 + y + dy))
            return true;
      return false;
    }

// the steps from the nearest of the start tiles to every floor tile reached on foot (keys x * 1000 + y)
  function walkDist(starts: Array<_Point>): Map<Int, Int>
    {
      var a = game.area;
      var dist = new Map<Int, Int>();
      var queue = [];
      for (p in starts)
        if (a.isWalkable(p.x, p.y))
          {
            dist[p.x * 1000 + p.y] = 0;
            queue.push(p);
          }
      var i = 0;
      while (i < queue.length)
        {
          var c = queue[i++];
          var d = dist[c.x * 1000 + c.y] + 1;
          for (dx in -1...2)
            for (dy in -1...2)
              {
                var nx = c.x + dx;
                var ny = c.y + dy;
                if (!a.isWalkable(nx, ny) ||
                    dist.exists(nx * 1000 + ny))
                  continue;
                dist[nx * 1000 + ny] = d;
                queue.push({ x: nx, y: ny });
              }
        }
      return dist;
    }

// the free tile nearest the heart (out to RING_FAR), its whole footprint at least this many rings out, for a 2x2
// organ (kept off the attackers' way) or a custos (null type)
  function ringSpot(base: cult.base.CultBase, type: _CultBaseOrganType, min: Int): _Build
    {
      var heart = base.getHeart();
      var w = (type == null ? 1 : CultBaseConst.info(type).w);
      var h = (type == null ? 1 : CultBaseConst.info(type).h);
      var way = (type == null ? new Map<Int, Bool>() : attackWay(heart));
      var fits = function(x: Int, y: Int)
        {
          for (cx in x...x + w)
            for (cy in y...y + h)
              if (ring(heart, cx, cy) < min ||
                  way.exists(cx * 1000 + cy))
                return false;
          return true;
        };
      // the fitting tiles nearest first, and the first buildable of them (buildable walks the habitat: the costly test)
      var spots = [ for (x in heart.x - RING_FAR...heart.x + 2 + RING_FAR) for (y in heart.y - RING_FAR...heart.y + 2 + RING_FAR) if (fits(x, y)) { x: x, y: y } ];
      spots.sort(function(a, b) return Const.distanceSquared(a.x, a.y, heart.x, heart.y) - Const.distanceSquared(b.x, b.y, heart.x, heart.y));
      for (p in spots)
        if (buildable(base, type, p.x, p.y))
          return {
            organ: type,
            custos: null,
            x: p.x,
            y: p.y,
            dir: 0,
            tend: -1,
          };
      return null;
    }

// Forma, open: the next build is placed through the tray and a click on the tile, as the player does it;
// out again when nothing more is to grow
  function forma(list: Array<_BotOption>): _BotOption
    {
      var b = buildPlan();
      if (b == null)
        return bot.first(list, [ 'baseExit', 'escape' ]);
      if (b.tend >= 0)
        return {
          kind: 'act',
          label: 'forma tend ' + b.organ + ' ' + b.x + ',' + b.y + ' row ' + b.tend,
          id: 'forma.tend',
          f: function()
            {
              var base = game.cults[0].base;
              var organ = base.getOrganAt(b.x, b.y);
              var hp = organ.health;
              var was = organ.broken;
              var level = organ.level;
              var forma = game.ui.hud.forma;
              forma.onMapClick(b.x, b.y);
              @:privateAccess forma.runRow(b.tend);
              forma.closeTend();
              if (organ.health == hp &&
                  organ.level == level &&
                  organ.broken == was)
                badBuild['tend/' + organ.id + '/' + hp + '/' + level] = true;
              else
                mended++;
            },
        };
      return {
        kind: 'act',
        label: 'forma ' + (b.custos != null ? b.custos : Std.string(b.organ)) + ' ' + b.x + ',' + b.y,
        id: 'forma.build',
        f: function() {
          var base = game.cults[0].base;
          var n = base.organs.length + base.custodes.length;
          if (b.custos != null)
            game.ui.hud.forma.pick(b.custos, false);
          else
            {
              game.ui.hud.forma.pick(b.organ, false);
              base.selectedDirection = b.dir;
            }
          game.ui.hud.forma.onMapClick(b.x, b.y);
          if (base.organs.length + base.custodes.length == n)
            badBuild[b.organ + '/' + b.x + '/' + b.y] = true;
          else
            {
              built++;
              if (b.organ == RAT_NEST)
                refocus();
            }
        },
      };
    }

// the Nidus rats turned to the scarcest stocks, one resource each, the scarcest to the first: flesh is the one the
// base runs out of (repairs, custodes), and the cap is 100 so a full stock is not worth a rat
  function refocus()
    {
      var base = game.cults[0].base;
      var r = base.resources;
      var stock = [ FLESH => r.flesh, BLOOD => r.blood, BONE => r.bone ];
      var order = [ FLESH, BLOOD, BONE ];
      order.sort(function(a, b) return stock[a] - stock[b]);
      var i = 0;
      for (o in base.organs)
        if (o.type == RAT_NEST)
          {
            var focus = order[i++ % 3];
            if (base.validateFocus(o, focus) == '')
              base.setFocus(o, focus);
          }
    }

// the numbers of the preparation, printed when each base defense begins (kind prep1, prep2, ...)
  function prepStat()
    {
      var c = game.cults[0];
      var base = c.base;
      var armed = 0;
      var armored = 0;
      for (m in c.members)
        {
          if (m == c.members[0])
            continue;
          if (m.inventory.getCurrentRangedWeapon() != null)
            armed++;
          if (m.inventory.clothing != null &&
              m.inventory.clothing.id == 'kevlarArmor')
            armored++;
        }
      var n = [
        'turrets' => [ for (o in base.organs) if (o.type == SPINE_TURRET) o ].length,
        'caldarium' => (base.hasWorkingOrgan(CAULDRON) ? 1 : 0),
        'custodes' => base.custodes.length,
        'organs' => base.organs.length,
        'members' => c.members.length,
        'free' => c.getFreeMembers(1).length,
        'armed' => armed,
        'armored' => armored,
        'bought' => bought,
        'recruited' => recruited,
        'built' => built,
        'mended' => mended,
        'money' => c.resources.money,
        'combat' => c.resources.combat,
        'flesh' => base.resources.flesh,
        'blood' => base.resources.blood,
        'bone' => base.resources.bone,
        'turn' => game.turns,
        'heart_hp' => base.getHeart().health,
        'heart_level' => base.getHeart().level,
        'ribwalls_working' => [ for (o in base.organs) if (o.type == RIBWALL && o.isWorking()) o ].length,
        'gate' => [ for (o in base.organs) if (o.type == RIBGATE && o.isWorking()) o ].length,
        'traps' => [ for (o in base.organs) if (o.type == BLOOD_TRAP && o.isWorking()) o ].length,
        'gate_level' => Lambda.fold(base.organs, function(o, sum) return sum + (o.type == RIBGATE ? o.level : 0), 0),
        'ring1_free' => [ for (x in base.getHeart().x - 1...base.getHeart().x + 3) for (y in base.getHeart().y - 1...base.getHeart().y + 3) if (ring(base.getHeart(), x, y) == 1 && base.getOrganAt(x, y) == null) x ].length,
        'custos_out' => [ for (ai in game.area.getAllAI()) if (ai.isCustos && ai.state != AI_STATE_DEAD && ai.guardTargetX >= 0 && ring(base.getHeart(), ai.guardTargetX, ai.guardTargetY) >= RING_MIN) ai ].length,
        'way_tiles' => Lambda.count(attackWay(base.getHeart())),
        'way_inline' => [ for (k in attackWay(base.getHeart()).keys()) if (inTurretLine(Std.int(k / 1000), k % 1000)) k ].length,
        'turrets_working' => [ for (o in base.organs) if (o.type == SPINE_TURRET && o.isWorking()) o ].length,
        'turret_levels' => Lambda.fold(base.organs, function(o, sum) return sum + (o.type == SPINE_TURRET ? o.level : 0), 0),
        'broken' => [ for (o in base.organs) if (o.broken) o ].length,
        'pressure' => base.attackPressure,
      ];
      var kind = 'prep' + defenses;
      for (key in n.keys())
        Headless.stat(kind, key, n[key]);
      // the ordeals running, which hold the free members
      for (o in c.ordeals.list)
        Headless.stat(kind, 'ordeal_' + Type.getClassName(Type.getClass(o)).split('.').pop(), o.getLockedCultists().length);
    }

// the base habitat between fights: the Cult window's business done, out for a mission elsewhere, the armed
// members called up (the attackers kill the heart in a few turns), a turn of rest
  function restInBase(list: Array<_BotOption>): _BotOption
    {
      if (initiateWant() != null ||
          payable() != null ||
          annulTarget() != null ||
          prepWants())
        {
          var o = bot.openOnce(list, UISTATE_CULT);
          if (o != null)
            return o;
        }
      refocus();
      // the base grows what it can pay for
      if (buildPlan() != null)
        {
          var o = bot.find(list, 'forma');
          if (o != null)
            return o;
        }
      var m = nextMission();
      if (m != null &&
          !isDefense(m))
        return leaveArea(list);
      var mu = muster(list);
      if (mu != null)
        return mu;
      rested++;
      return wait(list, 'resting in the base');
    }

// ============================================================================================
// the numbers of each fight

// one step's watch on the mission area the player is in: a new fight when it is a new area, its counters
// moved on, the fight closed when the player is gone
  function track()
    {
      if (game.area != null &&
          game.area.id != areaID)
        {
          areaID = game.area.id;
          callIDs = null;
          called = 0;
          waited = 0;
          leaveWait = 0;
          want = null;
          spot = null;
        }
      var m = (game.location == LOCATION_AREA && game.area != null && game.player.inMissionArea() ?
        game.cults[0].ordeals.getAreaMission(game.area) : null);
      // out of the area (or its mission won and the player on the way out): the fight is over
      if (fight != null &&
          (game.location != LOCATION_AREA ||
           game.area == null ||
           game.area.id != fight.areaID))
        endFight(fight.mission.isCompleted ? 'won' : 'fled');
      if (fight == null &&
          m != null)
        beginFight(m);
      if (fight == null)
        return;
      var f = fight;
      var p = game.player;
      // the hosts' health lost, and the hosts that died
      if (f.host != null &&
          f.host.state == AI_STATE_DEAD)
        {
          f.hostsLost++;
          f.host = null;
        }
      if (p.state == PLR_STATE_HOST)
        {
          if (p.host == f.host)
            f.hp += Std.int(Math.max(0, f.hostHP - p.host.health));
          f.host = p.host;
          f.hostHP = p.host.health;
        }
      if (game.state == GAMESTATE_REBIRTH &&
          !f.rebirthing)
        f.rebirths++;
      f.rebirthing = (game.state == GAMESTATE_REBIRTH);
      // the followers that fell, the enemies that fell, and the most followers at once
      f.membersIn = Std.int(Math.max(f.membersIn, followersHere()));
      for (ai in game.area.getAllAI())
        {
          if (ai.isPlayerCultist())
            {
              if (ai.state == AI_STATE_DEAD &&
                  !f.gone.exists(ai.id) &&
                  ai != p.host)
                {
                  f.gone[ai.id] = true;
                  f.membersLost++;
                }
            }
          else if (ai.state != AI_STATE_DEAD &&
              ai != p.host &&
              !ai.isCustos &&
              (ai.isAggressive ||
               f.mission.isTarget(ai)))
            f.foes[ai.id] = ai;
        }
      for (id in f.foes.keys())
        if (f.foes[id].state == AI_STATE_DEAD &&
            !f.gone.exists(id))
          {
            f.gone[id] = true;
            f.killsOurs++;
          }
      // a defense: each step the attackers stand, and those of them inside a working turret's line
      if (f.kind == 'defense')
        for (ai in f.foes)
          if (ai.state != AI_STATE_DEAD)
            {
              count('foe_steps');
              if (inTurretLine(ai.x, ai.y))
                count('foe_steps_inline');
            }
      // the altar: the turn it was first hit, the turns to its fall
      if (Std.isOfType(f.mission, cult.missions.RivalBase))
        for (organ in cast(f.mission, cult.missions.RivalBase).organs)
          if (organ.type == RIVAL_SANCTUM)
            {
              if (organ.health < organ.maxHealth &&
                  f.altarFrom < 0)
                f.altarFrom = game.turns;
              if (organ.destroyed &&
                  f.altarTurns < 0)
                f.altarTurns = game.turns - f.altarFrom;
            }
    }

// a fight begins: the kind and the rival from the ordeal the mission belongs to
  function beginFight(m: cult.Mission)
    {
      var kind = 'raid';
      var rival = '';
      for (o in game.cults[0].ordeals.list)
        if (o.missions.indexOf(m) >= 0)
          {
            kind = (Std.isOfType(o, cult.ordeals.RivalAttack) ? 'raid' :
              Std.isOfType(o, cult.ordeals.RivalStrike) ? 'strike' :
              Std.isOfType(o, cult.ordeals.HereticalOrdeal) ? 'heresy' :
              Std.isOfType(o, cult.ordeals.BaseDefense) ||
              Std.isOfType(o, cult.ordeals.TeamBaseDefense) ? 'defense' : 'library');
            var r = game.getRivalCultByID(rivalIDOf(o));
            if (r != null)
              rival = r.rivalInfoID;
            // the Group's team is no rival cult
            if (Std.isOfType(o, cult.ordeals.TeamBaseDefense))
              rival = 'group';
          }
      if (kind == 'defense')
        {
          defenses++;
          prepStat();
          // the Group's team that hits the base: its level and size
          if (rival == 'group' &&
              game.group.team != null)
            {
              Headless.stat('group', 'defense_team_level', game.group.team.level);
              Headless.stat('group', 'defense_team_size', game.group.team.size);
            }
        }
      wrapDamage();
      dealt = new Map();
      fight = {
        mission: m,
        areaID: game.area.id,
        kind: kind,
        rival: rival,
        turn0: game.turns,
        hp: 0,
        hostsLost: 0,
        rebirths: 0,
        membersIn: 0,
        membersLost: 0,
        killsOurs: 0,
        altarFrom: -1,
        altarTurns: -1,
        host: null,
        hostHP: 0,
        rebirthing: false,
        foes: new Map<Int, ai.AI>(),
        gone: new Map<Int, Bool>(),
        heartFrom: (game.cults[0].base != null ? game.cults[0].base.getHeart().health : 0),
        custodesFrom: (game.cults[0].base != null ? game.cults[0].base.custodes.length : 0),
      };
    }

// wraps AI.onDamage on the prototype once (the harness's own, no game code): during a fight, the damage
// dealt to the enemy and the kills by who dealt them (dmg_/kill_ player, member, custos, turret), and
// the damage the enemy dealt to custodes (soaked_custos)
  static function wrapDamage()
    {
      if (wrapped)
        return;
      wrapped = true;
      var proto = Reflect.field(ai.AI, 'prototype');
      var orig = Reflect.field(proto, 'onDamage');
      Reflect.setField(proto, 'onDamage', function(damage: Int, attacker: Attacker, skip: Bool)
        {
          var self: ai.AI = js.Lib.nativeThis;
          var wasDead = (self.state == AI_STATE_DEAD);
          var ret = Reflect.callMethod(self, orig, [ damage, attacker, skip ]);
          if (dealt == null ||
              attacker == null ||
              damage <= 0)
            return ret;
          var g = self.game;
          var by = (attacker.isPlayer ? 'player' :
            attacker.ai != null && attacker.ai.isCustos ? 'custos' :
            attacker.ai != null && attacker.ai.isPlayerCultist() ? 'member' :
            Std.isOfType(attacker.obj, objects.base.SpineTurret) ? 'turret' : 'foe');
          var ours = (self.isCustos ||
            self.isPlayerCultist() ||
            g.player.host == self);
          var key = (!ours && by != 'foe' ? 'dmg_' + by :
            ours && self.isCustos && by == 'foe' ? 'soaked_custos' : null);
          if (key == null)
            return ret;
          dealt[key] = (dealt.exists(key) ? dealt[key] : 0) + damage;
          if (!ours &&
              !wasDead &&
              self.state == AI_STATE_DEAD)
            dealt['kill_' + by] = (dealt.exists('kill_' + by) ? dealt['kill_' + by] : 0) + 1;
          return ret;
        });
      // the Porta's bites (a foe held at the gate) and the Tardans' clings (gate_bites, trap_slimes)
      var kinds: Array<{ cls: Class<objects.base.BaseOrganObject>, key: String }> = [
        {
          cls: cast objects.base.Ribgate,
          key: 'gate_bites',
        },
        {
          cls: cast objects.base.BloodTrap,
          key: 'trap_slimes',
        },
      ];
      for (pair in kinds)
        {
          var gp = Reflect.field(pair.cls, 'prototype');
          var frob = Reflect.field(gp, 'frob');
          Reflect.setField(gp, 'frob', function(isPlayer: Bool, who: ai.AI)
            {
              var self: objects.base.BaseOrganObject = js.Lib.nativeThis;
              var hp = (self.getOrgan() == null ? 0 : self.getOrgan().health);
              var ret = Reflect.callMethod(self, frob, [ isPlayer, who ]);
              if (dealt != null &&
                  self.getOrgan() != null &&
                  self.getOrgan().health < hp)
                count(pair.key);
              return ret;
            });
        }
    }

// adds one to a counter of the fight in hand
  static function count(key: String)
    {
      dealt[key] = (dealt.exists(key) ? dealt[key] : 0) + 1;
    }

// true when the tile lies on the line a working base turret shoots down, up to what blocks its sight
  function inTurretLine(x: Int, y: Int): Bool
    {
      for (o in game.cults[0].base.organs)
        {
          if (o.type != SPINE_TURRET ||
              !o.isWorking())
            continue;
          if (lineOf(o.x, o.y, o.direction).indexOf(x * 1000 + y) >= 0)
            return true;
        }
      return false;
    }

// the fight is over: its @stat lines, the rival's info id in each key
  function endFight(outcome: String)
    {
      var f = fight;
      fight = null;
      var k = f.kind;
      var pre = (f.rival == '' ? '' : f.rival + '_');
      var n = [
        'turns' => game.turns - f.turn0,
        'host_hp_lost' => f.hp,
        'hosts_lost' => f.hostsLost,
        'rebirths' => f.rebirths,
        'members_in' => f.membersIn,
        'members_lost' => f.membersLost,
        'kills_ours' => f.killsOurs,
        'kills_theirs' => f.membersLost + f.hostsLost,
        'won' => (outcome == 'won' ? 1 : 0),
      ];
      if (Std.isOfType(f.mission, cult.missions.RivalBase))
        {
          n['altar_turns'] = f.altarTurns;
          n['waves'] = cast(f.mission, cult.missions.RivalBase).wavesSent;
        }
      for (key in dealt.keys())
        n[key] = dealt[key];
      dealt = null;
      for (key in n.keys())
        Headless.stat(k, pre + key, n[key]);
      // a defense's losses at the base, before the outcome line that closes the fight
      if (k == 'defense')
        {
          var base = game.cults[0].base;
          Headless.stat(k, pre + 'heart_hp_lost', Std.int(Math.max(0, f.heartFrom - base.getHeart().health)));
          Headless.stat(k, pre + 'custodes_lost', Std.int(Math.max(0, f.custodesFrom - base.custodes.length)));
        }
      Headless.stat(k, pre + 'outcome', outcome);
      if (k == 'defense')
        Headless.stat('prep' + defenses, 'won', n['won']);
    }

// the run is over (the game lost, or the step cap): the fight in hand is closed as lost or left open
  public static function flush(lost: Bool)
    {
      if (current == null)
        return;
      if (current.fight != null)
        current.endFight(lost ? 'lost' : 'open');
      for (key in current.spend.keys())
        Headless.stat('spend', key, current.spend[key]);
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
      var mu = muster(list);
      if (mu != null)
        return mu;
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
      // the pickup submenu only over the book: a pile of loot beside the lectern opened and aborted forever
      var o = bot.first(list, [ 'get', 'learnObject' ]);
      if (o == null &&
          bot.itemUnderfoot('necronomicon'))
        o = bot.find(list, 'pickupMenu');
      if (o != null &&
          Math.max(Math.abs(l.x - pa.x), Math.abs(l.y - pa.y)) <= 1)
        return o;
      var w = bot.walkNear(l.x, l.y);
      return (w != null ? w : bot.find(list, 'skipTurn'));
    }

// the armed members summoned first, and waited for: a careful player brings muscle to a fight; then the
// hardiest of them is ridden (the sign burns 2 a turn, a raid garrison shoots). null once it is done
  function summon(list: Array<_BotOption>): _BotOption
    {
      if (callIDs == null)
        {
          callIDs = muscle();
        }
      // one summon at a time: the next waits until the last member has arrived
      if (callIDs.length > 0)
        {
          var o = (game.cults[0].canCallHelp() ? bot.openOnce(list, UISTATE_CULT) : null);
          return (o != null ? o : wait(list, 'summons'));
        }
      if (called > 0 &&
          waited < 40 &&
          followersHere() < called)
        {
          waited++;
          return wait(list, 'followers arriving');
        }
      return null;
    }

// the muster, then the hardiest of the members ridden
  function muster(list: Array<_BotOption>): _BotOption
    {
      var p = game.player;
      var pa = game.playerArea;
      var s = summon(list);
      if (s != null)
        return s;
      // the hardiest summoned member as the host for the fight: the sign burns 2 a turn
      var best: ai.AI = null;
      for (ai in game.area.getAllAI())
        if (ai.isPlayerCultist() &&
            ai.state != AI_STATE_DEAD &&
            ai != p.host &&
            ai.command.type != CMD_LEAVE_AREA &&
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
      return null;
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
