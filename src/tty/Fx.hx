// the terminal version's effects: what the 3D view plays as choreography, played as map cells that light up, fly
// and fade. stands in for that view (GameScene.view3d), which never runs here. every play* still answers false, as
// the stopped view does: its callers then make the sounds and write the blood down themselves

package tty;

import abilities.ChoirSilentScream;
import entities.Entity;
import game.AreaGame;
import game.Game;
import render.RenderConfig;
import tty.DomText;

// one cell of an effect
typedef _FxCell = {
  x: Int,
  y: Int,
  // when it shows and for how long, in BASE_MS
  at: Float,
  len: Float,
  // the letter and its colour; without one the cell keeps its own
  ?ch: String,
  ?fg: Int,
  // the light on the cell, which fades out
  ?bg: Int,
  // the one a damage number belongs to: it shows while its owner's cell is in view
  ?owner: Entity,
  // when it was added (haxe.Timer.stamp) and where, set by add
  ?ts: Float,
  ?area: AreaGame,
}

class Fx extends render.View
{
  var cells: Array<_FxCell>;

  // projectile -> its colour
  static var SPITS = [
    'acidSpit' => 0x9CFF3C,
    'slimeSpit' => 0x70D8A0,
    'paralysisSpit' => 0xB080FF,
    'blood' => 0xE03030,
  ];

