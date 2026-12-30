// the map of the terminal version: the area around the player, or the region, one letter a cell.
// an area is black until seen (AreaGame.seen remembers it while the player is there). the rest follows the 3D
// view: a loose object or an AI only where the player sees it (render.Actors.update), and the region's marks by
// RegionView's own rules

package tty;

import ai.AI;
import const.WorldConst;
import game.AreaGame;
import game.Game;
import game.RegionGame;
import js.html.Element;
import l10n.Loc;
import map.Highway;
import map.Terrain;
import objects.AreaObject;
import render.facility.FacilityModel;
import tty.DomText;

// how a map cell looks: its letter and colours
typedef _Look = {
  ch: String,
  fg: Int,
  bg: Int,
}

class MapView
{
  var game: Game;
  var fx: Fx;
  // the cells drawn last: the map cell in the top-left corner, for the mouse
  public var left: Int;
  public var top: Int;
  // the area's cells in view right now, 1 for each, and what they were worked out for
  var lit: Array<Array<Int>>;
  var litArea: AreaGame;
  var litKey: String;
  // the map element a cell answers to: the game's canvas, which takes the mouse in the 3D version too
  var canvas: Element;
  // the area's grass
  var turf: _Look;
  // the rows and columns the people outside a corporate tower walk along, none in any other area
  var lanes: Array<{ at: Int, isRow: Bool }>;
  // the region's open country by column and row, and the region it was worked out for
  var land: Array<Array<_Look>>;
  var landRegion: RegionGame;

  // the four sides of a cell: up, down, left, right
  static var SIDEX = [ 0, 0, -1, 1 ];
  static var SIDEY = [ -1, 1, 0, 0 ];
  // how long a line of speech stays: it covers much of a text map, so it doesn't wait for the turns to pass
  static inline var SPEECH_MS = 800;
  // how far a free parasite senses hatches, vents and the like through walls
  static inline var SENSE = 10;
  // how bright a cell is: remembered, in view
  static var LIGHT = [ 0.45, 1.0 ];
  // the people outside a tower: how many, and the tiles they walk in a second, half as many again or as few (the 3D
  // view's speed, render.corp.CorpStyle)
  static inline var CROWD = 40;
  static inline var CROWD_SPEED = 0.7;
  static inline var CROWD_FG = 0x5A5E68;
  // blood on the ground by its type (Const.bloodIcon)
  static var BLOOD = [
    'red' => { fg: 0xD84848, bg: 0x5A1212 },
    'black' => { fg: 0x9070A8, bg: 0x2A1436 },
    'acid' => { fg: 0xA8E048, bg: 0x34500C },
    'slime' => { fg: 0x80D0A0, bg: 0x1E4A34 },
  ];
  // plain ground: a remembered one is still lighter than the black of a cell never seen
  static inline var FLOOR = 0x1A1C22;
  static inline var BLOCKED = 0x9AA0AE;
  static var GLASS = { fg: 0x6FB0D0, bg: 0x1D2C36 };
  static var THICKET: _Look = { ch: 'T', fg: 0x7CC468, bg: 0x24421D };
  static inline var STEEL = 0xA4AEBA;
  // the player in a host that cannot move, and the host's effects in the side panel
  public static inline var HELD = 0xE0D24A;
  static inline var BOARDS = 0xB08A58;

  // object type -> glyph and colour; one not listed (a mod's) is a white ?
  static var OBJECTS = [
    'body' => { ch: '%', fg: 0xC05050 },
    'book' => { ch: '?', fg: 0xE8D8A0 },
    'burning_barrel' => { ch: '^', fg: 0xFF9030 },
    'base_organ' => { ch: '&', fg: 0xFD97FF },
    'rival_base_organ' => { ch: '&', fg: 0xFF5B45 },
    'habitat' => { ch: '&', fg: 0xC9A8EF },
    'clone_vat' => { ch: 'O', fg: 0x60E0A0 },
    'choirOfDiscord' => { ch: '&', fg: 0xFF5B45 },
    'decoration' => { ch: '', fg: 0 },
    'decorationExt' => { ch: '', fg: 0 },
    'document' => { ch: '?', fg: 0xE8D8A0 },
    'paper' => { ch: '?', fg: 0xE8D8A0 },
    'pickup' => { ch: '!', fg: 0x8EEE43 },
    'dumpster' => { ch: '=', fg: 0x60A060 },
    'elevator' => { ch: '>', fg: 0xFFFFFF },
    'stairs' => { ch: '>', fg: 0xFFFFFF },
    'sewer_hatch' => { ch: '>', fg: 0xFFFFFF },
    'sewer_exit' => { ch: '<', fg: 0xFFFFFF },
    'habitat_exit' => { ch: '<', fg: 0xFFFFFF },
    'floor_drain' => { ch: 'o', fg: 0x8090A0 },
    'vent' => { ch: 'o', fg: 0x8090A0 },
    'event_object' => { ch: '*', fg: 0xF7AF46 },
    'summoning_portal' => { ch: '*', fg: 0xFD97FF },
    'gunCabinet' => { ch: '=', fg: 0xE8C24A },
    'locker' => { ch: '=', fg: 0x8CA5B9 },
    'safe' => { ch: '=', fg: 0xE8C24A },
  ];

