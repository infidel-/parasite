// game area

package game;

import l10n.Loc;
import ai.*;
import objects.*;
import gen._GenNode;
import const.WorldConst;
import const.ItemsConst;
import const.NameConst;
import tiles.Sewers;
import tiles.Tileset;
import mods.ModEventRegistry;

class AreaGame extends _SaveObject
{
  static var _ignoredFields = [
    'region', 'events', 'npc', 'parent',
    'info', 'clueSpawnPoints', '_decalCells',
    'spawnCells', '_boothX', '_boothY',
    'genTree', 'genSeed', '_baseFence',
    'viewRect',
  ];
  var game: Game;
  var region: RegionGame;
  public var regionID: Int;

  public var id: Int; // area id
  public var name: String; // area name
  public var districtName: String; // thematic district name (city areas only, null otherwise)
  public var districtSector: Int; // 1-based sector number within district (0 if none)
  public var typeID: _AreaType; // area type id - city block, military base, etc
  public var tileID: Int; // tile id on tilemap
  public var isGenerated: Bool; // has this area been generated?
  public var cityGenSeed: Int; // seed for the 3D city generator (city areas); -1 = none/old save
  public var cityGenVersion: Int; // the city layout version it was generated at (citygen.CityProfile.Profiles.VERSION); 0 = before downtown's two-cell pavement
  public var isEntering: Bool; // is the player entering this area atm?
  public var isKnown: Bool; // has the player seen this area?
  public var highCrime: Bool; // low density area can become high crime
  public var info: AreaInfo; // area info link
  public var width: Int;
  public var height: Int;
  public var x: Int; // x,y in region
  public var y: Int;
  public var turns: Int; // turns spent in this area counter
  public var events: Array<scenario.Event>; // events array
  public var npc: List<scenario.NPC>; // npc list

  // habitat related
  public var parentID: Int;
  public var parent(get, null): AreaGame; // parent area (for sub-areas, habitats)
  public var habitat: Habitat; // habitat stuff
  public var isHabitat: Bool; // is this area itself a habitat?
  public var hasHabitat: Bool; // does this area have a habitat child?
  public var habitatAreaID: Int; // area id of habitat

  public var alertnessMod: Float; // changes to alertness until next reset
  // we store all changes until player leaves the current area for propagation
  public var alertness(get, set): Float; // area alertness (authorities) (0-100%)
  var _alertness: Float; // actual alertness storage

  public static var _maxID: Int = 0; // area id counter
  // the share of a military base's furniture tops kept bare for clues
  static inline var MIL_CLUE_SPOT_PCT = 40;
  // a lab's or a base's clues: the most lying about at once, the chance a turn short of them lays
  // one, the chance that one may go into a room already holding one, and the chance it is dropped
  // on a room floor instead (at most one there)
  static inline var CLUE_MAX = 2;
  static inline var CLUE_SPAWN_PCT = 25;
  static inline var CLUE_ROOM_SECOND_PCT = 30;
  static inline var CLUE_FLOOR_PCT = 10;

  // these are empty until the area has been generated
  // when player leaves the area, ai list is emptied, cells and objects are saved
  var _cells: Array<Array<Int>>; // cell types
  public var tiles: Array<Array<tiles.Tile>>; // tile ids and layered decoration
  var _ai: List<AI>; // AI list
  var _objects: Map<Int, AreaObject>; // area objects list
  var _pathEngine: aPath.Engine;
  var _tileset: Tileset;
  var _decalCells: Array<{ x: Int, y: Int, tag: String }>; // transient FIFO of dynamic-decal cells (blood splats + money + bullet holes; cap eviction; not saved)
  public var clueSpawnPoints: Array<{ x: Int, y: Int }>;
  public var guardSpawnPoints: Array<{ x: Int, y: Int }>;
  public var importantGuardSpawnPoints: Array<{ x: Int, y: Int }>;
  // a military base's fence ring, re-derived from the grid on first ask (baseFence). not saved
  var _baseFence: gen.military.MilitaryGen._Rect;
  // the cell the parking entry's guard booth stands on, or -1,-1 where there is no gate. the booth
  // is render-only geometry with no tile of its own, so this is the only thing that knows it is
  // solid; transient, because initSpawnPoints re-derives it from the cell grid on every load (see
  // gate()) and a saved copy would only be a second answer to disagree with
  var _boothX: Int = -1;
  var _boothY: Int = -1;
  public var bellRung: Bool; // the library's bell has rung for the book: it calls campus security once
  public var generatorInfo: _GeneratorInfo;
  // the generation tree this area was built from, and the seed that dealt it. TRANSIENT BY
  // DESIGN, both of them: gen._GenNode is in-memory only on the grounds that nothing downstream
  // reads blocks, and this keeps the root alive only for the console (`area room`) instead of
  // reviving it as a second source of truth. a loaded save has neither and says so
  public var genTree: _GenNode;
  public var genSeed: Int = -1;
  // walkable cells inside the AI spawn region (see getSpawnRect) - drives the AI budget.
  // transient: recomputed on every visibility update, never saved
  public var spawnCells: Int;
  // the player's on-screen region (see getViewRect), refreshed with spawnCells so the hot
  // inVisibleRect checks do not redo the camera maths. transient, never saved
  public var viewRect: { x1: Int, y1: Int, x2: Int, y2: Int };
  // bumped by every updateVisibility() call. the 3D layer polls rather than listens (see
  // render.View's rAF loop), so this is what tells render.world.VisionMask that a sightline changed
  // without the player moving - opening a door is the case that needs it. transient, never saved
  public var visRev: Int = 0;
  // the terminal version's map memory (tty.MapView.mark): 0 for a cell never seen, 1 for its ground,
  // 2 for what stands on it too. null until something is seen and again once the player leaves, so
  // only the current area has one and only its save carries one
  public var seen: Array<Array<Int>>;


