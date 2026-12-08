// mission to destroy a simplified rival cult base
package cult.missions;

import ai.AI;
import ai.AIData;
import const.CultBaseConst;
import const.CultConst;
import cult.base.CultBaseResources;
import cult.base.OrganFxKind;
import cult.base.RivalBaseOrgan;
import cult.Mission;
import game.Game;
import objects.base.RivalBaseOrganObject;
import objects.mission.SewerExit;

class RivalBase extends Mission
{
  public static inline var SANCTUM_W = 2;
  public static inline var SANCTUM_H = 2;

  public var rivalCultID: Int;
  public var spawned: Bool;
  public var organs: Array<RivalBaseOrgan>;
  // roster member IDs held back for the reinforcement waves (combat rivals only)
  public var reserveIDs: Array<Int>;
  // reinforcement waves sent so far
  public var wavesSent: Int;

  public function new(g: Game, rivalCultID: Int, markerAreaID: Int)
    {
      super(g);
      init();
      initPost(false);
      this.rivalCultID = rivalCultID;
      setMarkerAreaID(markerAreaID);
      var missionArea = game.region.createArea(AREA_SEWERS);
      missionArea.parentID = markerAreaID;
      missionArea.width = 29;
      missionArea.height = 29;
      areaID = missionArea.id;
    }

// init mission fields
  public override function init()
    {
      super.init();
      type = MISSION_COMBAT;
      name = N('False Altar');
      note = N('Destroy the false altar and kill its defenders.');
      rivalCultID = -1;
      spawned = false;
      organs = [];
      reserveIDs = [];
      wavesSent = 0;
    }

// spawn sanctum and update defender hostility
  public override function turn()
    {
      if (game.location != LOCATION_AREA ||
          game.area == null ||
          game.area.id != areaID)
        return;

      if (!spawned)
        {
          setupSewerExits();
          var loc = findSanctumRoomLocation();
          if (loc == null)
            loc = findSanctumLocationNear(game.playerArea.x,
            game.playerArea.y, 6);
          if (loc == null)
            loc = findSanctumLocation();
          if (loc == null)
            return;
          spawned = true;
          spawnSanctumGroup(loc.x, loc.y);
          spawnDefenses(loc.x, loc.y);
          spawnGarrison(loc.x + 1, loc.y + 1);
        }

      updateDefenderEnemies();

      // the raid wins once the sanctum is down and every defender is dead
      if (!isCompleted &&
          spawned &&
          sanctumDown() &&
          rivalBaseDefenders().length == 0)
        success();
    }

// returns whether every sanctum organ is destroyed (wards and snares do not count)
  function sanctumDown(): Bool
    {
      for (organ in organs)
        if (organ.type == RIVAL_SANCTUM &&
            !organ.destroyed)
          return false;
      return true;
    }

// lays the lair's defenses: wards around the altar (one, plus one per four members, up to three) and
// snares on the way in from the raid's entry
  function spawnDefenses(altarX: Int, altarY: Int)
    {
      // snares along the path from the entry to the altar, at 40% and 70% of the way
      var near = game.area.findEmptyLocationNear(altarX - 1, altarY + 1, 2);
      var path = (near != null ?
        game.area.getPath(game.playerArea.x, game.playerArea.y, near.x, near.y) : null);
      if (path != null)
        for (i in 0...CultConst.RIVAL_TRAPS)
          {
            var node = path[Std.int(path.length * (0.4 + 0.3 * i))];
            if (canPlaceDefenseAt(node.x, node.y))
              spawnDefense(RIVAL_TRAP, node.x, node.y);
          }

      // wards 2-4 tiles off the altar's centre, never touching each other
      var size = game.getRivalCultByID(rivalCultID).members.length;
      var count = Std.int(Math.min(3, 1 + size / 4));
      var spots = [];
      for (dy in -4...6)
        for (dx in -4...6)
          {
            var x = altarX + dx;
            var y = altarY + dy;
            var d2 = (2 * dx - 1) * (2 * dx - 1) + (2 * dy - 1) * (2 * dy - 1);
            if (d2 >= 16 &&
                d2 <= 64 &&
                canPlaceDefenseAt(x, y))
              spots.push({
                x: x,
                y: y,
              });
          }
      spots.sort(function(a, b) return Std.random(3) - 1);
      var placed = [];
      for (spot in spots)
        {
          if (placed.length >= count)
            break;
          var touches = false;
          for (p in placed)
            if (Math.abs(p.x - spot.x) <= 1 &&
                Math.abs(p.y - spot.y) <= 1)
              touches = true;
          if (touches)
            continue;
          placed.push(spot);
          spawnDefense(RIVAL_WARD, spot.x, spot.y);
        }
    }

// checks whether a ward or snare can stand on a tile
  function canPlaceDefenseAt(x: Int, y: Int): Bool
    {
      return (
        game.area.isWalkable(x, y) &&
        !game.area.hasObjectAt(x, y) &&
        game.area.getAI(x, y) == null &&
        (game.playerArea.x != x ||
         game.playerArea.y != y)
      );
    }

// spawns one 1x1 ward or snare organ and its object
  function spawnDefense(type: _RivalBaseOrganType, x: Int, y: Int): RivalBaseOrgan
    {
      var ward = (type == RIVAL_WARD);
      var organ = new RivalBaseOrgan(type, (ward ? N('heretic ward') : N('heretic snare')),
        game.area.id, x, y, 1, 1,
        CultBaseConst.maxHealth((ward ? SPINE_TURRET : BLOOD_TRAP), CultConst.RIVAL_DEFENSE_LEVEL),
        CultBaseConst.icon(ward ? SPINE_TURRET : BLOOD_TRAP));
      organs.push(organ);
      new RivalBaseOrganObject(game, game.area.id, x, y, id, organ.id, 0);
      return organ;
    }

// spawns the leader at the altar and the garrison around it; a combat rival holds the rest of its
// roster back for the reinforcement waves
  function spawnGarrison(guardX: Int, guardY: Int)
    {
      var rival = game.getRivalCultByID(rivalCultID);
      var garrison = rival.members.slice(1);
      garrison.sort(function(a, b) return Std.random(3) - 1);
      var combat = (rival.rivalTactic == RIVAL_COMBAT);
      var size = (combat ? CultConst.RIVAL_GARRISON_COMBAT : CultConst.RIVAL_GARRISON);
      if (combat)
        for (data in garrison.slice(size, size + CultConst.RIVAL_RESERVE))
          reserveIDs.push(data.id);
      if (garrison.length > size)
        garrison.resize(size);

      // the leader stands by the altar with the best gear (a rival with its roster gone has none)
      var spot = game.area.findEmptyLocationNear(guardX, guardY, 2);
      if (spot != null &&
          rival.members.length > 0)
        spawnRivalDefender(rival.members[0], spot.x, spot.y, guardX, guardY, 3);
      for (data in garrison)
        {
          var spawn = game.area.findEmptyLocationNear(guardX, guardY, 5);
          if (spawn == null)
            continue;
          spawnRivalDefender(data, spawn.x, spawn.y, guardX, guardY,
            game.jobs.getJobInfo(data.job).level);
        }
    }

// sends the reinforcement waves the altar's damage has earned: one at 2/3 health, the other at 1/3,
// half the reserve each, in from the sewer exit farthest from the altar
  function sendWaves(organ: RivalBaseOrgan)
    {
      var rival = game.getRivalCultByID(rivalCultID);
      if (rival.state != CULT_STATE_ACTIVE)
        return;
      while (wavesSent < 2 &&
          organ.health * 3 <= organ.maxHealth * (2 - wavesSent))
        {
          wavesSent++;
          var count = (wavesSent == 1 ? Std.int((reserveIDs.length + 1) / 2) : reserveIDs.length);
          var ids = reserveIDs.splice(0, count);
          var exit = farthestExit(organ);
          var sent = 0;
          for (id in ids)
            {
              var data = rival.getMemberByID(id);
              if (data == null)
                continue;
              var spawn = game.area.findEmptyLocationNear(exit.x, exit.y, 4);
              if (spawn == null)
                continue;
              var ai = spawnRivalDefender(data, spawn.x, spawn.y, organ.x + 1, organ.y + 1,
                game.jobs.getJobInfo(data.job).level);
              ai.setState(AI_STATE_ALERT);
              sent++;
            }
          if (sent > 0)
            game.log(T('{cult} reinforcements pour into the lair.', { cult: rival.customName() }));
        }
    }

// returns the sewer exit farthest from the organ (the organ itself when the lair has none)
  function farthestExit(organ: RivalBaseOrgan): { x: Int, y: Int }
    {
      var ret = {
        x: organ.x,
        y: organ.y,
      };
      var best = -1;
      for (o in game.area.getObjects())
        {
          if (o.type != 'sewer_exit')
            continue;
          var d2 = (o.x - organ.x) * (o.x - organ.x) + (o.y - organ.y) * (o.y - organ.y);
          if (d2 <= best)
            continue;
          best = d2;
          ret.x = o.x;
          ret.y = o.y;
        }
      return ret;
    }

// spawns one cultist defender guarding the sanctum, armed by its level
  function spawnRivalDefender(data: AIData, x: Int, y: Int,
      guardX: Int, guardY: Int, level: Int): AI
    {
      var rival = game.getCultByID(rivalCultID);
      var ai = game.area.spawnAI(data.type, x, y, false);
      ai.updateData(data, 'on rival base spawn');
      ai.setCult(rival);
      BaseDefense.equipByLevel(ai, level);
      // no radios: a defender left cultless by the altar's fall would call for backup
      while (ai.inventory.has('radio'))
        ai.inventory.remove('radio');
      ai.isAggressive = true;
      ai.isRelentless = true;
      ai.isGuard = true;
      ai.guardTargetX = guardX;
      ai.guardTargetY = guardY;
      game.area.addAI(ai);
      return ai;
    }

// updates rival defenders with all attackers in the mission area
  function updateDefenderEnemies()
    {
      var attackers = rivalBaseAttackers();
      if (attackers.length == 0)
        return;

      for (defender in rivalBaseDefenders())
        {
          for (attacker in attackers)
            defender.addEnemy(attacker);
        }
    }

// alerts rival defenders when the sanctum takes combat damage
  public function onSanctumAttacked(attacker: AI)
    {
      if (game.area == null ||
          game.area.id != areaID)
        return;
      for (defender in rivalBaseDefenders())
        {
          if (isDefenderInFight(defender))
            continue;
          if (attacker != null &&
              attacker.state != AI_STATE_DEAD)
            defender.addEnemy(attacker);
          if (defender.state != AI_STATE_ALERT)
            defender.setState(AI_STATE_ALERT);
        }
    }

// returns whether defender already sees a target it should fight
  function isDefenderInFight(defender: AI): Bool
    {
      for (enemyID in defender.enemies)
        {
          var enemy = game.area.getAIByID(enemyID);
          if (enemy == null ||
              enemy.state == AI_STATE_DEAD ||
              defender.isSameCult(enemy) ||
              !defender.seesPosition(enemy.x, enemy.y))
            continue;
          return true;
        }
      return false;
    }

// returns live rival cultists defending this base
  public function rivalBaseDefenders(): Array<AI>
    {
      var defenders = [];
      for (ai in game.area.getAllAI())
        if (ai.state != AI_STATE_DEAD &&
            ai.state != AI_STATE_PRESERVED &&
            ai.isCultist &&
            ai.cultID == rivalCultID)
          defenders.push(ai);
      return defenders;
    }

// returns live player-side attackers in this mission area
  function rivalBaseAttackers(): Array<AI>
    {
      var attackers = [];
      for (ai in game.area.getAllAI())
        if (isRivalBaseAttacker(ai))
          attackers.push(ai);

      if (game.player.state == PLR_STATE_HOST &&
          isRivalBaseHostAttacker(game.player.host) &&
          attackers.indexOf(game.player.host) < 0)
        attackers.push(game.player.host);
      return attackers;
    }

// checks whether an AI is a player cult attacker
  function isRivalBaseAttacker(ai: AI): Bool
    {
      return (
        ai != null &&
        ai.state != AI_STATE_DEAD &&
        ai.state != AI_STATE_PRESERVED &&
        ai.isPlayerCultist()
      );
    }

// checks whether the current player host should draw defender hostility
  function isRivalBaseHostAttacker(ai: AI): Bool
    {
      return (
        ai != null &&
        ai.state != AI_STATE_DEAD &&
        ai.state != AI_STATE_PRESERVED &&
        (!ai.isCultist ||
         ai.cultID != rivalCultID)
      );
    }

// marks mission sewer exits so completed mission areas are removed
  function setupSewerExits()
    {
      for (o in game.area.getObjects())
        if (o.type == 'sewer_exit')
          {
            var exit: SewerExit = cast o;
            exit.missionID = id;
          }
    }

// finds a valid 2x2 sanctum anchor inside sewer rooms
  function findSanctumRoomLocation(): { x: Int, y: Int }
    {
      if (game.area.generatorInfo == null ||
          game.area.generatorInfo.rooms == null ||
          game.area.generatorInfo.rooms.length == 0)
        return null;

      var valid = [];
      var preferred = [];
      for (room in game.area.generatorInfo.rooms)
        {
          var centerX = room.x1 + Std.int(room.w / 2);
          var centerY = room.y1 + Std.int(room.h / 2);
          var anchor = findSanctumAnchorInRoom(room, centerX, centerY);
          if (anchor == null)
            continue;
          var info = {
            room: room,
            anchor: anchor,
          };
          valid.push(info);
          if (!hasSewerExitInRoom(room))
            preferred.push(info);
        }

      var pool = (preferred.length > 0 ? preferred : valid);
      if (pool.length == 0)
        return null;
      return pool[Std.random(pool.length)].anchor;
    }

// finds closest valid sanctum anchor inside one room
  function findSanctumAnchorInRoom(room: _Room,
      centerX: Int, centerY: Int): { x: Int, y: Int }
    {
      var desiredX = centerX - 1;
      var desiredY = centerY - 1;
      var spots = [];
      for (y in room.y1...room.y2 - SANCTUM_H + 2)
        for (x in room.x1...room.x2 - SANCTUM_W + 2)
          {
            if (!canPlaceSanctumAt(x, y))
              continue;
            var dx = x - desiredX;
            var dy = y - desiredY;
            spots.push({
              x: x,
              y: y,
              d2: dx * dx + dy * dy,
            });
          }
      return closestSanctumSpot(spots);
    }

// checks whether one room contains a sewer exit
  function hasSewerExitInRoom(room: _Room): Bool
    {
      for (o in game.area.getObjects())
        {
          if (o.type != 'sewer_exit')
            continue;
          if (o.x < room.x1 ||
              o.x > room.x2 ||
              o.y < room.y1 ||
              o.y > room.y2)
            continue;
          return true;
        }
      return false;
    }

// find closest valid 2x2 sanctum anchor near a tile
  function findSanctumLocationNear(xo: Int, yo: Int,
      radius: Int): { x: Int, y: Int }
    {
      var spots = [];
      for (dy in -radius...radius)
        for (dx in -radius...radius)
          {
            var x = xo + dx;
            var y = yo + dy;
            if (!canPlaceSanctumAt(x, y))
              continue;
            spots.push({
              x: x,
              y: y,
              d2: dx * dx + dy * dy,
            });
          }
      return closestSanctumSpot(spots);
    }

// find a valid 2x2 sanctum anchor anywhere in the area
  function findSanctumLocation(): { x: Int, y: Int }
    {
      var spots = [];
      for (y in 0...game.area.height - SANCTUM_H + 1)
        for (x in 0...game.area.width - SANCTUM_W + 1)
          {
            if (!canPlaceSanctumAt(x, y))
              continue;
            var dx = x - game.playerArea.x;
            var dy = y - game.playerArea.y;
            spots.push({
              x: x,
              y: y,
              d2: dx * dx + dy * dy,
            });
          }
      return closestSanctumSpot(spots);
    }

// choose closest sanctum spot with stable tie breaks
  function closestSanctumSpot(
      spots: Array<{ x: Int, y: Int, d2: Int }>): { x: Int, y: Int }
    {
      if (spots.length == 0)
        return null;
      spots.sort(function(a, b)
        {
          if (a.d2 != b.d2)
            return a.d2 - b.d2;
          if (a.y != b.y)
            return a.y - b.y;
          return a.x - b.x;
        });
      return {
        x: spots[0].x,
        y: spots[0].y,
      };
    }

// check whether a 2x2 sanctum can be placed at top-left tile x,y
  function canPlaceSanctumAt(x: Int, y: Int): Bool
    {
      for (dy in 0...SANCTUM_H)
        for (dx in 0...SANCTUM_W)
          {
            var tx = x + dx;
            var ty = y + dy;
            if (!game.area.isWalkable(tx, ty) ||
                game.area.hasObjectAt(tx, ty) ||
                game.area.getAI(tx, ty) != null ||
                (game.playerArea.x == tx &&
                 game.playerArea.y == ty))
              return false;
          }
      return true;
    }

// spawn one rival base sanctum organ group
  function spawnSanctumGroup(x: Int, y: Int): RivalBaseOrgan
    {
      var icon = getSanctumIcon();
      var size = game.getRivalCultByID(rivalCultID).members.length;
      var health = Std.int(Math.min(CultConst.RIVAL_ALTAR_HEALTH_MAX,
        CultConst.RIVAL_ALTAR_HEALTH + CultConst.RIVAL_ALTAR_HEALTH_PER_MEMBER * size));
      var organ = new RivalBaseOrgan(RIVAL_SANCTUM, N('false altar'),
        game.area.id, x, y, SANCTUM_W, SANCTUM_H, health, icon);
      organs.push(organ);

      for (dy in 0...SANCTUM_H)
        for (dx in 0...SANCTUM_W)
          {
            var partIndex = dy * SANCTUM_W + dx;
            new RivalBaseOrganObject(game, game.area.id,
              x + dx, y + dy, id, organ.id, partIndex);
          }
      return organ;
    }

// returns cult-specific sanctum icon
  function getSanctumIcon(): _Icon
    {
      var rival = game.getRivalCultByID(rivalCultID);
      return CultConst.info(rival.rivalInfoID).sanctumIcon;
    }

// returns rival organ by ID
  public function getOrgan(organID: Int): RivalBaseOrgan
    {
      for (organ in organs)
        if (organ.id == organID)
          return organ;
      return null;
    }

// applies combat damage to a rival organ
  public function damageOrgan(organ: RivalBaseOrgan, damage: Int)
    {
      if (organ.destroyed)
        return;
      organ.health -= damage;
      organSound(organ, organ.health > 0 ? 'hit' : (organ.type == RIVAL_TRAP ? 'rupture' : 'collapse'));
      if (organ.type != RIVAL_SANCTUM)
        {
          if (organ.health > 0)
            return;
          organ.health = 0;
          organ.destroyed = true;
          refreshOrganObjects(organ);
          if (organ.type == RIVAL_WARD)
            game.log(T('The heretic ward crumbles.'));
          else
            game.log(T('The heretic snare dries up.'));
          return;
        }
      if (organ.health > 0)
        {
          refreshOrganObjects(organ);
          game.log(T('The false altar shudders.'));
          sendWaves(organ);
          return;
        }
      organ.health = 0;
      organ.destroyed = true;
      refreshOrganObjects(organ);
      // it slumps into its ruin as the blow lands, the place quaking, and only then swaps to it
      if (game.area.id == organ.areaID)
        game.scene.propFx({
          col: organ.x,
          row: organ.y,
          w: organ.width,
          h: organ.height,
          kind: COLLAPSE,
          held: true,
        });
      game.log(T('The false altar collapses.'));
      sendWaves(organ);
    }

// plays a rival organ's hit or destroy sound where it stands: the altar and wards are stone, a snare
// is slime. only in the area being played, and never headless
  function organSound(organ: RivalBaseOrgan, what: String)
    {
      if (game.scene == null ||
          game.area.id != organ.areaID)
        return;
      game.scene.sounds.play('cult/' + (organ.type == RIVAL_TRAP ? 'flesh-' : 'stone-') + what, {
        x: organ.x,
        y: organ.y,
        always: true,
      });
    }

// refreshes visible object parts linked to rival organ
  function refreshOrganObjects(organ: RivalBaseOrgan)
    {
      var area = game.region.get(organ.areaID);
      if (area == null)
        return;
      for (o in area.getObjects())
        if (o.type == 'rival_base_organ')
          {
            var obj: RivalBaseOrganObject = cast o;
            if (obj.missionID != id ||
                obj.organID != organ.id)
              continue;
            obj.destroyed = organ.destroyed;
            obj.syncOrganImage();
            if (obj.entity != null)
              obj.updateImage();
            area.recalcTile(o.x, o.y);
          }
      // a destroyed organ changes its prop key to the ruin (a false altar's own collapse fx swaps it)
      if (organ.destroyed &&
          organ.type != RIVAL_SANCTUM &&
          game.scene != null &&
          game.area == area)
        game.scene.updateObjects3D();
    }

// wipes the rival out (unless its leader already died in the raid) and pays the raid: base resources and
// the raid's bodies into Cadaverum
  public override function onSuccess()
    {
      var rival = game.getRivalCultByID(rivalCultID);
      if (rival.state != CULT_STATE_DEAD)
        rival.wipe();
      var base = game.cults[0].base;
      var loot = new CultBaseResources(CultConst.RIVAL_LOOT, CultConst.RIVAL_LOOT, CultConst.RIVAL_LOOT);
      base.resources.add(loot, base.stockpileCap());
      game.logsg(T('The raid brings {loot} to the Sanctum.', { loot: loot.text() }));

      // every body in the mission area is the raid's
      BaseDefenseLogic.loadBodiesIntoStorage(game, 0);
    }

// a raid that ends greys its lair's wards and snares out (RivalBaseOrganObject.getModelKey)
  public override function success()
    {
      super.success();
      refreshLair();
    }

// same for a lost one
  public override function fail()
    {
      super.fail();
      refreshLair();
    }

// rebuilds the lair's props if it is on screen
  function refreshLair()
    {
      if (game.scene != null &&
          game.area != null &&
          game.area.id == areaID)
        game.scene.updateObjects3D();
    }

// a failed raid may leave the rival a recruit stronger
  public override function onFail()
    {
      if (Std.random(100) < CultConst.RIVAL_FAIL_RECRUIT_PCT)
        game.getRivalCultByID(rivalCultID).recruitMember();
    }
}