  // AI type -> letter: capitals carry weapons as a rule. one not listed shows the first letter of its type
  static var AIS = [
    'civilian' => 'c',
    'bum' => 'b',
    'prostitute' => 'w',
    'corpo' => 'e',
    'scientist' => 's',
    'librarian' => 'l',
    'dog' => 'd',
    'thug' => 'T',
    'police' => 'P',
    'security' => 'G',
    'soldier' => 'S',
    'officer' => 'O',
    'agent' => 'A',
    'blackops' => 'B',
    'smiler' => 'Y',
    'firmus' => 'F',
    'choirOfDiscord' => 'C',
  ];

  // badge glyph key (AI.getBadges) -> the letter's colour: the first one listed wins
  static var MARKS = [
    { key: 'alerted', fg: 0xFF5B45 },
    { key: 'calling', fg: 0xFF5B45 },
    { key: 'search', fg: 0xFF9A3C },
    { key: 'missiontarget', fg: 0xFD97FF },
    { key: 'npc', fg: 0xF7AF46 },
    { key: 'cultist', fg: 0xFD97FF },
    { key: 'cultistx', fg: 0xA0A0A0 },
    { key: 'alert3', fg: 0xFFB43C },
    { key: 'alert2', fg: 0xFFE03C },
    { key: 'alert1', fg: 0xFFF3A0 },
  ];

  // region area type -> glyph and colour
  static var AREAS: Map<String, _Look> = [
    'AREA_CITY_LOW' => { ch: 'n', fg: 0x7C8698, bg: 0x15171C },
    'AREA_CITY_MEDIUM' => { ch: 'N', fg: 0xA5AFC2, bg: 0x1C1F27 },
    'AREA_CITY_HIGH' => { ch: '#', fg: 0xD5DDEB, bg: 0x262A35 },
    'AREA_MILITARY_BASE' => { ch: 'B', fg: 0x8FA075, bg: 0x1C2214 },
    'AREA_FACILITY' => { ch: 'F', fg: 0xDCBC7C, bg: 0x29220F },
    'AREA_UNDERGROUND_LAB' => { ch: 'U', fg: 0xDCBC7C, bg: 0x29220F },
    'AREA_CORP' => { ch: 'C', fg: 0x6F98C0, bg: 0x101C28 },
    'AREA_LIBRARY' => { ch: 'L', fg: 0xB88A6A, bg: 0x251A12 },
  ];

  // the open country of the region by its terrain, and the grass of the areas there
  static var WILDS: Map<_TerrainBand, _Look> = [
    TERRAIN_FOREST => { ch: 'T', fg: 0x4FA046, bg: 0x0B1C0B },
    TERRAIN_PLAINS => { ch: '.', fg: 0x8C9450, bg: 0x17180C },
    TERRAIN_MOUNTAIN => { ch: '^', fg: 0xA8A096, bg: 0x25211D },
  ];
  static var TURF: Map<_TerrainBand, _Look> = [
    TERRAIN_FOREST => { ch: '"', fg: 0x3F6B35, bg: 0x0D150B },
    TERRAIN_PLAINS => { ch: '"', fg: 0x707A3A, bg: 0x15160B },
    TERRAIN_MOUNTAIN => { ch: '"', fg: 0x7A766C, bg: 0x1B1917 },
  ];
  static inline var HIGHWAY = 0xE0C070;