  public function new(g: Game, r: RegionGame, tv: _AreaType, vx: Int, vy: Int)
    {
      game = g;
      region = r;
      regionID = r.id;
      id = _maxID++;
      x = vx;
      y = vy;
      init();
      typeID = tv; // reset to correct on create
      initPost(false);
    }

// init object before loading/post creation
  public function init()
    {
      typeID = AREA_GROUND;
      events = [];
      isGenerated = false;
      cityGenSeed = -1;
      cityGenVersion = 0;
      isEntering = false;
      isKnown = false;
      isHabitat = false;
      hasHabitat = false;
      highCrime = false;
      habitat = null;
      name = null;
      districtName = null;
      districtSector = 0;
      parentID = -1;
      width = -1;
      height = -1;
      _alertness = 0;
      bellRung = false;
      alertnessMod = 0;
      habitatAreaID = 0;
      turns = 0;
      tileID = 0;
      npc = new List();
      _cells = [];
      tiles = [];
      clueSpawnPoints = [];
      guardSpawnPoints = [];
      importantGuardSpawnPoints = [];
      _ai = new List();
      _objects = new Map();
      _pathEngine = null;
      _tileset = null;
      _decalCells = [];
      seen = null;
      spawnCells = 0;
      viewRect = {
        x1: 0,
        y1: 0,
        x2: 0,
        y2: 0,
      };
    }

// called after load or creation
  public function initPost(onLoad: Bool)
    {
      if (!onLoad)
        updateType();
      else
        {
          info = WorldConst.getAreaInfo(typeID);
        }
      if (onLoad && isGenerated)
        _pathEngine = new aPath.Engine(this, width, height);
    }

// called after main load
  public function loadPost()
    {
      region = game.world.get(regionID);
      if (id > AreaGame._maxID)
        AreaGame._maxID = id;
      for (ai in _ai)
        {
          if (ai.id > AIData._maxID)
            AIData._maxID = ai.id;
          ai.loadPost();
        }
      // drop ground pickups whose item info failed to resolve (mod that
      // supplied the item id is no longer enabled)
      var orphan: Array<AreaObject> = [];
      for (o in _objects)
        {
          if (o.id > AreaObject._maxID)
            AreaObject._maxID = o.id;
          if (o.item != null && o.item.info == null)
            orphan.push(o);
        }
      for (o in orphan)
        _objects.remove(o.id);
      Inventory.loadOrphanCount += orphan.length;

      migrateCityGrid();
      migrateCorpStairs();
      // save migration: a military base generated before the fenced base existed is thrown away, so
      // the next entry builds the new one. the one the player stands in is walked out of and back
      // into by Loader instead, once the whole load chain has run
      if (isOldBase() &&
          !(game.location == LOCATION_AREA &&
            game.area == this))
        regenerate();
    }

// is this a military base generated before the fenced base existed (a save from the 2D era)? its
// grid has no fence ring
  public function isOldBase(): Bool
    {
      return typeID == AREA_MILITARY_BASE &&
        isGenerated &&
        baseFence() == null;
    }

// a military base's fence ring, or null in any other area
  function baseFence(): gen.military.MilitaryGen._Rect
    {
      if (typeID != AREA_MILITARY_BASE)
        return null;
      if (_baseFence == null)
        _baseFence = gen.military.MilitaryGen.fenceOf(_cells, width, height);
      return _baseFence;
    }

// is this cell outside a military base's fence? the ring itself counts, which is where its gate and
// its breaches are. false in any other area
  public function isOutsideBase(x: Int, y: Int): Bool
    {
      var f = baseFence();
      return f != null &&
        (x <= f.x1 ||
         x >= f.x2 ||
         y <= f.y1 ||
         y >= f.y2);
    }

// may the player leave a military base from this cell: outside the fence, with none of the base's
// own people alerted (the Group's hunt the parasite anywhere, they do not seal the base)
  public function canLeaveBase(x: Int, y: Int): Bool
    {
      if (!isOutsideBase(x, y))
        return false;
      for (ai in _ai)
        if (ai.state == AI_STATE_ALERT &&
            !ai.isGroup())
          return false;
      return true;
    }

// does any unfriendly, alerted AI see this cell? the gate on slipping out of sight (objects.Dumpster).
// alerted is ALERT or either SEARCH state; the player's own cultists, agreeable AI and dogs (no
// witness to anything) are no threat
  public function hostileSees(x: Int, y: Int): Bool
    {
      for (ai in _ai)
        if ((ai.state == AI_STATE_ALERT ||
            ai.state == AI_STATE_SEARCH_LAST_SEEN ||
            ai.state == AI_STATE_SEARCH_AREA) &&
            ai.type != 'dog' &&
            !ai.isPlayerCultist() &&
            !ai.isAgreeable() &&
            ai.seesPosition(x, y))
          return true;
      return false;
    }

// a random empty cell in a military base's wild margin, off the fence ring: where the player arrives
// on foot, with no sewers to come up through
  function findOutsideLocation(): _Point
    {
      var f = baseFence();
      for (i in 0...200)
        {
          var p = findEmptyLocation();
          if (gen.military.MilitaryGen.outside(f, p.x, p.y))
            return p;
        }
      return findEmptyLocation();
    }

// save migration: corp stairs took ONE walkable cell against the end wall before the 3D model,
// which stands over four sealed ones with the object one cell off the wall. seal the four
// (gen.corp.CorpTemp.stairsCells) and step the object back onto its cell. a stairs object with no
// wall beside it is already there, so this runs once
  function migrateCorpStairs()
    {
      if (info.id != AREA_CORP ||
          !isGenerated)
        return;
      for (o in _objects)
        {
          if (o.type != 'stairs')
            continue;
          for (d in [ [ 0, -1 ], [ 0, 1 ], [ -1, 0 ], [ 1, 0 ] ])
            {
              var t = getCellType(o.x + d[0], o.y + d[1]);
              if (t != Const.TILE_BUILDING &&
                  !(t >= Const.TILE_CORP_WINDOW1 &&
                  t <= Const.TILE_CORP_WINDOWV3))
                continue;
              for (c in gen.corp.CorpTemp.stairsCells(o.x, o.y, o.x + d[0], o.y + d[1]))
                if (getCellType(c.x, c.y) == Const.TILE_FLOOR_CARPET)
                  setCellType(c.x, c.y,
                    Const.TILE_FLOOR_CARPET + gen.corp.CorpTemp.UNWALKABLE_TILE_OFFSET);
              o.x -= d[0];
              o.y -= d[1];
              break;
            }
        }
    }

// save migration: older saves shrank city areas below the CityGen grid (GRID=100), leaving
// visible-but-unreachable streets past the cut. rebuild the tile grid to full size from the
// stored seed so the player can walk the whole block again. objects are untouched
  function migrateCityGrid()
    {
      if (!isCity() ||
          cityGenSeed == -1 ||
          !isGenerated ||
          (width >= info.width && height >= info.height))
        return;
      width = info.width;
      height = info.height;
      game.areaGenerator.city.rebuildCells(this);
      // grid grew: drop the cached tile mirror + path engine so they rebuild at the new size
      tiles = null;
      _pathEngine = new aPath.Engine(this, width, height);
    }

// finds the location where the player appears on entering this area (also where a rebirth in it lands)
  public function entryLocation(): { x: Int, y: Int }
    {
      // at game start always appear on empty location
      var loc = null;
      if (typeID == AREA_MILITARY_BASE)
        loc = findOutsideLocation();
      else if (!info.isInhabited || game.turns == 0)
        loc = findEmptyLocation();
      else
        {
          // location is inhabited, find random exit object
          var tmp = [];
          for (o in _objects)
            if (o.type == info.exit)
              tmp.push(o);

          if (tmp.length == 0)
            {
              trace('inhabited area with no ' + info.exit + ' objects, weird');
              loc = findEmptyLocation();
            }
          else
            {
              var o = tmp[Std.random(tmp.length)];
              loc = { x: o.x, y: o.y };
              // the library's stairs stand over their sealed well: arrive beside them
              if (!isWalkable(o.x, o.y))
                loc = findEmptyLocationNear(o.x, o.y, 3);
            }
        }

      return loc;
    }

// enter this area: generate if needed and update view
  public function enter()
    {
//      game.debug('Area.enter()');
      game.scene.sounds.setAmbient(info.ambient);
      turns = 0;
      game.area = this;
      isEntering = true;

      // generate new area
      if (!isGenerated)
        generate();

      // area already generated
      else
        {
          // show all ai
          for (ai in _ai)
            {
              game.lang.ensureFontLoaded(ai.lang);
              ai.show();
            }

          // show all objects
          for (o in _objects)
            o.show();
        }
      recalcAllTiles();
      // re-track persisted blood/bullet-hole decorations + enforce the cap (trackers aren't saved)
      rebuildDecorTrackers();

      // reinit spawn points
      initSpawnPoints();
      repairGeneratorInfo();

      // enter habitat with active team
      if (isHabitat && game.group.team != null)
        game.group.team.onEnterHabitat();

      var loc = entryLocation();

      // recreate player host AI entity
      if (game.player.state == PLR_STATE_HOST)
        {
          game.player.host.createEntity();
          game.player.host.entity.setMask(
            Const.FRAME_MASK_CONTROL);
          game.player.host.setPosition(loc.x, loc.y);
          _ai.add(game.player.host);
        }
      game.playerArea.moveTo(loc.x, loc.y);
      game.playerArea.ap = 2; // renew AP
      alertnessMod = 0; // clear alertness counter

/*
      // temporary debug stuff
      if (game.turns > 0 && info.isInhabited)
        {
          Const.todo('!!!remove this!!!');
          var info = ItemsConst.getInfo('paper');
          var o = new Paper(game, loc.x, loc.y);
          o.item = {
            id: 'paper',
            name: info.names[Std.random(info.names.length)],
            info: info,
            event: area.event
            };
          addObject(o);
          var o = new Paper(game, loc.x, loc.y);
          o.item = {
            id: 'paper',
            name: info.names[Std.random(info.names.length)],
            info: info,
            event: area.event
            };
          addObject(o);
        }
*/

      // goal received: grow camouflage layer
      if (info.isHighRisk && game.goals.completed(GOAL_EVOLVE_PROBE))
        game.goals.receive(GOAL_EVOLVE_CAMO);

      // goal completed: event area found
      if (events.length > 0)
        game.goals.complete(GOAL_TRAVEL_EVENT);

      // update area view info
      game.scene.area.update();

      // spawn some AI around player on entering area
      // called here because it uses player camera x,y
      // recount the spawn region first: the burst below reads it, and updateVisibility() (the
      // other place that refreshes it) only runs further down - so without this the arrival
      // burst would be sized by whatever area the player was last in
      if (game.turns != 0)
        {
          updateSpawnCells();
          turnSpawnCommonAI(); // spawn AI
          turnSpawnMoreAI(); // spawn AI related to area alertness
          spawnGuards(); // spawn guards and such
        }
      // the library's librarian and the book on its lectern
      if (typeID == AREA_LIBRARY)
        LibraryAreaGenerator.enter(game, this);

      // update AI and objects visibility to player
      updateVisibility();
      game.scene.sounds.onEnterArea();
      // timeline goals hooks
      game.goals.onEnter();

      isEntering = false;

      // mercifully spawn dog nearby if player has no host
      // not on hard survival difficulty
      if (game.player.state == PLR_STATE_PARASITE &&
          game.player.difficulty != HARD &&
          !isHabitat)
        {
          var spot = findEmptyLocationNear(game.playerArea.x,
            game.playerArea.y, 3);
          var ai = new ai.DogAI(game, spot.x, spot.y);
          ai.isCommon = true;
          addAI(ai);
        }

      // notify cult about area entry
      game.cults[0].onEnterArea();
    }

// partially enter area on load
  public function currentAreaLoadPost()
    {
      game.scene.sounds.setAmbient(info.ambient);
      for (o in _objects)
        o.show();
      recalcAllTiles();
      // re-track persisted blood/bullet-hole decorations + enforce the cap (trackers aren't saved)
      rebuildDecorTrackers();

      // reinit spawn points
      initSpawnPoints();
      repairGeneratorInfo();

      // update area view info
      game.scene.area.update();

      // update AI and objects visibility to player
      updateVisibility();
    }

// a facility saved before game.FacilityAreaGenerator recorded every structure's rooms carries a
// record describing its side building alone. the cell grid is persisted verbatim and never
// regenerated, so fixing the generator does not reach an area anyone has already visited — this
// re-derives the rects from that grid instead. a no-op on a complete record
  public function repairGeneratorInfo()
    {
      if (info.id != AREA_FACILITY)
        return;
      FacilityAreaGenerator.repairRooms(this);
    }

// can a clue lie on this military base cell? a furniture top render.military.MilitaryClutter
// dresses (a desk, a table, a cabinet, a footlocker, a bunk or cot, a bench seat), reachable from a
// walkable cell of its own room, and only a stable share of those, so the rest keep their clutter
  function isMilitaryClueSpot(x: Int, y: Int): Bool
    {
      var t = _cells[x][y];
      if (t != Const.TILE_MIL_DESK &&
          t != Const.TILE_MIL_BRIEF_TABLE &&
          t != Const.TILE_MIL_MESS_TABLE &&
          t != Const.TILE_MIL_FILE &&
          t != Const.TILE_MIL_MED_CABINET &&
          t != Const.TILE_MIL_FOOTLOCKER &&
          t != Const.TILE_MIL_BUNK &&
          t != Const.TILE_MIL_COT &&
          t != Const.TILE_MIL_BENCH)
        return false;
      var h = ((x * 73856093) ^ (y * 19349663)) & 0x7fffffff;
      if ((h >>> 3) % 100 >= MIL_CLUE_SPOT_PCT ||
          generatorInfo == null)
        return false;
      // picked up from any of the eight cells round it (PlayerArea), but never through a wall
      for (r in generatorInfo.rooms)
        {
          if (x < r.x1 ||
              x > r.x2 ||
              y < r.y1 ||
              y > r.y2)
            continue;
          for (i in 0...Const.dirx.length)
            {
              var nx = x + Const.dirx[i];
              var ny = y + Const.diry[i];
              if (nx >= r.x1 &&
                  nx <= r.x2 &&
                  ny >= r.y1 &&
                  ny <= r.y2 &&
                  isWalkable(nx, ny))
                return true;
            }
          return false;
        }
      return false;
    }

// init spawn points list after generation or loading
// necessary for more optimal clue/guard spawns in facilities
// NOTE: used in scenario spaceship generation part
  public function initSpawnPoints()
    {
      if (info.id == AREA_CORP)
        {
          corpSpawnPoints();
          return;
        }
      // the library's one guard post: behind the circulation counter
      if (info.id == AREA_LIBRARY)
        {
          clueSpawnPoints = [];
          guardSpawnPoints = [];
          var post = gen.library.LibraryGen.counterPost(_cells);
          importantGuardSpawnPoints = (post == null ? [] : [ post ]);
          return;
        }
      if (info.id != AREA_FACILITY &&
          info.id != AREA_MILITARY_BASE)
        return;
      clueSpawnPoints = [];
      guardSpawnPoints = [];
      importantGuardSpawnPoints = [];
      for (y in 0...height)
        for (x in 0...width)
          {
            // a base's furniture tops, with no object check: the list has to come out the same on
            // every entry, since render.military.MilitaryClutter keeps its clutter off these spots
            if (info.id == AREA_MILITARY_BASE)
              {
                if (isMilitaryClueSpot(x, y))
                  clueSpawnPoints.push({ x: x, y: y });
                continue;
              }
            // tables only
            if (!Const.isTableTile(_cells[x][y]))
              continue;
            // check if there's an object there
            if (hasObjectAt(x, y))
              continue;
            clueSpawnPoints.push({ x: x, y: y });
          }
//      trace('clueSpawnPoints len:' + clueSpawnPoints.length);

      // check all doors and get guard points outside of the doors to the side
      for (o in _objects)
        {
          if (o.type == 'door')
            {
              // the CLOSED frame: an open door must give the same posts, or they change across a load
              var col = cast(o, objects.Door).closedCol;
              for (i in 0...Const.dirdiagx.length)
                {
                  var x = o.x + Const.dirdiagx[i];
                  var y = o.y + Const.dirdiagy[i];
                  if (!isWalkable(x, y))
                    continue;
                  var addImp = false, addNormal = false;
                  // outside hangar door
                  if (col == Const.FRAME_DOOR_METAL &&
                      _cells[x][y] != Const.TILE_FLOOR_CONCRETE)
                    addImp = true;
                  // outside of the building doors
                  else if (col == Const.FRAME_DOOR_DOUBLE &&
                      _cells[x][y] != Const.TILE_FLOOR_LINO)
                    addImp = true;
                  else if (col == Const.FRAME_DOOR_GLASS &&
                      _cells[x][y] != Const.TILE_FLOOR_LINO)
                    addImp = true;
                  // outside of the inner doors
                  else if (col == Const.FRAME_DOOR_CABINET &&
                      _cells[x][y] == Const.TILE_FLOOR_LINO)
                    addNormal = true;
                  var pt = { x: x, y: y };
                  if (addImp)
                    {
                      for (tmp in importantGuardSpawnPoints)
                        if (tmp.x == pt.x && tmp.y == pt.y)
                          {
                            addImp = false;
                            break;
                          }
                      if (addImp)
                        importantGuardSpawnPoints.push(pt);
                    }
                  else if (addNormal)
                    {
                      for (tmp in guardSpawnPoints)
                        if (tmp.x == pt.x && tmp.y == pt.y)
                          {
                            addNormal = false;
                            break;
                          }
                      if (addNormal)
                        guardSpawnPoints.push(pt);
                    }
                }
            }
        }
      // and the parking entry's own post, which no door can ever give: the compound's gate is a
      // hole in the pavement with a boom barrier across it and a guard booth beside it, and a
      // checkpoint with nobody standing on it is not a checkpoint
      _boothX = -1;
      _boothY = -1;
      var gate = gate();
      if (gate != null)
        {
          importantGuardSpawnPoints.push({
            x: gate.postX,
            y: gate.postY,
          });
          // and the booth's own bay stops being walkable. it is a solid box a metre and a half across
          // and the player was walking through it — but nothing is stamped on the tiles for it (that
          // is what makes the whole checkpoint retroactive), so the block has to be derived here too
          // and re-derived on every load. recalcTile because gate() reached isWalkable on the way in
          // and the cache may already hold this cell
          _boothX = gate.boothX;
          _boothY = gate.boothY;
          recalcTile(_boothX, _boothY);
          // and a base's SECOND rifleman, inside the pedestrian gap past the boom's far end
          // (gen.military.MilitaryGen.gate)
          if (info.id == AREA_MILITARY_BASE)
            importantGuardSpawnPoints.push({
              x: gate.postX + gen.blocks.RoadBlock.ENTRY_W,
              y: gate.postY,
            });
        }
//      trace(importantGuardSpawnPoints);
//      trace(guardSpawnPoints);
    }

// a corp tower floor's one guard post: in front of the security room's console, off the finished
// grid (gen.corp.CorpRooms.securityPost), so a tower saved before the room had a console still
// gets a guard at its desk run
  function corpSpawnPoints()
    {
      clueSpawnPoints = [];
      guardSpawnPoints = [];
      importantGuardSpawnPoints = [];
      if (generatorInfo == null)
        return;
      for (r in generatorInfo.rooms)
        {
          if (r.role != gen.corp.CorpTemp.ROLE_SECURITY)
            continue;
          var post = gen.corp.CorpRooms.securityPost(_cells, r);
          if (post != null &&
              post.y <= r.y2)
            importantGuardSpawnPoints.push(post);
        }
    }

// the parking entry's two cells: the guard post at the mouth of the drive the cars come in by, and
// the bay beside it that the booth stands on and blocks.
//
// read off the TILE GRID and not off an object, exactly as render.facility.FacilityEntry reads the
// gate furniture this guard stands among — so a compound saved long before any of it existed gets
// its checkpoint the next time it is entered. game.FacilityAreaGenerator punches the entry as a
// plain 4x2 hole of alley through the sidewalk band beside the road, so an alley cell within that
// band's width of the road is one of the hole's eight and nothing else in the lot is: the band
// always lies between the lot and the road
  function gate(): { boothX: Int, boothY: Int, postX: Int, postY: Int }
    {
      var x0 = width, x1 = -1, y0 = height, y1 = -1, dir = 0;
      for (y in 0...height)
        for (x in 0...width)
          {
            if (!isMouth(x, y))
              continue;
            var d = roadSide(x, y);
            if (d == 0)
              continue;
            dir = d;
            if (x < x0)
              x0 = x;
            if (x > x1)
              x1 = x;
            if (y < y0)
              y0 = y;
            if (y > y1)
              y1 = y;
          }
      if (dir == 0)
        return null;
      // one row further from the road than the hole reaches: the first lot cell past the mouth. the
      // booth takes the bay in the column before this one, so the guard ends up between it and the
      // barrier, which is where a gate guard stands
      var y = (dir < 0 ? y1 + 1 : y0 - 1);
      // BOTH flanking bays have to be bays, which is the same guard render.facility.FacilityEntry
      // .find makes before it builds anything — and here it is load-bearing rather than tidy: the
      // renderer draws no booth at all if either fails, so blocking on a weaker test walks the player
      // into an obstacle that is not on screen
      if (!isLot(x0 - 1, y) ||
          !isLot(x1 + 1, y) ||
          !isWalkable(x0, y))
        return null;
      return {
        boothX: x0 - 1,
        boothY: y,
        postX: x0,
        postY: y,
      };
    }

// is this cell part of the gate MOUTH — the hole through the pavement band? two ids, because the row
// of it the boom lies across is Const.TILE_ALLEY_UNWALKABLE (gen.facility.FacilityTemp.TEMP_BARRIER)
// and the bounding box below has to span the whole hole or the checkpoint reads a row short
  inline function isMouth(x: Int, y: Int): Bool
    {
      return _cells[x][y] == Const.TILE_ALLEY ||
        _cells[x][y] == Const.TILE_ALLEY_UNWALKABLE;
    }

// is this cell open lot? false off the grid. Const.TILE_ALLEY is the yard and the gaps between
// plots, Const.TILE_PARKING is the car park, and the two Const.TILE_PARKING_CAR ids are a parked
// car's footprint — render.facility.FacilityModel reads all four back as Surf.LOT. The two rows
// inside the gate's mouth are car park, so a test on the alley alone drew no booth at all; and the
// far flank's bay is the one gen.facility.FacilityBays parks in first, so a test without the car
// ids drew the booth and left its cell walkable
  inline function isLot(x: Int, y: Int): Bool
    {
      if (x < 0 ||
          y < 0 ||
          x >= width ||
          y >= height)
        return false;
      var t = _cells[x][y];
      return t == Const.TILE_ALLEY ||
        t == Const.TILE_PARKING ||
        t == Const.TILE_PARKING_CAR ||
        t == Const.TILE_PARKING_CAR_ORIGIN;
    }

// which way the main road lies from this cell, or 0 if it is further off than the sidewalk band is
// wide (game.FacilityAreaGenerator lays that band 2 cells deep, and render.facility.FacilityPaint
// .isEntry measures against the same number)
  function roadSide(x: Int, y: Int): Int
    {
      for (i in 1...3)
        {
          if (y - i >= 0 &&
              _cells[x][y - i] == Const.TILE_ROAD)
            return -1;
          if (y + i < height &&
              _cells[x][y + i] == Const.TILE_ROAD)
            return 1;
        }
      return 0;
    }

// leave this area: hide gui, despawn, etc
  public function leave()
    {
//      game.debug('Area.leave()');
      seen = null;
      // a teardown (Game.restartPre: restart, load) runs no gameplay on the game it discards: no
      // body discovery, no despawn hooks (removeAI), no team, manager or cult listeners
      if (!isHabitat &&
          game.isInited)
        {
          // count all bodies and discover them in bulk
          var totalPoints = 0;
          var totalBodies = 0;
          for (o in _objects)
            if (o.type == 'body')
              {
                var body: BodyObject = cast o;
                totalPoints += body.organPoints;
                totalBodies++;
              }

          // notify world about bodies discovered
          if (totalBodies == 1)
            game.managerRegion.onBodyDiscovered(this, totalPoints);

          else if (totalBodies > 0)
            game.managerRegion.onBodiesDiscovered(this, totalBodies,
              totalPoints);
        }

      // remove all ai
      for (ai in _ai)
        {
          if (ai.state == AI_STATE_PRESERVED)
            ai.hide();
          else removeAI(ai);
        }

      // remove host AI entity link (AI entity already removed above)
      if (game.player.state == PLR_STATE_HOST)
        game.player.host.entity = null;

      // hide static objects and remove dynamic ones
      // all objects in habitat are considered static
      for (o in _objects)
        if (o.isStatic || isHabitat)
          o.hide();
        else removeObject(o);
      clearTemporaryDecorations();
      if (!game.isInited)
        return;

      // leave area with active team
      if (game.group.team != null)
        game.group.team.onLeaveArea();

      // remove events
      game.managerArea.onLeaveArea();

      // notify cult about leaving area
      game.cults[0].onLeaveArea(this);
    }

// remove temporary decorations (blood splats + thrown money + bullet holes) from tile data on area exit
  function clearTemporaryDecorations()
    {
      if (tiles == null ||
          tiles.length == 0)
        return;

      for (y in 0...height)
        for (x in 0...width)
          {
            var tile = tiles[x][y];
            if (tile == null ||
                tile.decoration == null ||
                tile.decoration.length == 0)
              continue;

            var hasTemp = false;
            for (decoration in tile.decoration)
              if (decoration.tag == 'SPLAT' ||
                  decoration.tag == 'MONEY' ||
                  decoration.tag == 'WALLHOLE')
                {
                  hasTemp = true;
                  break;
                }
            if (!hasTemp)
              continue;

            var filtered = [];
            for (decoration in tile.decoration)
              if (decoration.tag != 'SPLAT' &&
                  decoration.tag != 'MONEY' &&
                  decoration.tag != 'WALLHOLE')
                filtered.push(decoration);
            tile.decoration = filtered;
          }
    }

// DEBUG ONLY (console: area regen). throw this area's map and everything standing on it away so
// the next enter() builds it again. the player must already be out of the area - leave() has run -
// because every object here is removed outright. the player's host goes with them and that is
// correct - enter() re-creates its entity and adds it back at the new spawn point
  public function regenerate()
    {
      for (ai in [ for (ai in _ai) ai ])
        removeAI(ai);
      for (o in [ for (o in _objects) o ])
        removeObject(o);
      _cells = [];
      tiles = [];
      clueSpawnPoints = [];
      guardSpawnPoints = [];
      importantGuardSpawnPoints = [];
      _decalCells = [];
      generatorInfo = null;
      genTree = null;
      genSeed = -1;
      _baseFence = null;
      _pathEngine = null;
      _boothX = -1;
      _boothY = -1;
      isGenerated = false;
    }

// generate a new area map
  public function generate()
    {
      if (isGenerated)
        return;
//      game.debug('Area.generate()');

      // a military base created before the fenced base existed carries the old 40-50 cell grid, which
      // cannot hold one (gen.blocks.MilitaryBlocks): roll it to the base's own size the first time it
      // is generated, as setType would have
      if (typeID == AREA_MILITARY_BASE &&
          (width < info.width - 10 ||
           height < info.height - 10))
        {
          width = info.width - 10 + 10 * Std.random(2);
          height = info.height - 10 + 10 * Std.random(2);
        }
      // and an underground lab created before gen.lab took it carries the 2D generator's 45x35, which
      // the grown plate does not fit: it is generated at its exact size, as setType now creates one.
      // so is a city created before cities took their full grid: migrateCityGrid only grows the
      // generated ones, and the 3D street renderer draws the full grid whatever the cut
      if (typeID == AREA_UNDERGROUND_LAB ||
          isCity())
        {
          width = info.width;
          height = info.height;
        }
      // a habitat is created at the sewer microhabitat's size; one on a mountain is a cave, which
      // gets its own grid the first time it is generated (the parent is known by then)
      if (isCave())
        {
          width = gen.cave.CaveGen.WIDTH;
          height = gen.cave.CaveGen.HEIGHT;
        }

      // clear map
      _cells = [];
      tiles = [];
      _baseFence = null;
      var baseTile = Const.TILE_WALKWAY;
      if (typeID == AREA_GROUND)
        baseTile = Const.TILE_GRASS;
      for (i in 0...width)
        _cells[i] = [];
      for (y in 0...height)
        for (x in 0...width)
          _cells[x][y] = baseTile;

      // measure generation time
      var t = haxe.Timer.stamp();
      game.areaGenerator.generate(this, info);
      var msec = (haxe.Timer.stamp() - t) * 1000.0;
      trace('Area generated in ' + Std.int(msec) + ' ms');

      // set path info
      _pathEngine = new aPath.Engine(this, width, height);

      isGenerated = true; // mark area as ready for entering
      // if the player is in different area currently, hide objects
      // used when area is generated remotely (event object spawn, etc)
      if (!isEntering)
        for (o in _objects)
          if (o.isStatic || isHabitat)
            o.hide();
          else removeObject(o);

//      game.debug('Area generated.');
    }

// get largest rect from starting tile
  public function getRect(sx: Int, sy: Int): _Room 
    {
      var w = 0, h = 0;
      var startTileID = _cells[sx][sy];
      while (true)
        {
          w++;
          if (w > 100)
            {
              trace('rect too large?');
              break;
            }

          if (sx + w > this.width)
            break;
          if (_cells[sx + w][sy] != startTileID)
            break;
        }
      while (true)
        {
          h++;
          if (h > 100)
            {
              trace('rect too large?');
              break;
            }

          if (sy + h > this.height)
            break;
          if (_cells[sx][sy + h] != startTileID)
            break;
        }
      w--;
      h--;
      return {
        id: -1,
        x1: sx,
        y1: sy,
        x2: sx + w,
        y2: sy + h,
        w: w + 1,
        h: h + 1,
      }
    }
/*
// add event object to area
  public function addEventObject(id: String, infoID: String): EventObject
    {
      // generate area if it's not yet generated
      if (!isGenerated)
        generate();

      // default
      var loc = findEmptyLocation();
      var o = addEventObjectInternal(loc.x, loc.y, id, infoID);
      return o;
    }*/

// add event object (low-level)
// NOTE: assumes that area was already generated
  public function addEventObject(ox: Int, oy: Int, name: String, infoID: String): EventObject
    {
      game.debug('!!! event obj ' + id +
        ' loc: (' + ox + ',' + oy +
        ') area: (' + this.x + ',' + this.y + ')');
      var o = new EventObject(game, this.id, ox, oy, name, infoID);
      // hide object if it's not in the current area
      if (game.area != this)
        o.hide();
      addObject(o);
      return o;
    }

// spawn generic pickup item
  public function addItem(ox: Int, oy: Int, item: _Item, ?imageID: Int = 0, ?canActivateNear: Bool = false): Pickup
    {
      if (imageID == 0)
        imageID = Const.FRAME_PICKUP;
      var itemName = (game.player.knowsItem(item.info.id) ?
        item.name : item.info.unknown);
      var o: Pickup = null;
      if (canActivateNear)
        o = untyped new GenericPickupNear(game, id, ox, oy, imageID);
      else o = untyped new GenericPickup(game, id, ox, oy, imageID);
      o.name = itemName;
      o.item = item;
      // a scenario item (ship part) outlives the player leaving the area, or the scenario is stuck
      o.isStatic = (item.info.type == 'scenario');
      // hide object if it's not in the current area
      if (game.area != this)
        o.hide();
      addObject(o);
      if (game.area == this)
        o.entity.setPosition(o.x, o.y);
      return o;
    }

// add object to area (low-level)
  public inline function addObject(o: AreaObject)
    {
      _objects.set(o.id, o);
      if (tiles != null &&
          tiles.length > 0)
        recalcTile(o.x, o.y);
      refreshObjectProps(o);
    }

// tell the 3D view to rebuild its object props, when an object that DRAWS as one is added to or
// removed from the area currently on screen. gated on the model lookup so the ordinary sprite-drawn
// objects (bodies, items, blood) never trigger a rebuild, and on this being the live area so
// generating or populating some other area does not reach into the view
  inline function refreshObjectProps(o: AreaObject)
    {
      if (game != null &&
          game.scene != null &&
          game.area == this &&
          render.world.ObjModels.propFor(o.getModelKey()) != null)
        game.scene.updateObjects3D();
    }

// get object by id
  public inline function getObject(id: Int): AreaObject
    {
      return _objects.get(id);
    }

// check if the area has any objects at (x,y)
  public function hasObjectAt(x: Int, y: Int): Bool
    {
      for (o in _objects)
        if (o.x == x && o.y == y)
          return true;

      return false;
    }

// get objects list at (x,y)
  public function getObjectsAt(x: Int, y: Int): List<AreaObject>
    {
      var tmp = new List<AreaObject>();

      for (o in _objects)
        if (o.x == x && o.y == y)
          tmp.push(o);

      return tmp;
    }


// remove object
  public inline function removeObject(o: AreaObject)
    {
      o.hide();
      _objects.remove(o.id);
      if (tiles != null &&
          tiles.length > 0)
        recalcTile(o.x, o.y);
      refreshObjectProps(o);
    }


// find unseen empty location on map (to spawn stuff)
  public function findUnseenEmptyLocation(): _Point
    {
      // spawn region: the player's actual viewport (3D camera footprint in city areas,
      // the 2D screen rect everywhere else)
      var rect = getSpawnRect();

      // TODO: in case if this works slowly i can rewrite it to find all potential free
      // spots and select one of them
      var cnt = 0;
      while (true)
        {
          cnt++;
          if (cnt > 100)
            {
              trace('findUnseenEmptyLocation(): could not find empty spot (report this please)!');
              return { x: -1, y: -1 };
            }

          var x = rect.x1 + Std.random(rect.x2 - rect.x1);
          var y = rect.y1 + Std.random(rect.y2 - rect.y1);

          // must be empty ground tile
          if (!isWalkable(x, y))
            continue;

          // must not have ai
          if (getAI(x, y) != null)
            continue;

          // no LOS checks when player is entering the area
          if (!isEntering)
            {
              // must not be visible to player as a parasite
              if (game.player.state != PLR_STATE_HOST &&
                  Const.distanceSquared(game.playerArea.x, game.playerArea.y, x, y) < 6 * 6)
                continue;

              // must not be visible to player when possessing a host
              if (game.player.state == PLR_STATE_HOST &&
                  isVisible(game.playerArea.x, game.playerArea.y, x, y))
                continue;
            }

          return { x: x, y: y };
        }

      return { x: -1, y: -1 };
    }


// find an empty walkable cell beside a random object of the given type that the player can't
// currently see, so spawns muster around it (e.g. burning barrels for cult combat ordeals).
// returns { x: -1, y: -1 } when no such object / free cell exists
  public function findLocationNearObject(type: String): _Point
    {
      var list = [];
      for (o in _objects)
        {
          if (o.type != type)
            continue;
          // same hidden-from-player rule as findUnseenEmptyLocation
          if (!isEntering)
            {
              if (game.player.state != PLR_STATE_HOST &&
                  Const.distanceSquared(game.playerArea.x, game.playerArea.y, o.x, o.y) < 6 * 6)
                continue;
              if (game.player.state == PLR_STATE_HOST &&
                  isVisible(game.playerArea.x, game.playerArea.y, o.x, o.y))
                continue;
            }
          list.push(o);
        }
      if (list.length == 0)
        return { x: -1, y: -1 };

      // object cell may be unwalkable (barrels are); take a free cell beside a random hidden one
      var o = list[Std.random(list.length)];
      var loc = findEmptyLocationNear(o.x, o.y, 2);
      if (loc == null)
        return { x: -1, y: -1 };
      return loc;
    }


// find empty location on map (to spawn stuff)
  public function findEmptyLocation(): _Point
    {
      var x = -1;
      var y = -1;
      var cnt = 0;
      while (true)
        {
          cnt++;
          if (cnt > 100)
            {
              trace('could not find empty spot!');
              return { x: 0, y: 0 };
            }

          x = Std.random(width);
          y = Std.random(height);
          if (!isWalkable(x, y))
            continue;

          if (getAI(x, y) != null)
            continue;

          break;
        }

      return { x: x, y: y };
    }

// generic find empty location method with parameters
  public function findLocation(params: {
      near: { x: Int, y: Int }, // near this x, y
      ?radius: Int, // radius to find in (for near)
      ?isUnseen: Bool, // location should be unseen by player
      ?canIncrease: Bool, // can increase radius in case of fail
    }, ?level: Int = 0): { x: Int, y: Int }
    {
      // all map
      if (params.near == null)
        {
          Const.todo('findLocation near == null');
          return null;
        }

      if (params.radius == null)
        params.radius = 3;
      if (params.canIncrease == null)
        params.canIncrease = true;

      var xo = params.near.x;
      var yo = params.near.y;

      // make a temp list of empty spots in square radius
      var tmp = [];
      for (dy in -params.radius...params.radius)
        for (dx in -params.radius...params.radius)
          {
            // no LOS checks when player is entering the area
            if (!isEntering)
              {
                // always check for LOS, even in parasite mode
                if (isVisible(game.playerArea.x, game.playerArea.y,
                      xo + dx, yo + dy))
                  continue;
              }

            if (isWalkable(xo + dx, yo + dy) &&
                getAI(xo + dx, yo + dy) == null &&
                !(game.playerArea.x == xo + dx && game.playerArea.y == yo + dy))
              tmp.push({ x: xo + dx, y: yo + dy });
          }

      // no empty cells found
      if (tmp.length == 0)
        {
          // can increase radius once
          if (level == 0 && params.canIncrease)
            {
              params.radius *= 2;
              return findLocation(params, 1);
            }
        }

      return tmp[Std.random(tmp.length)];
    }

// find location for arrivals with corp elevator priority
  public function findArriveLocation(params: {
      near: { x: Int, y: Int }, // near this x, y
      ?radius: Int, // radius for unseen location search
      ?fallbackRadius: Int, // radius for empty location fallback, <= 0 disables fallback
    }): { x: Int, y: Int }
    {
      if (params.radius == null)
        params.radius = 10;
      if (params.fallbackRadius == null)
        params.fallbackRadius = 5;

      // first try to find special arrival location for some area types (elevator, sewer exit, etc)
      var loc = findSpecialArriveLocation(params);
      if (loc != null)
        return loc;

      loc = findLocation({
        near: { x: params.near.x, y: params.near.y },
        radius: params.radius,
        isUnseen: true
      });
      if (loc != null)
        return loc;

      if (params.fallbackRadius <= 0)
        return null;
      return findEmptyLocationNear(params.near.x, params.near.y,
        params.fallbackRadius);
    }

// find special area entrance tile or sewer-style overflow anchor
  function findSpecialArriveLocation(params: {
      near: { x: Int, y: Int },
      ?radius: Int,
      ?fallbackRadius: Int,
    }): { x: Int, y: Int }
    {
      if (info.id != AREA_CORP &&
          info.id != AREA_SEWERS &&
          info.id != AREA_UNDERGROUND_LAB &&
          info.id != AREA_HABITAT)
        return null;

      var tiles = [];
      var anchors = [];
      var targetType = (
        info.id == AREA_SEWERS ? 'sewer_exit' :
        info.id == AREA_HABITAT ? 'habitat_exit' :
        'elevator'
      );
      for (o in getObjects())
        {
          if (o.type != targetType)
            continue;
          if (!isWalkable(o.x, o.y))
            continue;
          if (game.playerArea.x == o.x &&
              game.playerArea.y == o.y)
            continue;
          var tile = { x: o.x, y: o.y };
          anchors.push(tile);
          if (getAI(o.x, o.y) != null)
            continue;
          tiles.push(tile);
        }
      if (tiles.length > 0)
        {
          if (info.id == AREA_CORP ||
              info.id == AREA_UNDERGROUND_LAB)
            return tiles[Std.random(tiles.length)];
          var best = findNearestArriveTile(tiles, params.near);
          return best;
        }
      if ((info.id == AREA_SEWERS ||
          info.id == AREA_HABITAT) &&
          anchors.length > 0 &&
          params.fallbackRadius > 0)
        {
          var best = findNearestArriveTile(anchors, params.near);
          return findEmptyLocationNear(best.x, best.y, 2);
        }
      return null;
    }

// find nearest arrival tile to target location
  function findNearestArriveTile(tiles: Array<{ x: Int, y: Int }>,
      near: { x: Int, y: Int }): { x: Int, y: Int }
    {
      var best = tiles[0];
      var bestDist = Const.distanceSquared(best.x, best.y, near.x, near.y);
      for (t in tiles)
        {
          var dist = Const.distanceSquared(t.x, t.y, near.x, near.y);
          if (dist < bestDist)
            {
              bestDist = dist;
              best = t;
            }
        }
      return best;
    }


// find empty location on map near xo,yo (to spawn stuff)
  public function findEmptyLocationNear(xo: Int, yo: Int, radius: Int, ?level: Int = 0): _Point
    {
      // make a temp list of empty spots in square radius 3
      var tmp = [];
      for (dy in -radius...radius)
        for (dx in -radius...radius)
          if (isWalkable(xo + dx, yo + dy) &&
              getAI(xo + dx, yo + dy) == null &&
              !(game.playerArea.x == xo + dx &&
                game.playerArea.y == yo + dy))
            tmp.push({ x: xo + dx, y: yo + dy });

      // no empty cells found
      if (tmp.length == 0)
        {
          // can increase radius once
          if (level == 0)
            return findEmptyLocationNear(xo, yo, radius * 2, 1);
        }

      return tmp[Std.random(tmp.length)];
    }

// replace area type and reinit
  public function setType(t: _AreaType)
    {
      typeID = t;
      _tileset = null;
      info = WorldConst.getAreaInfo(typeID);
      // habitat and city areas use exact info dims. city especially: the 3D street renderer
      // rebuilds the full CityGen grid (GRID=100) from the seed, so shrinking the walkable
      // grid would leave visible-but-unreachable streets past the cut edge
      // and the underground lab, whose generator (gen.lab) plans a grown floor plate against its
      // exact size: two corridors' worth of rolled shrinkage would leave no room for the rooms
      if (typeID == AREA_HABITAT ||
          typeID == AREA_UNDERGROUND_LAB ||
          typeID == AREA_LIBRARY ||
          isCity())
        {
          width = info.width;
          height = info.height;
        }
      else
        {
          width = info.width - 10 + 10 * Std.random(2);
          height = info.height - 10 + 10 * Std.random(2);
        }

      // set name
      name = info.name;
      if (typeID == AREA_MILITARY_BASE)
        name = NameConst.generate('%baseA1% %baseB1%');
      else if (typeID == AREA_FACILITY)
        name = NameConst.generate('%tree1% %geo1% %lab1%');
    }

// is this one of the procedural city area types?
  public inline function isCity(): Bool
    {
      return typeID == AREA_CITY_LOW ||
        typeID == AREA_CITY_MEDIUM ||
        typeID == AREA_CITY_HIGH;
    }

// whether the parasite knows human area names yet (gated on society knowledge)
  public function isNameKnown(): Bool
    {
      // early game: society knowledge below 10% hides all area names
      return game.player.skills.getLevel(KNOW_SOCIETY) >= 10;
    }

// human-readable name: district+sector for city areas, else the type/proc name
// ponytail: stale districtName persists if a city area is re-typed post-gen; areas
// don't re-type except habitat sub-areas, so not guarded
  public function getDisplayName(?abbrev: Bool = false): String
    {
      return getDistrictLabel() + getAreaLabel(abbrev);
    }

// non-tinted name prefix shown before the area label (district, or empty)
  public function getDistrictLabel(): String
    {
      if (!isNameKnown() ||
          districtName == null)
        return '';
      return districtName + ' - ';
    }

// the area/sector portion of the name (alert-tinted in the top bar)
// abbrev shortens "Sector" -> "Sec." for tight panels (region tooltip)
  public function getAreaLabel(?abbrev: Bool = false): String
    {
      if (!isNameKnown())
        return T('unknown location');
      if (districtName != null)
        return (abbrev ?
          T('Sec. {n}', { n: districtSector }) :
          T('Sector {n}', { n: districtSector }));
      // a plain WorldConst name is an N string; a generated (NameConst) one stays as it is
      return (name == info.name ? Loc.tr(name) : name);
    }

// alertness severity color word (red/yellow/white/gray) for name tint + tooltip
  public function alertColor(): String
    {
      var a = alertness;
      if (a >= 75)
        return 'red';
      if (a >= 50)
        return 'yellow';
      if (a > 0)
        return 'white';
      return 'gray';
    }

// update area type after change
  public function updateType()
    {
      setType(typeID);

      if (typeID == AREA_GROUND)
        tileID = Const.TILE_REGION_GROUND;
#if !free
      else if (typeID == AREA_CITY_LOW)
        {
          tileID = Const.OFFSET_CITY;
          tileID += x % 4;
          tileID += (y % 4) * 16;
        }
      else if (typeID == AREA_CITY_MEDIUM)
        {
          tileID = Const.OFFSET_CITY + 4;
          tileID += x % 4;
          tileID += (y % 4) * 16;
        }
      else if (typeID == AREA_CITY_HIGH)
        {
          tileID = Const.OFFSET_CITY + 8;
          tileID += x % 4;
          tileID += (y % 4) * 16;
        }
#else
      else if (typeID == AREA_CITY_LOW)
        tileID = Const.TILE_CITY_LOW;
      else if (typeID == AREA_CITY_MEDIUM)
        tileID = Const.TILE_CITY_MEDIUM;
      else if (typeID == AREA_CITY_HIGH)
        tileID = Const.TILE_CITY_HIGH;
#end
      else if (typeID == AREA_MILITARY_BASE)
        tileID = Const.TILE_MILITARY_BASE1 + Std.random(2);
      else if (typeID == AREA_FACILITY)
        tileID = Const.TILE_FACILITY1 +
          Std.random(Const.TILE_MILITARY_BASE1 - Const.TILE_FACILITY1);
    }


// set alertness without counting changes
// used in alertness propagation
  public inline function setAlertness(v: Float)
    {
      _alertness = Const.clampFloat(v, 0, 100.0);
    }

// provide compact serialized field overrides for saver
  public function savePreHook(formatVersion: Int): Dynamic
    {
      return AreaGameSaver.save(this, formatVersion);
    }

// transform compact save format data into legacy runtime fields
  public function loadHook(serialized: Dynamic, formatVersion: Int)
    {
      AreaGameSaver.load(this, serialized, formatVersion);
    }


// get cells array
  public function getCells()
    { return _cells; }

// get tiles array with per-cell decoration
  public function getTiles()
    {
      return tiles;
    }

// ensure tile data mirrors current _cells and has decoration arrays
  public function initTilesFromCells()
    {
      // check if we can reuse existing tiles data, otherwise rebuild it  
      var needsRebuild = (tiles == null ||
        tiles.length != width);
      if (!needsRebuild)
        for (x in 0...width)
          if (tiles[x] == null ||
              tiles[x].length != height)
            {
              needsRebuild = true;
              break;
            }

      // reinit tiles array
      if (needsRebuild)
        {
          tiles = [];
          for (x in 0...width)
            tiles[x] = [];
        }

      // rebuild tile data from cells, preserving existing data if possible
      for (y in 0...height)
        for (x in 0...width)
          {
            var tile = (!needsRebuild ? tiles[x][y] : null);
            if (tile == null)
              {
                tiles[x][y] = {
                  id: _cells[x][y],
                  canSeeThrough: true,
                  isWalkable: true,
                  decoration: [],
                };
                continue;
              }
            tile.id = _cells[x][y];
            if (tile.canSeeThrough == null)
              tile.canSeeThrough = true;
            if (tile.isWalkable == null)
              tile.isWalkable = true;
            if (tile.decoration == null)
              tile.decoration = [];
          }
      recalcAllTiles();
    }

// recalculate cached tile stats for one tile
  public function recalcTile(x: Int, y: Int)
    {
      // out of bounds or no tiles data
      if (x < 0 ||
          y < 0 ||
          x >= width ||
          y >= height ||
          tiles == null ||
          tiles.length == 0)
        return;

      // if there's no tile data for this cell, create it
      var tile = tiles[x][y];
      if (tile == null)
        {
          tile = {
            id: _cells[x][y],
            canSeeThrough: true,
            isWalkable: true,
            decoration: [],
          };
          tiles[x][y] = tile;
        }


      // check base tile stats
      var tileID = _cells[x][y];
      var tileset = getTileset();
      tile.canSeeThrough = (tileset != null &&
        tileset.canSeeThrough(tileID));
      tile.isWalkable = (tileset != null &&
        tileset.isWalkable(tileID));
      // the parking entry's guard booth stands here. it is a solid box drawn straight into the scene
      // with no tile and no object behind it (see gate()), so nothing above this line can know. it
      // still SEES through: the box is glazed on all four sides, and render.world.VisionMask blocks
      // on walls alone, so making it opaque here would put a shadow on the lot that is not on screen
      if (x == _boothX &&
          y == _boothY)
        tile.isWalkable = false;
      if (!tile.canSeeThrough &&
          !tile.isWalkable)
        return;

      // check objects on this tile
      for (o in _objects)
        {
          if (o.x != x ||
              o.y != y)
            continue;
          if (tile.canSeeThrough &&
              !o.canSeeThrough())
            tile.canSeeThrough = false;
          if (tile.isWalkable &&
              !o.isWalkable())
            tile.isWalkable = false;
          if (!tile.canSeeThrough &&
              !tile.isWalkable)
            return;
        }
    }

// recalculate cached tile stats for all tiles
  public function recalcAllTiles()
    {
      // tiles must be initialized
      if (tiles == null ||
          tiles.length == 0)
        {
          initTilesFromCells();
          return;
        }

      // recalc all tiles
      var tileset = getTileset();
      for (y in 0...height)
        for (x in 0...width)
          {
            var tile = tiles[x][y];
            if (tile == null)
              {
                tile = {
                  id: _cells[x][y],
                  canSeeThrough: true,
                  isWalkable: true,
                  decoration: [],
                };
                tiles[x][y] = tile;
              }
            tile.canSeeThrough = (tileset != null &&
              tileset.canSeeThrough(_cells[x][y]));
            tile.isWalkable = (tileset != null &&
              tileset.isWalkable(_cells[x][y]));
          }

      // check all objects
      for (o in _objects)
        {
          if (o.x < 0 ||
              o.y < 0 ||
              o.x >= width ||
              o.y >= height)
            continue;
          var tile = tiles[o.x][o.y];
          if (tile.canSeeThrough &&
              !o.canSeeThrough())
            tile.canSeeThrough = false;
          if (tile.isWalkable &&
              !o.isWalkable())
            tile.isWalkable = false;
        }
    }

// persist one blood splat on a floor cell: what a splat leaves when the 3D view cannot play the
// burst (Particle.createSplat). render.particles.BloodDrop3D writes the same decoration on landing
  public function addSplat(type: String, x: Int, y: Int)
    {
      if (!isWalkable(x, y) ||
          hasObjectAt(x, y))
        return;
      var ic = Const.bloodIcon(type);
      var half = Std.int(Const.TILE_SIZE / 2);
      addTileDecoration(x, y, {
        layerID: getTileset().splatLayerID,
        icon: {
          row: ic.row,
          col: ic.col + Std.random(Const.SPLAT_VARIANTS),
        },
        dx: Std.random(half * 2 + 1) - half,
        dy: Std.random(half * 2 + 1) - half,
        scale: Const.round2(0.1 + 0.9 * Math.random()),
        angle: Const.round2(2 * Math.PI * Math.random()),
        tag: 'SPLAT',
      });
    }

// add one decoration descriptor to a tile
  public function addTileDecoration(x: Int, y: Int,
      decoration: tiles.Decoration)
    {
      // init tiles
      if (x < 0 ||
          y < 0 ||
          x >= width ||
          y >= height)
        return;
      if (tiles == null ||
          tiles.length == 0)
        initTilesFromCells();

      // if there's no tile data for this cell, create it
      var tile = tiles[x][y];
      if (tile == null)
        {
          tile = {
            id: _cells[x][y],
            canSeeThrough: true,
            isWalkable: true,
            decoration: [],
          };
          tiles[x][y] = tile;
          recalcTile(x, y);
        }

      // add decoration
      if (tile.decoration == null)
        tile.decoration = [];
      tile.decoration.push(decoration);
      // cap dynamic decals (blood splats + thrown money + bullet holes): FIFO-evict the oldest
      // tracked one once past the shared per-area max so a long firefight/spree can't grow tiles/save
      // unbounded (transient tracker, rebuilt post-load)
      if (decoration.tag == 'SPLAT' ||
          decoration.tag == 'MONEY' ||
          decoration.tag == 'WALLHOLE')
        {
          if (_decalCells == null) // transient: null on freshly-loaded areas
            _decalCells = [];
          _decalCells.push({
            x: x,
            y: y,
            tag: decoration.tag
          });
          if (_decalCells.length >
              render.RenderConfig.DECAL.dynamicMax)
            {
              var old = _decalCells.shift();
              removeOneDecorAt(old.x, old.y, old.tag);
            }
        }
    }

// current tracked dynamic ground-decal count (blood splats + money; debug/instrumentation; session-added only)
  public function dynamicDecalCount(): Int
    {
      return (_decalCells != null ? _decalCells.length : 0);
    }

// rebuild the transient blood-splat / bullet-hole FIFO trackers from the persisted tile
// decorations. the trackers aren't saved (in _ignoredFields), so after a load they'd start empty
// while the decorations themselves persist in tiles — the per-area cap would then never see the
// old splats and they'd accumulate unbounded across save/load cycles. run on area enter/load to
// re-track and trim any over-cap accumulation (oldest-in-scan-order first — exact death order
// isn't persisted)
  public function rebuildDecorTrackers()
    {
      _decalCells = [];
      if (tiles == null)
        return;
      for (x in 0...width)
        {
          if (tiles[x] == null)
            continue;
          for (y in 0...height)
            {
              var tile = tiles[x][y];
              if (tile == null ||
                  tile.decoration == null)
                continue;
              for (d in tile.decoration)
                if (d.tag == 'SPLAT' ||
                    d.tag == 'MONEY' ||
                    d.tag == 'WALLHOLE')
                  _decalCells.push({ x: x, y: y, tag: d.tag });
            }
        }
      // trim accumulation past the cap, oldest (scan-order) first
      while (_decalCells.length > render.RenderConfig.DECAL.dynamicMax)
        {
          var old = _decalCells.shift();
          removeOneDecorAt(old.x, old.y, old.tag);
        }
    }

// remove a single decoration with the given tag from a cell (oldest-first FIFO eviction)
  function removeOneDecorAt(x: Int, y: Int, tag: String)
    {
      if (tiles == null ||
          x < 0 || y < 0 ||
          x >= width || y >= height)
        return;
      var tile = tiles[x][y];
      if (tile == null ||
          tile.decoration == null)
        return;
      for (d in tile.decoration)
        if (d.tag == tag)
          {
            tile.decoration.remove(d);
            return;
          }
    }


// get string cell type of this cell
  public function getCellTypeString(x: Int, y: Int): String
    {
      if (x < 0 || y < 0 || x >= width || y >= height)
        return null;
      return Const.TILE_TYPE[_cells[x][y]];
    }


// get cell type of this cell
  public function getCellType(x: Int, y: Int): Int
    {
      if (x < 0 || y < 0 || x >= width || y >= height)
        return -1;
      return _cells[x][y];
    }


// does this cell has ai?
  public function hasAI(x: Int, y: Int): Bool
    {
      for (ai in _ai)
        if (ai.x == x && ai.y == y)
          return true;
      return false;
    }

// get ai on this cell
  public function getAIByID(id: Int): AI
    {
      for (ai in _ai)
        if (ai.id == id)
          return ai;
      return null;
    }

// get ai on this cell
  public function getAI(x: Int, y: Int): AI
    {
      for (ai in _ai)
        if (ai.x == x && ai.y == y)
          return ai;
      return null;
    }


// set cell type
  public inline function setCellType(x: Int, y: Int, index: Int)
    {
      if (x >= 0 && y >= 0 && x < width && y < height)
        {
          _cells[x][y] = index;
          if (tiles.length > 0)
            {
              tiles[x][y].id = index;
              recalcTile(x, y);
            }
        }
    }

// get tileset area type for this area
  public function getTilesetTypeID(): _AreaType
    {
      if (typeID == AREA_HABITAT &&
          usesSewerTileset())
        return AREA_SEWERS;
      return typeID;
    }

// is this a habitat built on a mountain, a natural cave? derived from the parent tile rather than
// stored: wilderness habitats were impossible before caves, so every one there is a cave
  public function isCave(): Bool
    {
      return (isHabitat &&
        parent != null &&
        parent.typeID == AREA_GROUND);
    }

// check whether this area should use the sewer tileset
  public function usesSewerTileset(): Bool
    {
      if (typeID == AREA_SEWERS)
        return true;
      if (typeID != AREA_HABITAT ||
          _cells == null)
        return false;

      // NOTE: this is a solution for support old habitat areas without sewer tileset, which were generated before sewer tileset was added
      for (column in _cells)
        {
          if (column == null)
            continue;
          for (tileID in column)
            if (Sewers.isSewerTileID(tileID))
              return true;
        }
      return false;
    }

// get cached tileset for this area type
  public function getTileset(): Tileset
    {
      if (_tileset == null &&
          game != null &&
          game.scene != null &&
          game.scene.images != null)
        _tileset = game.scene.images.getTileset(getTilesetTypeID());
      return _tileset;
    }

// check if you can see through this tile 
  public function canSeeThrough(x: Int, y: Int): Bool
    {
      // out of bounds
      if (x < 0 || y < 0 || x >= width || y >= height)
        return false;

      // init tiles if needed
      if (tiles == null ||
          tiles.length == 0)
        initTilesFromCells();

      // if there's no tile data for this cell, create it
      var tile = tiles[x][y];
      if (tile == null)
        {
          recalcTile(x, y);
          tile = tiles[x][y];
        }
      if (tile == null)
        return false;

      // if tile data is not calculated yet, calculate it
      if (tile.canSeeThrough == null)
        recalcTile(x, y);
      return tile.canSeeThrough;
    }

// check if tile is walkable
  public function isWalkable(x: Int, y: Int): Bool
    {
      if (x < 0 || y < 0 || x >= width || y >= height)
        return false;
      if (tiles == null ||
          tiles.length == 0)
        initTilesFromCells();
      var tile = tiles[x][y];
      if (tile == null)
        {
          recalcTile(x, y);
          tile = tiles[x][y];
        }
      if (tile == null)
        return false;
      if (tile.isWalkable == null)
        recalcTile(x, y);
      return tile.isWalkable;
    }

// check if x1, y1 sees x2, y2
// bresenham copied from wikipedia with one slight modification.
// strict (used by AI gun-fire): a diagonal step may not cut through a solid wall corner
  public function isVisible(x1: Int, y1: Int, x2: Int, y2: Int, ?doTrace: Bool, ?strict: Bool)
    {
      var startx = x1, starty = y1, finx = x2, finy = y2;
      var steep: Bool = (Math.abs(y2 - y1) > Math.abs(x2 - x1));
      var tmp: Int;
      if (steep)
        {
          // swap x1 and y1
          tmp = x1;
          x1 = y1;
          y1 = tmp;

          // swap x2 and y2
          tmp = x2;
          x2 = y2;
          y2 = tmp;
        }

      // make sure x1 < x2
      if (x1 > x2)
        {
          // swap x1 and x2
          tmp = x1;
          x1 = x2;
          x2 = tmp;

          // swap y1 and y2
          tmp = y1;
          y1 = y2;
          y2 = tmp;
        }

      var dx: Int = x2 - x1;
      var dy: Int = Math.floor(Math.abs(y2 - y1));
      var error: Int = Math.floor(dx / 2);
      var yy: Int = y1;
      var ystep: Int = (y1 < y2 ? 1 : -1);

      for (xx in x1...x2)
        {
          // check if this x,y is walkable
          var ok = true;
          if (steep)
            {
//              if (doTrace)
//                trace(yy + ',' + xx);
              ok = canSeeThrough(yy, xx);

              // always see through start and finish
              if (startx == yy && starty == xx)
                ok = true;
              else if (finx == yy && finy == xx)
                ok = true;
            }
          else
            {
//              if (doTrace)
//                trace(xx + ',' + yy);
              ok = canSeeThrough(xx, yy);

              // always see through start and finish
              if (startx == xx && starty == yy)
                ok = true;
              else if (finx == xx && finy == yy)
                ok = true;
            }

          if (!ok)
            return false;

          error -= dy;
          if (error < 0)
            {
              // strict corner block: the line steps diagonally from (xx,yy) to (xx+1,yy+ystep);
              // if BOTH tiles straddling that corner are opaque, it's a solid corner -> no sight
              if (strict == true)
                {
                  var ny = yy + ystep;
                  var a = (steep ? canSeeThrough(ny, xx) : canSeeThrough(xx, ny));
                  var b = (steep ? canSeeThrough(yy, xx + 1) : canSeeThrough(xx + 1, yy));
                  if (!a && !b)
                    return false;
                }
              yy = yy + ystep;
              error = error + dx;
            }
        }

      return true;
    }

// walk a straight ray from (sx,sy) toward (tx,ty) and return the first wall tile hit within
// maxTiles (wall=true), else the last in-bounds tile reached (wall=false, faded off-camera).
// fromCol/fromRow = the last OPEN cell before the hit (the exposed face the ray entered through),
// used to place a bullet hole on the real surface. used to stop a missed bullet's tracer at a wall
  public function rayToWall(sx: Int, sy: Int, tx: Int, ty: Int, maxTiles: Int): { col: Int, row: Int, wall: Bool, fromCol: Int, fromRow: Int }
    {
      var dx = tx - sx, dy = ty - sy;
      var dist = Math.sqrt(dx * dx + dy * dy);
      if (dist < 0.001)
        return { col: sx, row: sy, wall: false, fromCol: sx, fromRow: sy };
      var stepX = dx / dist, stepY = dy / dist;   // unit step, ~one tile per iteration
      var lastCol = sx, lastRow = sy;
      var i = 1;
      while (i <= maxTiles)
        {
          var col = Math.round(sx + stepX * i);
          var row = Math.round(sy + stepY * i);
          if (col != lastCol || row != lastRow)
            {
              // off the map: fade there, no spark
              if (col < 0 || col >= width || row < 0 || row >= height)
                return { col: lastCol, row: lastRow, wall: false, fromCol: lastCol, fromRow: lastRow };
              if (!canSeeThrough(col, row))
                return { col: col, row: row, wall: true, fromCol: lastCol, fromRow: lastRow };
              lastCol = col; lastRow = row;
            }
          i++;
        }
      return { col: lastCol, row: lastRow, wall: false, fromCol: lastCol, fromRow: lastRow };
    }

// add AI to map
  public function addAI(ai: AI)
    {
      game.lang.ensureFontLoaded(ai.lang);
      _ai.add(ai);
      ai.createEntity();
      // mod event: AI actor added to this area
      ModEventRegistry.fire(ModEventRegistry.AI_SPAWN, {
        game: game,
        ai: ai,
        area: this,
      });
    }

// remove AI
  public function removeAI(ai: AI)
    {
//      if (ai.isNPC)
//        game.debug('AI remove ' + ai.id);
      // event: despawn live AI
      if (ai.state != AI_STATE_DEAD &&
          ai != game.player.host &&
          // only called if player in the same area
          game.area == this &&
          // not on a teardown (AreaGame.leave)
          game.isInited)
        ai.onRemove();

      // a despawned or dead AI is no attack target
      game.ui.hud.targeting.clearTargetIf(ai);

      // the player's host takes its NPC along: the link holds wherever the host goes, or the NPC
      // spawns again as a second body when the host walks back into its area
      if (ai.npc != null &&
          ai != game.player.host)
        ai.npc.ai = null;
      ai.entity = null;
      _ai.remove(ai);
      // its enemies were AIs of this area: an AI leaving it (a follower going along) starts clean
      ai.enemies.clear();

      // custodes need to update base roster without cult member sync
      if (ai.isCustos && game.cults[0].base != null)
        game.cults[0].base.onRemoveAI(ai);

      // cultists need to update the ai data in members
      if (ai.isCultist)
        {
          var cult = game.getCultByID(ai.cultID);
          cult.onRemoveAI(ai);
        }
      // remove from all enemies lists
      for (tmp in _ai)
        if (Lambda.has(tmp.enemies, ai.id))
          tmp.enemies.remove(ai.id);
    }

// TURN: area time passage - ai actions, object events
  public function turn()
    {
      // turns spent in this area
      turns++;

      // mission setup before AI turns
      if (isMissionArea())
        game.cults[0].turnMissionPreAI();

      // AI logic
      for (ai in _ai)
        {
          // removed earlier this turn (killed or despawned by another AI): no turn, or it acts as a ghost
          // and puts its id back on the enemies of the AIs removeAI had just cleaned
          if (ai.entity == null)
            continue;
          ai.turnInternal();
          if (game.isInputLocked())
            return;
        }

      // object logic
      for (o in _objects)
        o.turn();

      turnSpawnCommonAI(); // spawn AI
      turnSpawnMoreAI(); // spawn AI related to area alertness
      turnSpawnNPC(); // spawn NPC AI
      turnSpawnClues(); // spawn clues
      turnSpawnTeam(); // spawn team agents
      turnAlertness(); // decrease alertness

      // mission turn processing
      if (isMissionArea())
        game.cults[0].turnMission();
    }


// spawn group team members
  function turnSpawnTeam()
    {
      var team = game.group.team;
      if (team == null ||
          isHabitat ||
          !info.isInhabited)
        return;

      // do not spawn team members in the first area (a little help for newbie players)
      if (!game.goals.completed(GOAL_ENTER_SEWERS))
        return;

      // do not spawn in mission areas
      if (isMissionArea())
        return;

      // limit spawns by turns spent in this area
      if (turns < team.distance)
        return;

      // introduce some randomness
      if (Std.random(100) > 20)
        return;

      // count number of spawned team members
      var numSpawned = 0;
      for (ai in _ai)
        if (ai.isTeamMember && !ai.parasiteAttached)
          numSpawned++;

      var numFree = team.size - numSpawned;
      if (numFree <= 0)
        return;

      // spawn a team member
      var ai = spawnUnseenAI('team', false);
      if (ai == null)
        return;

      game.debug('Team member spawned');
    }


// spawn some clues
  function turnSpawnClues()
    {
      if (!game.player.vars.timelineEnabled ||
          events.length == 0)
        return;

      // NOTE: hmm, it appears that if player stumbles into event location by
      // chance, the clues will spawn anyway. it wasn't intentional but
      // but i'll leave it like that.

      // get the event for which to spawn clues for
      var e = null;
      for (ev in events)
        {
          // all event notes and npcs names/jobs known
          if (ev.notesKnown() &&
              ev.npcNamesOrJobsKnown())
            continue;

          e = ev;

          // i could put events into a temp array but not much need to
          if (Std.random(2) == 0)
            break;
        }
      if (e == null)
        return;

      // get number of clues already spawned
      // and despawn the ones that are far from player
      var cnt = 0;
      var radius = game.player.vars.listenRadius;
      for (o in _objects)
        if (o.item != null &&
            o.item.info.type == 'readable')
          {
            // in radius
            if (game.playerArea.distanceSquared(o.x, o.y) < radius * radius)
              {
                cnt++;
                continue;
              }
            // player sees it
            if (game.playerArea.sees(o.x, o.y))
              {
                cnt++;
                continue;
              }
            // min timeout
            if (game.turns - o.creationTime < 10)
              {
                cnt++;
                continue;
              }

            // despawn readable
            removeObject(o);
          }

      // labs and military bases: now and then one more, on the spots initSpawnPoints kept for them,
      // and seldom a second in a room, or a barracks full of bunks drew most of them
      if (info.id == AREA_FACILITY ||
          info.id == AREA_MILITARY_BASE)
        {
          if (cnt >= CLUE_MAX ||
              Std.random(100) >= CLUE_SPAWN_PCT)
            return;
          var full = (Std.random(100) < CLUE_ROOM_SECOND_PCT ? 2 : 1);

          // somebody dropped an important paper: one on a room floor at most
          var loc = null;
          if (Std.random(100) < CLUE_FLOOR_PCT &&
              !hasFloorClue())
            loc = findFloorClueLocation(full);

          // else a free, unseen spot in a room short of clues
          if (loc == null)
            {
              var spawns = [];
              for (pt in clueSpawnPoints)
                if (isClueSpotUnseen(pt.x, pt.y) &&
                    !hasObjectAt(pt.x, pt.y) &&
                    roomClues(pt.x, pt.y) < full)
                  spawns.push(pt);
              if (spawns.length == 0)
                return;
              loc = spawns[Std.random(spawns.length)];
            }
          spawnDocument(e, loc.x, loc.y);
        }

      // default - generic algorithm for streets
      else
        {
          // streets have minimal amount of clues
          var maxClues = 5;
          switch (info.id)
            {
              case AREA_CITY_HIGH:
                maxClues = 2;
              case AREA_CITY_MEDIUM:
                maxClues = 1;
              case AREA_CITY_LOW:
                maxClues = 1;
              default:
                maxClues = 5;
            }
          var maxSpawn = maxClues - cnt;
          var info = ItemsConst.getInfo(Std.random(100) < 80 ? 'paper' : 'book');
          var list = (info.id == 'paper' ? Const.STREET_DOCUMENTS : Const.STREET_BOOKS);
          for (_ in 0...maxSpawn)
            {
              var loc = findUnseenEmptyLocation();
              if (loc.x < 0)
                {
                  trace('Area.turnSpawnClues(): no free spot for another ' +
                    info.id + ', please report');
                  return;
                }

              // a street paper or book off the street clue sheet, where it used to be the one
              // generic Paper/Book frame
              var tiles = list[Std.random(list.length)];
              var o = new Document(game, this.id, loc.x, loc.y, tiles.row, Std.random(tiles.amount));
              o.name = info.names[Std.random(info.names.length)];
              o.item = {
                game: game,
                id: info.id,
                name: o.name,
                info: info,
                event: e
              };
              addObject(o);
            }
        }
    }

// is this clue spot on screen and out of the player's sight?
  function isClueSpotUnseen(x: Int, y: Int): Bool
    {
      // must be on screen
      if (!inVisibleRect(x, y))
        return false;

      // must not be visible to player as a parasite
      if (game.player.state != PLR_STATE_HOST &&
          Const.distanceSquared(game.playerArea.x, game.playerArea.y, x, y) < 6 * 6)
        return false;

      // must not be visible to player when possessing a host
      if (game.player.state == PLR_STATE_HOST &&
          isVisible(game.playerArea.x, game.playerArea.y, x, y))
        return false;
      return true;
    }

// lay one clue document for this event: a report 80% of the time, else a book, off the labs' or
// the military base's own art
  function spawnDocument(e: scenario.Event, x: Int, y: Int)
    {
      var info = ItemsConst.getInfo(Std.random(100) < 80 ? 'paper' : 'book');
      var mil = (this.info.id == AREA_MILITARY_BASE);
      var list = (info.id == 'paper' ?
        (mil ? Const.MIL_DOCUMENTS : Const.CHEM_LABS_DOCUMENTS) :
        (mil ? Const.MIL_BOOKS : Const.CHEM_LABS_BOOKS));
      var tiles = list[Std.random(list.length)];
      var o = new Document(game, this.id, x, y, tiles.row, Std.random(tiles.amount));
      o.name = info.names[Std.random(info.names.length)];
      o.item = {
        game: game,
        id: info.id,
        name: o.name,
        info: info,
        event: e
      };
      addObject(o);
    }

// is a clue already lying on a walkable cell, i.e. dropped on a floor rather than left on furniture?
  function hasFloorClue(): Bool
    {
      for (o in _objects)
        if (o.item != null &&
            o.item.info.type == 'readable' &&
            isWalkable(o.x, o.y))
          return true;
      return false;
    }

// how many clues lie in the room holding this cell
  function roomClues(x: Int, y: Int): Int
    {
      var r = generatorInfo.getRoomAt(x, y);
      var n = 0;
      for (o in _objects)
        if (o.item != null &&
            o.item.info.type == 'readable' &&
            generatorInfo.getRoomAt(o.x, o.y) == r)
          n++;
      return n;
    }

// a free, unseen floor cell for a dropped clue inside a room holding fewer than `full`, or null
  function findFloorClueLocation(full: Int): { x: Int, y: Int }
    {
      if (generatorInfo == null ||
          generatorInfo.rooms.length == 0)
        return null;
      // ponytail: random probes, a full scan of every room if this misses too often
      for (_ in 0...20)
        {
          var r = generatorInfo.rooms[Std.random(generatorInfo.rooms.length)];
          var x = r.x1 + Std.random(r.x2 - r.x1 + 1);
          var y = r.y1 + Std.random(r.y2 - r.y1 + 1);
          if (isWalkable(x, y) &&
              !hasObjectAt(x, y) &&
              isClueSpotUnseen(x, y) &&
              roomClues(x, y) < full)
            return { x: x, y: y };
        }
      return null;
    }

// decrease area alertness
  function turnAlertness()
    {
      // count number of alerted AI
      var cnt = 0;
      for (ai in _ai)
        if (ai.state == AI_STATE_ALERT ||
            ai.state == AI_STATE_SEARCH_LAST_SEEN ||
            ai.state == AI_STATE_SEARCH_AREA)
          cnt++;

      if (cnt > 0)
        return;

      alertness -= 0.1;
    }

// spawn guards (done once on enter)
// guards stand on their post and do not despawn when unseen
  function spawnGuards()
    {
      // a base's posts are manned by soldiers, and the gate's by riflemen
      var base = (info.id == AREA_MILITARY_BASE);
      var type = (base ? 'soldier' : 'security');
      // large chance on important points
      for (pt in importantGuardSpawnPoints)
        {
          // and a base's gate is never left unmanned: its booth post always gets its rifleman
          if (Std.random(100) > 75 &&
              !(base &&
                pt.x == _boothX + 1 &&
                pt.y == _boothY))
            continue;
          var ai = spawnAI(type, pt.x, pt.y);
          ai.isGuard = true;
          ai.guardTargetX = pt.x;
          ai.guardTargetY = pt.y;
          if (base &&
              !ai.inventory.has('assaultRifle'))
            ai.inventory.addID('assaultRifle');
        }

      // small chance on normal points
      for (pt in guardSpawnPoints)
        {
          if (Std.random(100) > 10)
            continue;
          var ai = spawnAI(type, pt.x, pt.y);
          ai.isGuard = true;
          ai.guardTargetX = pt.x;
          ai.guardTargetY = pt.y;
        }
    }

// spawn NPC AI each turn
  function turnSpawnNPC()
    {
      // no npcs here
      if (npc.length == 0)
        return;

      // npc spawn not enabled yet
      if (!game.player.vars.npcEnabled)
        return;

      // count total npcs with photo known and alive
      var total = 0;
      for (n in npc)
        if (n.jobKnown && !n.isDead)
          total++;

      // get number of npcs alive (excluding player one)
      var cnt = 0;
      for (ai in _ai)
        if (ai.npc != null && !ai.parasiteAttached)
          cnt++;

      if (cnt > 2)
        return;

      var maxSpawn = total - cnt;
      if (maxSpawn > 3)
        maxSpawn = 3;

      var i = 0;
      for (n in npc)
        // alive, unspawned and job/photo known
        if (n.jobKnown && !n.isDead && n.ai == null)
          {
            var ai = spawnUnseenAI(n.type, true);
            if (ai == null)
              break;
            game.debug('spawn npc ' + n.id + ' (ai: ' + ai.id + ')');
            ai.setNPC(n);

            // spawn up to maxSpawn npcs
            i++;
            if (i >= maxSpawn)
              break;
          }
    }

/* quick try.haxe.org (https://try.haxe.org/#C38a6393) test:
class Test {
  static function main() {
    var commonAI = 8;
    var constCells = 650;
    for (i in 0...35)
    {
      if (i == 13)
        trace('===');
      trace((i * 50) + ' | v0.7: ' + Std.int(commonAI * i * 50 / constCells) +
            ', sqrt: ' + Std.int(commonAI * Math.sqrt(i * 50 / constCells)) +
            ', root3:' + Std.int(commonAI * Math.pow(i * 50 / constCells, 0.3)) +
            ', rootX:' + Std.int(commonAI * Math.pow(i * 50 / constCells, 0.7))
           );    
    }
  }
}

0 | v0.7: 0, sqrt: 0, root3:0, rootX:0
50 | v0.7: 0, sqrt: 2, root3:3, rootX:1
100 | v0.7: 1, sqrt: 3, root3:4, rootX:2
150 | v0.7: 1, sqrt: 3, root3:5, rootX:2
200 | v0.7: 2, sqrt: 4, root3:5, rootX:3
250 | v0.7: 3, sqrt: 4, root3:6, rootX:4
300 | v0.7: 3, sqrt: 5, root3:6, rootX:4
350 | v0.7: 4, sqrt: 5, root3:6, rootX:5
400 | v0.7: 4, sqrt: 6, root3:6, rootX:5
450 | v0.7: 5, sqrt: 6, root3:7, rootX:6
500 | v0.7: 6, sqrt: 7, root3:7, rootX:6
550 | v0.7: 6, sqrt: 7, root3:7, rootX:7
600 | v0.7: 7, sqrt: 7, root3:7, rootX:7
===
650 | v0.7: 8, sqrt: 8, root3:8, rootX:8
700 | v0.7: 8, sqrt: 8, root3:8, rootX:8
750 | v0.7: 9, sqrt: 8, root3:8, rootX:8
800 | v0.7: 9, sqrt: 8, root3:8, rootX:9
850 | v0.7: 10, sqrt: 9, root3:8, rootX:9
900 | v0.7: 11, sqrt: 9, root3:8, rootX:10
950 | v0.7: 11, sqrt: 9, root3:8, rootX:10
1000 | v0.7: 12, sqrt: 9, root3:9, rootX:10
1050 | v0.7: 12, sqrt: 10, root3:9, rootX:11
1100 | v0.7: 13, sqrt: 10, root3:9, rootX:11
1150 | v0.7: 14, sqrt: 10, root3:9, rootX:11
1200 | v0.7: 14, sqrt: 10, root3:9, rootX:12
1250 | v0.7: 15, sqrt: 11, root3:9, rootX:12
1300 | v0.7: 16, sqrt: 11, root3:9, rootX:12
1350 | v0.7: 16, sqrt: 11, root3:9, rootX:13
1400 | v0.7: 17, sqrt: 11, root3:10, rootX:13
1450 | v0.7: 17, sqrt: 11, root3:10, rootX:14
1500 | v0.7: 18, sqrt: 12, root3:10, rootX:14
1550 | v0.7: 19, sqrt: 12, root3:10, rootX:14
1600 | v0.7: 19, sqrt: 12, root3:10, rootX:15
1650 | v0.7: 20, sqrt: 12, root3:10, rootX:15
1700 | v0.7: 20, sqrt: 12, root3:10, rootX:15
   */
// max number of visible AI
  public function getMaxAICoef(): Float
    {
      return (spawnCells <
        WorldConst.AREA_AI_CELLS ? 0.6 : 0.3);

    }
  public function getMaxAI(): Int
    {
      return Std.int(info.commonAI *
        Math.pow(1.0 * spawnCells /
          WorldConst.AREA_AI_CELLS, getMaxAICoef()));
    }

// count spawned ai for common/uncommon pools
  function countSpawnedAI(isCommon: Bool): Int
    {
      var cnt = 0;
      for (ai in _ai)
        if (ai.isCommon == isCommon &&
            !ai.isGuard &&
            !isMissionTarget(ai) &&
            !ai.isCultist &&
            !ai.parasiteAttached)
          cnt++;
      return cnt;
    }

// spawn new AI, called each turn
  function turnSpawnCommonAI()
    {
      if (info.commonAI == 0)
        return;

      // get number of common AI excluding player
      var cnt = countSpawnedAI(true);

      // calc max possible number of AI
      var maxAI = getMaxAI();

      // there are enough AI already
      if (cnt > maxAI)
        return;

      // limit number of spawns per turn
      var maxSpawn = maxAI - cnt;
      if (maxSpawn > 10)
        maxSpawn = 10;

      // common police already here (hard capped, a police roll past the cap spawns nothing)
      var police = 0;
      for (ai in _ai)
        if (ai.isCommon &&
            ai.type == 'police')
          police++;

      for (_ in 0...maxSpawn)
        {
          // get random ai class id based on probability
          var rnd = Std.random(100);
          var min = 0;
          var type = null;
          for (key in info.ai.keys())
            {
              if (rnd < min + info.ai[key])
                {
                  type = key;
                  break;
                }

              min += info.ai[key];
            }

          if (type == 'police')
            {
              if (police >= WorldConst.AREA_MAX_COMMON_POLICE)
                continue;
              police++;
            }

          // spawns AI at spot unseen by player
          spawnUnseenAI(type, true);
        }
    }

// spawn some more AI related to area alertness
  function turnSpawnMoreAI()
    {
      if (info.uncommonAI == 0)
        return;

      // get number of uncommon AI (spawned by alertness logic)
      var cnt = countSpawnedAI(false);

      // calc max possible number of AI
      var maxAI =
        Std.int(info.uncommonAI * spawnCells /
          WorldConst.AREA_AI_CELLS);
/*
      trace('info:' + info.uncommonAI +
        ' empty:' + spawnCells +
        ' res:' + maxAI + ' cnt:' + cnt);
*/

      // calculate the actual number to spawn according to the area alertness
      var uncommonAI = Std.int(maxAI * alertness / 100.0);

      // there are enough uncommon AI already
      if (cnt >= uncommonAI)
        return;

      game.info('Uncommon AI ' + cnt + '/' + uncommonAI +
        ' (alertness: ' + Const.round(alertness) + '%, max: ' +
        info.uncommonAI + ')');

      // limit number of spawns per turn
      var maxSpawn = uncommonAI - cnt;
      if (maxSpawn > 10)
        maxSpawn = 10;

      // more spawns here based on area alertness
      // TODO: i'll probably change this later to reflect different area types
      // and also add stages etc
      // for now let's keep it simple
      for (_ in 0...maxSpawn)
        spawnUnseenAI(info.lawType, false);
    }

// spawn unseen AI with this type somewhere in screen area
  function spawnUnseenAI(type: String, isCommon: Bool): AI
    {
      var loc = findUnseenEmptyLocation();
      if (loc.x < 0)
        {
          trace('Area.spawnUnseenAI(): no free spot for another ' +
            type + ', please report');
          return null;
        }

      // special logic for "civilian" type
      if (type == 'civilian' &&
          (typeID == AREA_CITY_LOW ||
           typeID == AREA_CITY_MEDIUM))
        {
          var crimeChance = (typeID == AREA_CITY_LOW ? 30 : 10);
          if (highCrime)
            crimeChance += 30;
          if (Std.random(100) < crimeChance)
            {
              // pick specific type
              var roll = Std.random(100);
              if (roll < 20) // 20%
                type = 'prostitute';
              else if (roll < 50) // 30%
                type = 'thug';
              else type = 'bum'; // 50%
            }
        }

      // spot is empty and invisible to player, spawn ai
      var ai = spawnAI(type, loc.x, loc.y);
      ai.isCommon = isCommon;
      return ai;
    }

// spawn AI (both from command-line and internally)
  public static var aiTypes = [
    'agent', 'blackops', 'bum (hobo)', 'civilian (civ)',
    'choir of discord (choir)', 'dog', 'firmus', 'mordax',
    'officer', 'police (cop)', 'prostitute (pro)', 'soldier',
    'security (sec)', 'scientist (sci)', 'team',
    'thug',
  ];

// built-in AI types plus any mod-registered ones (console spawn hint list)
  public static function allAITypes(): Array<String>
    {
      return aiTypes.concat(
        [for (k in mods.ModContentRegistry.aiTypes.keys()) k]);
    }
  public function spawnAI(type: String, x: Int, y: Int, ?doAddAI:Bool = true): AI
    {
      var ai = game.createAI(type, x, y);
      // add chat clues
      game.player.chat.initClues(ai);
      if (doAddAI)
        addAI(ai);
      return ai;
    }


// get visible rectangle for this area
  public function getVisibleRect(): { x1: Int, y1: Int, x2: Int, y2: Int }
    {
      var rect = {
        x1: game.scene.cameraTileX1 - 1,
        y1: game.scene.cameraTileY1 - 1,
        x2: game.scene.cameraTileX2 + 2,
        y2: game.scene.cameraTileY2 + 2
      };

      if (rect.x1 < 0)
        rect.x1 = 0;
      if (rect.y1 < 0)
        rect.y1 = 0;
      if (rect.x2 > width)
        rect.x2 = width;
      if (rect.y2 > height)
        rect.y2 = height;

      return rect;
    }


// get the region AI spawn into, and whose walkable cells size the AI budget: the player's view,
// clipped to the inside of a military base's fence
  public function getSpawnRect(): { x1: Int, y1: Int, x2: Int, y2: Int }
    {
      return insideBase(getViewRect());
    }

// get the player's on-screen region.
// a 3D area's ground footprint is fixed by its camera preset (fov is constant, only aspect moves) -
// so the 2D canvas rect it used to use is wrong there: it grows with pixel count while the player's
// actual viewport does not, which diluted AI over up to 3.6x the ground on a 4k screen. keyed on the
// area KIND and NOT view3d.running, because enter() spawns its arrival burst before the scene is built
  public function getViewRect(): { x1: Int, y1: Int, x2: Int, y2: Int }
    {
      // every 3D kind brings its own preset: the tunnels look near straight down and cover far less
      // ground than a street, so they must not be sized off the city camera
      var cam:render.RenderConfig.CameraOffsets = switch (info.type)
        {
          case 'city': render.RenderConfig.CAMERA;
          case 'sewers', 'habitat': render.RenderConfig.CAMERA_SEWER;
          // the wilderness renders in 3D too and was missing from this list, so it took the 2D canvas
          // rect — the exact dilution the header describes, on the largest grid in the game. it has
          // been latent rather than live: AREA_GROUND declares commonAI 0, so the turn spawner never
          // runs out there and nothing reads the rect yet. it will the moment that number moves
          case 'wilderness': render.RenderConfig.CAMERA_WILD;
          // unlike the wilderness above, this one is LIVE the day it lands: a facility declares
          // commonAI 5, so the turn spawner runs here and reads the rect every turn
          case 'facility': render.RenderConfig.CAMERA_FACILITY;
          // a base is drawn by the facility renderer under the facility's camera
          case 'militaryBase': render.RenderConfig.CAMERA_FACILITY;
          // and so are the corp floor (render.corp.CorpArea) and the underground lab
          // (render.lab.LabArea). missing here, the corp took the 2D canvas rect: commonAI 10,
          // diluted by the screen's pixel count
          case 'corp', 'undergroundLab', 'library': render.RenderConfig.CAMERA_FACILITY;
          default: null;
        };
      if (cam == null)
        return getVisibleRect();

      // square of the same area as the camera footprint, centered on the player. a square (not a
      // disc) keeps the existing rect plumbing, and the camera orbits +-30 degrees anyway, so an
      // orientation-independent region is what we want
      var cells = render.CameraRig.maxFootprintCells(
        game.scene.canvas.width / game.scene.canvas.height, cam);
      var r = Math.round((Math.sqrt(cells) - 1) / 2);
      var rect = {
        x1: game.playerArea.x - r,
        y1: game.playerArea.y - r,
        x2: game.playerArea.x + r + 1,
        y2: game.playerArea.y + r + 1,
      };
      if (rect.x1 < 0)
        rect.x1 = 0;
      if (rect.y1 < 0)
        rect.y1 = 0;
      if (rect.x2 > width)
        rect.x2 = width;
      if (rect.y2 > height)
        rect.y2 = height;
      return rect;
    }

// a military base's soldiers spawn INSIDE the fence, so the spawn rect is clipped to it: the margin
// is where the player comes and goes unseen. with the player out of sight of the fence the clip is
// empty and the whole of the inside is used instead, which is still out of their view. any other
// area's rect is handed back as it is
  function insideBase(rect: { x1: Int, y1: Int, x2: Int, y2: Int }): { x1: Int, y1: Int, x2: Int, y2: Int }
    {
      var f = baseFence();
      if (f == null)
        return rect;
      // the inside, in the rect's own convention: x2/y2 exclusive
      var r = {
        x1: Std.int(Math.max(rect.x1, f.x1 + 1)),
        y1: Std.int(Math.max(rect.y1, f.y1 + 1)),
        x2: Std.int(Math.min(rect.x2, f.x2)),
        y2: Std.int(Math.min(rect.y2, f.y2)),
      };
      if (r.x1 >= r.x2 ||
          r.y1 >= r.y2)
        return {
          x1: f.x1 + 1,
          y1: f.y1 + 1,
          x2: f.x2,
          y2: f.y2,
        };
      return r;
    }

// recount the walkable cells in the spawn region (the AI budget input) and refresh the cached view
// rect. called on every visibility update and once in enter() before the arrival burst
  public function updateSpawnCells()
    {
      viewRect = getViewRect();
      var rect = insideBase(viewRect);
      spawnCells = 0;
      for (y in rect.y1...rect.y2)
        for (x in rect.x1...rect.x2)
          if (isWalkable(x, y))
            spawnCells++;
    }

// checks if this x,y is on screen (the 3D camera footprint, see getViewRect)
  public inline function inVisibleRect(x: Int, y: Int): Bool
    {
      return (x >= viewRect.x1 &&
        y >= viewRect.y1 &&
        x < viewRect.x2 &&
        y < viewRect.y2);
    }


// check AI visibility
  public inline function updateVisibility()
    {
      visRev++;
      updateSpawnCells();
      // NOTE: only used for "player noticed" check now
      if (game.player.state == PLR_STATE_HOST)
        for (ai in _ai)
          {
            var v = isVisible(game.playerArea.x,
              game.playerArea.y, ai.x, ai.y);
            // noticed by player for the first time
            if (!ai.wasNoticed && v &&
                inVisibleRect(ai.x, ai.y))
              {
                ai.wasNoticed = true;
                ai.onNotice();
              }
          }
      // redraw: on area change GameScene.draw builds the 3D view, otherwise it releases the
      // windows held for the 3D reveal
      game.scene.draw();
    }

// get random direction to a near empty space
// returns index of Const.dirx[], Const.diry[]
  public function getRandomDirection(x: Int, y: Int): Int
    {
      // form a temp list of walkable dirs
      var tmp = [];
      for (i in 0...Const.dirx.length)
        {
          var nx = x + Const.dirx[i];
          var ny = y + Const.diry[i];
          var ok =
            (isWalkable(nx, ny) &&
             !hasAI(nx, ny) &&
             !(game.playerArea.x == nx && game.playerArea.y == ny));
          if (ok)
            tmp.push(i);
        }

      // nowhere to go, return
      if (tmp.length == 0)
        {
          trace('ai at (' + x + ',' + y + '): no dirs');
          return -1;
        }

      return tmp[Std.random(tmp.length)];
    }

// get all AIs in radius from that x,y
// los - must have los to that location
  public function getAIinRadius(x: Int, y: Int, dist: Int, los: Bool): List<AI>
    {
      var tmp = new List<AI>();
      for (ai in _ai)
        if (Const.distanceSquared(x, y, ai.x, ai.y) <= dist * dist &&
            (!los || isVisible(ai.x, ai.y, x, y)))
          tmp.add(ai);
      return tmp;
    }

// get all AIs with a given type excluding player host
  public function getAIWithType(t: String): List<AI>
    {
      var tmp = new List<AI>();
      for (ai in _ai)
        {
          if (ai.type != t)
            continue;
          if (game.player.state == PLR_STATE_HOST &&
              game.player.host == ai)
            continue;
          tmp.add(ai);
        }
      return tmp;
    }

// get all AI
  public inline function getAllAI(): List<AI>
    { return _ai; }

// get all objects in radius from that x,y
// los - must have los to that location
  public function getObjectsInRadius(x: Int, y: Int, dist: Int, los: Bool): List<AreaObject>
    {
      var tmp = new List<AreaObject>();

      for (o in _objects)
        if (Const.distanceSquared(x, y, o.x, o.y) <= dist * dist &&
            (!los || isVisible(o.x, o.y, x, y)))
          tmp.add(o);

      return tmp;
    }

// get objects iterator
  public function getObjects(): Iterator<AreaObject>
    {
      return _objects.iterator();
    }

// get path from x1, y1 -> x2, y2
// the START is deliberately NOT required to be walkable, only the destination. an actor can legally
// stand on a tile it could not walk onto: a habitat organ grown under the parasite, an object that
// became solid while somebody stood there, a save loaded after such a change (recalcAllTiles
// re-derives walkability from the objects, under whoever is standing on them). while that check was
// here every one of those left the actor unable to path ANYWHERE — mouse click-to-move dead for the
// player, and ai.AI.moveToGoal / DefaultLogic / CommandLogic / CustosLogic / RivalBaseOrganAttackLogic
// all silently pathless for an AI. walking OFF such a tile is fine and always was; aPath.Node tests
// each NEIGHBOUR it expands, so the start cell's own state never mattered to the search
  public function getPath(x1: Int, y1: Int, x2: Int, y2: Int): Array<aPath.Node>
    {
      if (!isWalkable(x2, y2) || (x1 == x2 && y1 == y2))
        return null;

      try {
        var p = _pathEngine.getPath(x1, y1, x2, y2);
//      trace('path generation time: ' + Std.int((Sys.time() - t) * 1000.0) + ' ms');
        return p;
      }
      catch (e: Dynamic)
        {
          trace(haxe.CallStack.toString(haxe.CallStack.exceptionStack()));
        }
      return null;
    }

// does this area have any AI?
  public inline function hasAnyAI(): Bool
    {
      return (game.player.state == PLR_STATE_HOST ? _ai.length > 1 : _ai.length > 0);
    }

// DEBUG: show all objects
  public inline function debugShowObjects()
    {
      for (o in _objects)
        trace(o);
    }