  public function new(g: Game)
    {
      super(g);
      cells = [];
    }

// is an effect going on? drops the spent ones and those of an area left
  public function isActive(): Bool
    {
      cells = cells.filter(function(c) return (c.area == game.area && getAge(c) < c.at + c.len));
      return (cells.length > 0);
    }

// draw what shows now; getCell gives the terminal's cell of a map cell, null for one out of view
  public function paint(getCell: Int -> Int -> _Cell, isInView: Int -> Int -> Bool)
    {
      if (!isActive())
        return;
      for (c in cells)
        {
          var t = (getAge(c) - c.at) / c.len;
          var isShown = (c.owner != null ? isInView(c.owner.mx, c.owner.my) : isInView(c.x, c.y));
          var cell = (t >= 0 && isShown ? getCell(c.x, c.y) : null);
          if (cell == null)
            continue;
          if (c.ch != null)
            {
              cell.ch = c.ch;
              cell.fg = c.fg;
              cell.bold = true;
            }
          if (c.bg != null)
            {
              // the light over the ground, going out at the end
              var k = 1 - t * t;
              cell.bg = Css.dim((cell.bg < 0 ? @:privateAccess Tty.BG : cell.bg), 1 - k) + Css.dim(c.bg, k);
            }
        }
    }

// how long ago an effect's cell was added, in BASE_MS
  static function getAge(c: _FxCell): Float
    {
      return (haxe.Timer.stamp() - c.ts) * 1000 / RenderConfig.BASE_MS;
    }

// add a cell of an effect that starts now
  function add(c: _FxCell)
    {
      c.ts = haxe.Timer.stamp();
      c.area = game.area;
      cells.push(c);
    }

// light a cell up
  function glow(x: Int, y: Int, bg: Int, at: Float, len: Float)
    {
      add({
        x: x,
        y: y,
        at: at,
        len: len,
        bg: bg,
      });
    }

// a letter on every cell between two points, one after another over a time
  function fly(sx: Int, sy: Int, tx: Int, ty: Int, look: { ch: String, fg: Int }, time: Float, len: Float)
    {
      var n = Std.int(Math.max(Math.abs(tx - sx), Math.abs(ty - sy)));
      for (i in 1...n)
        add({
          x: Math.round(sx + (tx - sx) * i / n),
          y: Math.round(sy + (ty - sy) * i / n),
          at: time * (i - 1) / n,
          len: len,
          ch: look.ch,
          fg: look.fg,
        });
    }

// go over the open cells round a point with their distance to it
  function disc(x: Int, y: Int, range: Int, f: Int -> Int -> Float -> Void)
    {
      for (dy in -range...range + 1)
        for (dx in -range...range + 1)
          {
            var dist = Math.sqrt(dx * dx + dy * dy);
            if (dist < range + 0.5 &&
                game.area.canSeeThrough(x + dx, y + dy))
              f(x + dx, y + dy, dist);
          }
    }

// a blow: the one hit flashes red, a miss is a faint flicker
  public override function playMelee(atkE: Entity, tgtE: Entity,
      atkCol: Int, atkRow: Int, tgtCol: Int, tgtRow: Int,
      soundFile: String, attackEffect: String, spawnBlood: Bool, bloodRow: Int, bloodFirstCol: Int): Bool
    {
      if (tgtE != null)
        glow(tgtCol, tgtRow, 0xD83020, 0, 2.5);
      else glow(tgtCol, tgtRow, 0x6A6050, 0, 1.5);
      return false;
    }

// a shot: a line of light to where it lands
  public override function playShot(atkE: Entity, sx: Int, sy: Int, tx: Int, ty: Int,
      hit: Bool, spawnBlood: Bool, bloodRow: Int, bloodCol: Int, soundKind: String, byPlayer: Bool): Bool
    {
      fly(sx, sy, tx, ty, { ch: '·', fg: 0xFFE08A }, 1, 1);
      add({
        x: tx,
        y: ty,
        at: 0.8,
        len: (hit ? 2.5 : 1.5),
        ch: '*',
        fg: (hit ? 0xFFFFFF : 0xB0A080),
        bg: (hit ? 0xD83020 : 0x4A4030),
      });
      return false;
    }

// spit, a needle, a thorn: it flies, and leaves its colour where it hits
  public override function playProjectile(type: String, sx: Int, sy: Int, tx: Int, ty: Int,
      hit: Bool, bloodType: String): Bool
    {
      var fg = SPITS.get(type);
      fly(sx, sy, tx, ty, (fg != null ? { ch: 'o', fg: fg } : { ch: '*', fg: 0xE0E0E0 }), 2, 0.6);
      glow(tx, ty, Css.dim(fg ?? 0xE0E0E0, (hit ? 0.8 : 0.35)), 2, (hit ? 3 : 1.5));
      return false;
    }

// thrown money: notes come down all over the place
  public override function playMoney(x: Int, y: Int, range: Int): Bool
    {
      disc(x, y, range, function(cx, cy, dist) {
        if (dist == 0 ||
            Math.random() > 0.6)
          return;
        add({
          x: cx,
          y: cy,
          at: dist * 0.4 + Math.random(),
          len: 3 + Math.random() * 3,
          ch: '$',
          fg: 0xB4E070,
        });
      });
      return false;
    }

// a cloud of gas from an organ
  public override function playGas(kind: String, x: Int, y: Int, range: Int): Bool
    {
      disc(x, y, range, function(cx, cy, dist) {
        glow(cx, cy, (kind == 'panic' ? 0x7A2020 : 0x24408A), dist * 0.4, 5 + Math.random() * 6);
      });
      return false;
    }

// the choir's silent scream: a ring that runs outwards
  public override function playScream(x: Int, y: Int): Bool
    {
      disc(x, y, ChoirSilentScream.RADIUS, function(cx, cy, dist) {
        glow(cx, cy, 0x9A58D0, dist * 0.8, 1.6);
      });
      return false;
    }

// somebody dies: the cell burns red a while longer
  public override function playDeathFade(e: Entity)
    {
      glow(e.mx, e.my, 0xF01818, 0, 5);
    }

// the damage in figures beside the one who took it; a new number takes the place of the last
  public override function playDamage(e: Entity, amount: Int, isPlayer: Bool)
    {
      cells = cells.filter(function(c) return (c.owner != e));
      var text = '-' + amount;
      // on the left where the map ends
      var x = (e.mx + text.length < game.area.width ? e.mx + 1 : e.mx - text.length);
      for (i in 0...text.length)
        add({
          x: x + i,
          y: e.my,
          at: 0,
          len: 5,
          ch: text.charAt(i),
          fg: (isPlayer ? 0xFF5B45 : 0xFFC060),
          owner: e,
        });
    }
}