  public function new(g: Game, f: Fx)
    {
      game = g;
      fx = f;
      canvas = cast js.Browser.document.getElementById('canvas');
      left = 0;
      top = 0;
    }

// draw the map into a box of terminal cells
  public function draw(w: Int, h: Int): Array<_Line>
    {
      var isArea = (game.location == LOCATION_AREA);
      var px = (isArea ? game.playerArea.x : game.playerRegion.x);
      var py = (isArea ? game.playerArea.y : game.playerRegion.y);
      left = scroll(px, w, (isArea ? game.area.width : game.region.width));
      top = scroll(py, h, (isArea ? game.area.height : game.region.height));
      mark();
      var out = [ for (_ in 0...h) DomText.pad([], w, canvas) ];
      if (isArea)
        drawArea(out, w, h);
      else drawRegion(out, w, h);
      return out;
    }

// work out what is in view of the area and remember it. runs after every key too: several steps can fit between
// two frames
  public function mark()
    {
      if (game.location != LOCATION_AREA)
        return;
      var area = game.area;
      var px = game.playerArea.x;
      var py = game.playerArea.y;
      var isLOS = game.player.vars.losEnabled;
      var key = [ px, py, area.visRev, (isLOS ? 1 : 0), (game.player.state == PLR_STATE_HOST ? 1 : 0) ].join(',');
      if (area == litArea &&
          key == litKey &&
          area.seen != null)
        return;
      if (area != litArea ||
          area.seen == null)
        {
          lanes = getLanes(area);
          // a park is kept, the wilds look like their tile of the region
          turf = (area.typeID == AREA_GROUND || area.typeID == AREA_MILITARY_BASE ?
            TURF[Terrain.bandAtArea(game.region.mapSeed, area.x, area.y)] : TURF[TERRAIN_FOREST]);
        }
      litArea = area;
      litKey = key;
      lit = [ for (_ in 0...area.width) [ for (_ in 0...area.height) 0 ] ];
      if (area.seen == null)
        area.seen = [ for (_ in 0...area.width) [ for (_ in 0...area.height) 0 ] ];
      function light(x: Int, y: Int)
        {
          lit[x][y] = 1;
          area.seen[x][y] = 1;
        }
      var isHost = (game.player.state == PLR_STATE_HOST);
      for (y in 0...area.height)
        for (x in 0...area.width)
          {
            // a free parasite feels people through walls (PlayerArea.sees), but not the ground
            if (!sees(x, y) ||
                (isLOS && !area.isVisible(px, py, x, y)))
              continue;
            light(x, y);
            if (!area.canSeeThrough(x, y))
              continue;
            // the walls and windows round a cell in view: the sight lines alone leave holes in them
            for (ny in y - 1...y + 2)
              for (nx in x - 1...x + 2)
                if (area.getCellType(nx, ny) >= 0 &&
                    !(area.isWalkable(nx, ny) && area.canSeeThrough(nx, ny)) &&
                    (isHost || sees(nx, ny)))
                  light(nx, ny);
          }
    }

// first cell shown: the player in the middle, held at the map's edges, a map smaller than the box centred
  static function scroll(at: Int, size: Int, max: Int): Int
    {
      if (max <= size)
        return -((size - max) >> 1);
      var v = at - (size >> 1);
      return (v < 0 ? 0 : v > max - size ? max - size : v);
    }

// the terminal cell of a map cell, null when it is off the box
  inline function at(out: Array<_Line>, x: Int, y: Int): _Cell
    {
      return (out[y - top] != null ? out[y - top][x - left] : null);
    }

// write a cell; -1 keeps a colour
  function set(out: Array<_Line>, x: Int, y: Int, ch: String, fg: Int, bg = -1, bold = false)
    {
      var c = at(out, x, y);
      if (c == null)
        return;
      c.ch = ch;
      c.fg = fg;
      if (bg >= 0)
        c.bg = bg;
      c.bold = bold;
    }

// paint a cell's ground only
  function tint(out: Array<_Line>, x: Int, y: Int, bg: Int)
    {
      var c = at(out, x, y);
      if (c != null)
        c.bg = bg;
    }

// can the player see the cell?
  inline function sees(x: Int, y: Int): Bool
    {
      return (!game.player.vars.losEnabled ||
        game.playerArea.sees(x, y));
    }

// the area: ground, path, objects, AIs, the player, then the marks over them
  function drawArea(out: Array<_Line>, w: Int, h: Int)
    {
      var area = game.area;
      for (y in top...top + h)
        for (x in left...left + w)
          {
            if (area.getCellType(x, y) < 0 ||
                area.seen[x][y] == 0)
              continue;
            var t = getTile(area, x, y);
            var k = LIGHT[lit[x][y]];
            // a remembered road still stands out of the black
            set(out, x, y, t.ch, Css.dim(t.fg, k), Css.dim(t.bg, (k + 1) / 2));
          }
      drawCrowd(out);

      if (game.playerArea.path != null)
        for (n in game.playerArea.path)
          if (area.seen[n.x][n.y] > 0)
            set(out, n.x, n.y, '.', 0xC9A8EF, -1, true);

      // the lower of two objects in a cell is the one listed first
      for (o in area.getObjects())
        {
          if (!isObjectShown(o))
            continue;
          var g = getObject(o);
          if (g.ch != '')
            set(out, o.x, o.y, g.ch, Css.dim(g.fg, (isObjectInView(o) ? 1 : LIGHT[0])), -1, true);
        }

      for (ai in area.getAllAI())
        if (ai != game.player.host &&
            sees(ai.x, ai.y))
          set(out, ai.x, ai.y, getAI(ai), getAIColor(ai), -1, true);

      var isHost = (game.player.state == PLR_STATE_HOST);
      var isHeld = (isHost &&
        (game.player.host.effects.has(EFFECT_PARALYSIS) ||
         game.player.host.effects.has(EFFECT_SLEEP)));
      set(out, game.playerArea.x, game.playerArea.y, '@', (isHeld ? HELD : isHost ? 0xFFFFFF : 0x74E088), 0x5B2F8A, true);
      drawTargets(out);
      drawForma(out);
      fx.paint(function(x, y) return at(out, x, y), function(x, y) return (lit[x] != null && lit[x][y] > 0));

      // what they say, over their heads
      for (ai in area.getAllAI())
        if (ai.entity != null &&
            ai.entity.text != null &&
            haxe.Timer.stamp() - ai.entity.textTS < SPEECH_MS / 1000 &&
            sees(ai.x, ai.y))
          drawSpeech(out, ai.x, ai.y, ai.entity.text);
    }

// is the cell the air outside a corporate tower? its floor is high up
  static function isAir(area: AreaGame, x: Int, y: Int): Bool
    {
      return (area.typeID == AREA_CORP &&
        [ Const.TILE_ROAD_UNWALKABLE, Const.TILE_WALKWAY_UNWALKABLE, Const.TILE_ALLEY_UNWALKABLE ]
          .indexOf(area.getCellType(x, y)) >= 0);
    }

// the rows and columns of the map that pass a tower by, for the people outside
  static function getLanes(area: AreaGame): Array<{ at: Int, isRow: Bool }>
    {
      var ret = [];
      for (y in 0...area.height)
        if ([ for (x in 0...area.width) isAir(area, x, y) ].indexOf(false) < 0)
          ret.push({ at: y, isRow: true });
      for (x in 0...area.width)
        if ([ for (y in 0...area.height) isAir(area, x, y) ].indexOf(false) < 0)
          ret.push({ at: x, isRow: false });
      return ret;
    }

// the people in the street outside a tower, seen through its windows: only for show, as render.corp.CorpCrowd's are.
// where each one is comes from its number and the clock, so nothing is kept and no turn has to pass
  function drawCrowd(out: Array<_Line>)
    {
      if (lanes.length == 0)
        return;
      for (i in 0...CROWD)
        {
          var h = FacilityModel.mix((i + 1) * 374761393);
          var lane = lanes[h % lanes.length];
          var len = (lane.isRow ? game.area.width : game.area.height);
          var speed = CROWD_SPEED * (0.5 + (h >>> 9) % 1000 / 1000);
          var at = Std.int(((h >>> 19) % 1000 / 1000 * len + haxe.Timer.stamp() * speed) % len);
          if ((h >>> 7) & 1 == 1)
            at = len - 1 - at;
          var x = (lane.isRow ? at : lane.at);
          var y = (lane.isRow ? lane.at : at);
          if (lit[x][y] > 0)
            set(out, x, y, 'c', CROWD_FG);
        }
    }

// what the letters mean, for the help
  public function legend(w: Int): Array<_Line>
    {
      var line: _Line = [];
      function add(ch: String, fg: Int, name: String, bg = -1)
        {
          DomText.put(line, ch, fg, bg, true, null);
          // held together by a no-break space
          DomText.put(line, '\u00A0' + StringTools.replace(name, ' ', '\u00A0') + '  ', 0x91949B, -1, false, null);
        }
      add('@', 0xFFFFFF, T('you'));
      if (game.location == LOCATION_REGION)
        {
          // tr: map legend, after a letter or a symbol: a kind of country on the region map
          add('T', WILDS[TERRAIN_FOREST].fg, T('forest'));
          // tr: map legend, after a letter or a symbol: a kind of country on the region map
          add('^', WILDS[TERRAIN_MOUNTAIN].fg, T('mountains'));
          // tr: map legend, after a letter or a symbol: a kind of country on the region map, open grassland
          add('.', WILDS[TERRAIN_PLAINS].fg, T('plains'));
          // tr: map legend, after a line: the big road across the region map
          add('─', HIGHWAY, T('the highway'));
          for (id => a in AREAS)
            add(a.ch, a.fg, Loc.tr(WorldConst.getAreaInfo(id).name));
          add('H', 0xC9A8EF, Loc.tr(WorldConst.getAreaInfo(AREA_HABITAT).name));
          return DomText.wrap(line, w);
        }
      // tr: map legend, after the letter G: armed people are drawn as capital letters
      add('G', 0xD0D4DC, T('a guard: capitals are armed'));
      // tr: map legend, after a letter: a person on the map
      add('c', 0xD0D4DC, T('a civilian'));
      // tr: map legend, after a yellow letter: a person who is getting suspicious
      add('c', 0xFFE03C, T('wary'));
      // tr: map legend, after a red letter: a person who knows about the player
      add('c', 0xFF5B45, T('alerted'));
      // tr: map legend, after a pink letter: a member of the player's cult
      add('c', 0xFD97FF, T('a cultist'));
      // tr: map legend, after the symbol +
      add('+', 0xD8A050, T('a door'));
      // tr: map legend, after a comma: a thing on the ground that nobody can walk over, a wreck or a bench
      add(',', BLOCKED, T('an obstacle'));
      // tr: map legend, after a line: a window in a wall
      add('-', GLASS.fg, T('a window'), GLASS.bg);
      // tr: map legend, after a line: a fence
      add('─', STEEL, T('a fence'));
      // tr: map legend, after a letter on a lit background: thick trees, big rocks, walls. Nobody sees through them
      add('T', THICKET.fg, T('lit background: blocks the view'), THICKET.bg);
      // tr: map legend, after the symbol >: an exit from the area, stairs or a hatch
      add('>', 0xFFFFFF, T('a way out'));
      // tr: map legend, after the symbol !: a thing lying on the ground
      add('!', 0x8EEE43, T('an item'));
      // tr: map legend, after the symbol %: a dead body, a corpse
      add('%', 0xC05050, T('a body'));
      // tr: map legend, after the symbol &: an organ the parasite has grown in its habitat
      add('&', 0xFD97FF, T('an organ'));
      return DomText.wrap(line, w);
    }

// is an object shown? one that stays where it is (a door, stairs) also when only remembered
  function isObjectShown(o: AreaObject): Bool
    {
      return (isObjectInView(o) ||
        (o.isStatic && game.area.seen[o.x][o.y] > 0));
    }

// does the player see or sense an object right now? the 3D view's rule, but the senses reach only so far: its camera
// shows no more than what is near
  function isObjectInView(o: AreaObject): Bool
    {
      return (sees(o.x, o.y) ||
        (game.player.state != PLR_STATE_HOST &&
         o.sensable() &&
         game.playerArea.distanceSquared(o.x, o.y) <= SENSE * SENSE));
    }

// a line of speech over a cell, cut at the map's edge
  function drawSpeech(out: Array<_Line>, x: Int, y: Int, text: String)
    {
      var line = out[y - top - 1];
      if (line == null)
        return;
      var cells: _Line = [];
      DomText.put(cells, ~/<[^>]+>/g.replace(text, ''), 0x101010, 0xD8D8D8, false, canvas);
      var at = x - left - (cells.length >> 1);
      at = (at + cells.length > line.length ? line.length - cells.length : at);
      if (at < 0)
        at = 0;
      for (n in 0...cells.length)
        if (at + n < line.length)
          line[at + n] = cells[n];
    }

// a cell without what lies on it: its tile, and a comma for ground nobody can walk
  function getTile(area: AreaGame, x: Int, y: Int): _Look
    {
      if (isAir(area, x, y))
        return { ch: ' ', fg: 0, bg: 0x0A1018 };
      var t = getGround(area, x, y);
      var isFree = area.isWalkable(x, y);
      if (!isFree &&
          ' .:"'.indexOf(t.ch) >= 0)
        t = { ch: ',', fg: BLOCKED, bg: t.bg };
      var blood = getBlood(area, x, y);
      return (blood == null ? t : {
        ch: t.ch,
        fg: (isFree ? blood.fg : t.fg),
        bg: blood.bg,
      });
    }

// the last blood spilled on a cell, null for none: AreaGame.addSplat's decorations
  static function getBlood(area: AreaGame, x: Int, y: Int): { fg: Int, bg: Int }
    {
      var tile = area.getTiles()[x][y];
      if (tile == null)
        return null;
      var ret = null;
      for (d in tile.decoration)
        if (d.tag == 'SPLAT')
          ret = BLOOD[ d.icon.row == Const.ROW_SPACESHIP1 ? 'acid' : d.icon.row == Const.ROW_SPACESHIP2 ? 'slime' :
            d.icon.col >= Const.BLACK_BLOOD_LARGE ? 'black' : 'red' ];
      return ret;
    }

// the tile of a cell: by what it lets through, the way the minimap sorts it, with the outdoors told apart.
// a solid background means it blocks sight
  function getGround(area: AreaGame, x: Int, y: Int): _Look
    {
      var tileset = area.getTileset();
      var tile = area.getCells()[x][y];
      if (tile == Const.TILE_ROAD ||
          tile == Const.TILE_ROAD_UNWALKABLE)
        return { ch: ' ', fg: 0, bg: 0x262A33 };
      if (tile == Const.TILE_CROSSWALKV ||
          tile == Const.TILE_CROSSWALKH)
        return { ch: ':', fg: 0x8A8F9A, bg: 0x262A33 };
      if (tile == Const.TILE_GRASS ||
          tile == Const.TILE_GRASS_UNWALKABLE)
        return turf;
      if (tile == Const.TILE_BUSH)
        return { ch: '%', fg: 0x4F8A42, bg: turf.bg };
      if (tile >= Const.TILE_TREE1 &&
          tile < Const.TILE_BUSH)
        return { ch: 'T', fg: 0x5FA04F, bg: turf.bg };
      if (tile == Const.TILE_TREE_CLUSTER)
        return THICKET;
      if (tile == Const.TILE_ROCK)
        return { ch: '^', fg: 0x8A8A86, bg: turf.bg };
      if (tile == Const.TILE_ROCK_LARGE)
        return { ch: '^', fg: 0xB4B4AE, bg: 0x3A3A36 };
      var pane = getPane(area, x, y);
      if (pane != '')
        return { ch: pane, fg: GLASS.fg, bg: GLASS.bg };
      if (isFence(area, x, y))
        return {
          ch: (tile == Const.TILE_MIL_FENCE_TORN ? '.' : getFence(area, x, y)),
          fg: (tile == Const.TILE_CITY_FENCE_WOOD ? BOARDS : STEEL),
          bg: (tile == Const.TILE_CITY_FENCE_WOOD ? 0x33271A : FLOOR),
        };
      if (tile == Const.TILE_ALLEY_UNWALKABLE ||
          tile == Const.TILE_WALKWAY_UNWALKABLE ||
          tileset.isWalkable(tile))
        return { ch: '.', fg: 0x5A6070, bg: FLOOR };
      // blocks the way but not the eye: furniture, a counter
      if (tileset.canSeeThrough(tile))
        return { ch: '=', fg: 0x8A7A60, bg: 0x16130D };
      return { ch: '#', fg: 0x5A6070, bg: 0x2A2D37 };
    }

// is the cell masonry: nobody walks it or sees through it?
  static function isWall(area: AreaGame, x: Int, y: Int): Bool
    {
      var tile = area.getCellType(x, y);
      return (tile >= 0 &&
        !area.getTileset().isWalkable(tile) &&
        !area.getTileset().canSeeThrough(tile));
    }

// a window from above: a line along its wall, '' for any other tile
  static function getPane(area: AreaGame, x: Int, y: Int): String
    {
      var tile = area.getCells()[x][y];
      // a set of windows: a single pane, three tiles of one across, three of one down
      for (first in [ Const.TILE_WINDOW1, Const.TILE_CORP_WINDOW1, Const.TILE_CORP_INNER_WINDOW1 ])
        {
          var n = tile - first;
          if (n > 0 && n < 7)
            return (n < 4 ? '-' : '|');
          if (n == 0 || tile == Const.TILE_WINDOW_HIGH)
            return (isWall(area, x, y - 1) && isWall(area, x, y + 1) ? '|' : '-');
        }
      return '';
    }

// is there a fence on the cell?
  static function isFence(area: AreaGame, x: Int, y: Int): Bool
    {
      var tile = area.getCellType(x, y);
      return (tile == Const.TILE_CITY_FENCE_CHAIN ||
        tile == Const.TILE_CITY_FENCE_WOOD ||
        tile == Const.TILE_MIL_FENCE ||
        tile == Const.TILE_MIL_FENCE_TORN);
    }

// a fence from above: a line on to the fence beside it, or between the walls a lone panel stands in
  static function getFence(area: AreaGame, x: Int, y: Int): String
    {
      var sides = [ for (n in 0...4) isFence(area, x + SIDEX[n], y + SIDEY[n]) ];
      if (sides.indexOf(true) < 0)
        sides = [ for (n in 0...4) isWall(area, x + SIDEX[n], y + SIDEY[n]) ];
      return getLine(sides[0], sides[1], sides[2], sides[3]);
    }

// the line that runs to these sides of a cell
  static function getLine(up: Bool, down: Bool, left: Bool, right: Bool): String
    {
      if (up != down &&
          left != right)
        return (up ? (left ? '┘' : '└') : (left ? '┐' : '┌'));
      return ((up || down) && !(left && right) ? '│' : '─');
    }

// an object's glyph and colour
  function getObject(o: AreaObject): { ch: String, fg: Int }
    {
      if (o.type == 'door')
        {
          var d: objects.Door = cast o;
          return {
            ch: (d.isOpen ? '/' : '+'),
            fg: (d.isLocked && !d.isOpen ? 0xFF5B45 : 0xD8A050),
          };
        }
      return OBJECTS.get(o.type) ?? { ch: '?', fg: 0xFFFFFF };
    }

// an AI's letter
  function getAI(ai: AI): String
    {
      return AIS.get(ai.type) ?? ai.type.charAt(0);
    }

// an AI's colour: its most pressing badge
  function getAIColor(ai: AI): Int
    {
      var badges = ai.getBadges();
      for (m in MARKS)
        for (b in badges)
          if (b.svg == m.key)
            return m.fg;
      return 0xD0D4DC;
    }

// the picked target, and the one being cycled
  function drawTargets(out: Array<_Line>)
    {
      var tg = game.ui.hud.targeting;
      var isPicking = (game.ui.hud.state == HUD_TARGETING);
      for (ai in game.area.getAllAI())
        if (isPicking && tg.isTargetingAI(ai))
          tint(out, ai.x, ai.y, 0xA03020);
        else if (tg.isTargetedAI(ai) && sees(ai.x, ai.y))
          tint(out, ai.x, ai.y, 0x5A1A14);
      for (o in game.area.getObjects())
        if (isPicking && tg.isTargetingObject(o))
          tint(out, o.x, o.y, 0xA03020);
        else if (tg.isTargetedObject(o) && sees(o.x, o.y))
          tint(out, o.x, o.y, 0x5A1A14);
    }

// base building: the cells the picked organ would take, green when it can grow there
  function drawForma(out: Array<_Line>)
    {
      if (game.ui.hud.state != HUD_BASE_BUILDING ||
          game.cults[0].base == null)
        return;
      var forma = game.ui.hud.forma;
      var bg = (forma.verdict().reason == '' ? 0x1F6A34 : 0x7A2018);
      var cells = forma.anchorCells();
      if (cells != null)
        for (c in cells)
          tint(out, c.x, c.y, bg);
      tint(out, game.cults[0].base.cursorX, game.cults[0].base.cursorY, bg);
    }

// a region's open country: its terrain with the highway over it, both from the map's seed
  function getLand(region: RegionGame): Array<Array<_Look>>
    {
      var roads = Highway.regionLines(region);
      return [ for (x in 0...region.width)
        [ for (y in 0...region.height)
          {
            var t = WILDS[Terrain.bandAtArea(region.mapSeed, x, y)];
            var road = Highway.atArea(region, x, y, roads);
            (road == null ? t : { ch: (road.horizontal ? '─' : '│'), fg: HIGHWAY, bg: t.bg });
          }
        ]
      ];
    }

// the region: known areas by type, unknown ones dark, each with its most pressing mark
  function drawRegion(out: Array<_Line>, w: Int, h: Int)
    {
      var view = game.scene.region;
      if (game.region != landRegion)
        {
          landRegion = game.region;
          land = getLand(landRegion);
        }
      for (y in top...top + h)
        for (x in left...left + w)
          {
            var a = game.region.getXY(x, y);
            if (a == null)
              continue;
            var isKnown = view.isKnown(a);
            var t = (a.typeID == AREA_GROUND ? land[x][y] : AREAS.get(a.typeID) ?? { ch: '?', fg: 0xFFFFFF, bg: 0 });
            if (isKnown)
              set(out, x, y, t.ch, (a.highCrime ? 0xD97A86 : t.fg), t.bg);
            // the 3D version's map darkens an unexplored tile, but its terrain shows and so does that a town is there
            else if (a.typeID == AREA_GROUND)
              set(out, x, y, t.ch, Css.dim(t.fg, 0.65), Css.dim(t.bg, 0.65));
            else set(out, x, y, ':', 0x4A4E5A, 0x08090C);
            var m = @:privateAccess getMark(view, a, isKnown);
            if (m != null)
              set(out, x, y, m.ch, m.fg, -1, true);
            // the alertness lies under the mark
            if (isKnown && a.alertness > 0)
              tint(out, x, y, (a.alertness > 75 ? 0x6A1A12 : a.alertness > 50 ? 0x5A3A10 : 0x3E3A12));
          }
      var path = @:privateAccess view.path;
      if (path != null)
        for (p in path)
          set(out, p.x, p.y, '.', 0xC9A8EF, -1, true);
      set(out, game.playerRegion.x, game.playerRegion.y, '@', 0xFFFFFF, 0x5B2F8A, true);
    }

// the top mark on a region tile, null for none: RegionView's own icon rules, in its drawing order
  @:access(RegionView)
  function getMark(view: RegionView, a: AreaGame, isKnown: Bool): { ch: String, fg: Int }
    {
      if (view.getTargetIcon(a) != null)
        return { ch: 'X', fg: 0xFF5B45 };
      if (isKnown)
        {
          if (view.getShipIcon(a) != null)
            return { ch: 'S', fg: 0x92B9FF };
          if (view.drawAreaCultMission(a) != null)
            return { ch: '!', fg: 0xFD97FF };
          var hab = view.drawAreaHabitat(a);
          if (hab != null)
            return { ch: 'H', fg: (hab.col == Const.FRAME_HABITAT_AMBUSHED ? 0xFF5B45 : 0xC9A8EF) };
        }
      if (view.getNPCIcon(a) != null)
        return { ch: '?', fg: 0xF7AF46 };
      var ev = view.getEventIcon(a);
      if (ev != null)
        return { ch: '*', fg: (ev.col == Const.FRAME_EVENT_UNKNOWN ? 0xF7AF46 : 0x74E088) };
      return null;
    }

// what is known about a map cell, as the 3D view's hover tooltip says it; '' for nothing. the region's own
// tooltip is part of the HUD
  public function getInfo(x: Int, y: Int): String
    {
      if (game.location != LOCATION_AREA)
        return '';
      var tip = game.ui.hud.areaTooltip;
      var ai = game.area.getAI(x, y);
      if (ai != null &&
          ai != game.player.host &&
          sees(x, y))
        return tip.getTooltipText(ai);
      var buf = new StringBuf();
      for (o in game.area.getObjectsAt(x, y))
        if (isObjectShown(o) &&
            getObject(o).ch != '')
          buf.add(tip.getObjectText(o));
      return buf.toString();
    }
}