  public function toString(): String
    {
      return '[' + id + '] (' + x + ',' + y + '): ' + typeID + ' alertness:' + alertness;
    }


// ========================== SETTERS ====================================

  function get_parent(): AreaGame
    {
      if (parentID < 0)
        return null;
      else return game.world.get(0).get(parentID);
    }

  function get_alertness()
    { return _alertness; }

  function set_alertness(v: Float)
    {
      var mod = v - _alertness;
      // some areas raise alertness faster or slower
      if (game.isInited)
        {
          mod *= info.alertnessMod;
          v = _alertness + mod;
        }
      // save alertness changes for later use
      alertnessMod += v - _alertness;
      _alertness = Const.clampFloat(v, 0, 100.0);

      if (game.isInited)
        {
          if (mod >= 1)
            game.infoChange('Area alertness', mod, _alertness);

          // chance of bleeding into group priority
          if (mod >= 1 && v > 25 && Std.random(100) < v)
            game.group.raisePriority(1);
        }

      return _alertness;
    }

 // check if this area is a mission area
 public function isMissionArea(): Bool
   {
     return game.cults[0].ordeals.isMissionArea(this);
   }

 // get area mission
 public function getAreaMission(): cult.Mission
   {
     return game.cults[0].ordeals.getAreaMission(this);
   }

// is this AI a target of this area's mission? derived, so it holds across a load and ends with the
// mission
  public function isMissionTarget(ai: AI): Bool
    {
      var m = getAreaMission();
      return (m != null && m.isTarget(ai));
    }

// check if the player can leave this area
  public function canLeave(): Bool
    {
      // block leaving mission areas, unless the mission allows it
      if (isMissionArea() &&
          !getAreaMission().canLeave())
        {
          game.actionFailed(T('You cannot leave until you complete the mission.'));
          return false;
        }

      // scenario-specific checks
      if (!game.goals.leaveAreaPre())
        return false;

      return true;
    }
}
