// area object wrapper for rival base organs
package objects.base;

import ai.AI;
import ai.CommonLogic;
import const.CultBaseConst;
import const.CultConst;
import effects.BloodFed;
import effects.Sleep;
import effects.Slime;
import cult.base.OrganFxKind;
import cult.base.RivalBaseOrgan;
import cult.missions.RivalBase;
import game.Game;
import objects.AreaObject;

class RivalBaseOrganObject extends AreaObject
{
  public var missionID: Int;
  public var organID: Int;
  public var basePartIndex: Int;
  public var destroyed: Bool;
  public var organType: _RivalBaseOrganType; // copied off the organ, so the 3D key outlives the mission
  public var rivalInfoID: String;            // the haeresis's info id, copied for the same reason
  public var facing: Int;                    // a ward's: the way it last shot, 0..3 = N, E, S, W
  public var eyeTimer: Int;                  // a Pharaonic Slumber altar's: turns until its eye next opens (a
                                             // Blooded Mask's: until its blood next arcs)
  public var eyeTargetID: Int;               // and the foe it opened on, firing next turn (-1 = shut)

  public function new(g: Game, vaid: Int, vx: Int, vy: Int, missionID: Int,
      organID: Int, ?basePartIndex: Int = 0)
    {
      super(g, vaid, vx, vy);
      init();
      this.missionID = missionID;
      this.organID = organID;
      this.basePartIndex = basePartIndex;
      syncOrganImage();
      initPost(false);
    }

// init rival base organ object fields
  public override function init()
    {
      super.init();
      type = 'rival_base_organ';
      name = N('false altar');
      isStatic = true;
      missionID = -1;
      organID = -1;
      basePartIndex = 0;
      destroyed = false;
      organType = null;
      rivalInfoID = null;
      facing = 2;
      eyeTimer = Const.roll(CultConst.RIVAL_SLUMBER_EVERY_MIN, CultConst.RIVAL_SLUMBER_EVERY_MAX);
      eyeTargetID = -1;
      imageName = CultBaseConst.IMAGE_NAME;
      syncOrganImage();
    }

// refresh rival organ atlas coordinates
  public function syncOrganImage()
    {
      imageName = CultBaseConst.IMAGE_NAME;
      var icon = { row: 4, col: 2 };
      var width = 2;
      var organ = getOrgan();
      if (organ != null)
        {
          destroyed = organ.destroyed;
          organType = organ.type;
          rivalInfoID = game.getRivalCultByID(getMission().rivalCultID).rivalInfoID;
          icon = organ.icon;
          if (isDestroyed())
            imageName = CultBaseConst.DESTROYED_IMAGE_NAME;
          width = organ.width;
        }
      else if (isDestroyed())
        {
          icon = CultBaseConst.sanctumDestroyedIcon;
          imageName = CultBaseConst.DESTROYED_IMAGE_NAME;
        }
      imageRow = icon.row + Std.int(basePartIndex / width);
      imageCol = icon.col + basePartIndex % width;
    }

// called after load or creation
  public override function initPost(onLoad: Bool)
    {
      syncOrganImage();
      super.initPost(onLoad);
    }

// the 3D prop key: an altar's per rival info (its other parts draw nothing), a ward's per facing, a
// snare's shared; `_broken` once destroyed, and a ward or snare `_spent` once the raid is over. read off
// the copied fields (and the raid's end), so a lair whose raid has ended (leader dead, raid won or lost)
// keeps its props and never falls back to the 2D sprite
  public override function getModelKey(): String
    {
      if (organType == null)
        return type;
      var broken = (isDestroyed() ? '_broken' : '');
      var mission = getMission();
      var dead = (broken != '' ? broken :
        (mission == null || mission.isCompleted ? '_spent' : ''));
      switch (organType)
        {
          case RIVAL_WARD:
            return 'cult_rival_ward_' + facing + dead;
          case RIVAL_TRAP:
            return 'cult_rival_trap' + dead;
          default:
        }
      if (basePartIndex != 0)
        return 'cult_rival_part';
      return 'cult_rival_' + rivalInfoID + broken;
    }

// rival base organs are known mission targets
  public override function known(): Bool
    {
      return true;
    }

// can be activated when player is next to it?
  public override function canActivateNear(): Bool
    {
      return true;
    }

// returns display name
  public override function getName(): String
    {
      var organ = getOrgan();
      if (organ == null)
        return name;
      return organ.name;
    }

// organ names are Latin proper names: translated, never an article
  public override function getLocNoun(): _LocNoun
    {
      return {
        key: getName(),
        kind: LOC_PHRASE,
        gender: 'n',
      };
    }

// returns organ name without an article
  public override function theName(): String
    {
      return getName();
    }

// returns stable key for all parts of this rival organ target
  public override function getTargetKey(): String
    {
      return type + ':' + missionID + ':' + organID;
    }

// returns top-left part as canonical rival organ target
  public override function getTargetObject(): AreaObject
    {
      if (basePartIndex == 0)
        return this;
      var area = game.region.get(areaID);
      if (area == null)
        return this;
      for (o in area.getObjects())
        {
          if (o.type != 'rival_base_organ')
            continue;
          var obj: RivalBaseOrganObject = cast o;
          if (obj.missionID == missionID &&
              obj.organID == organID &&
              obj.basePartIndex == 0)
            return obj;
        }
      return this;
    }

// returns rival organ center x coordinate for target markers
  public override function getTargetCenterX(): Float
    {
      var organ = getOrgan();
      if (organ == null)
        return x + 0.5;
      return organ.x + organ.width / 2;
    }

// returns rival organ center y coordinate for target markers
  public override function getTargetCenterY(): Float
    {
      var organ = getOrgan();
      if (organ == null)
        return y + 0.5;
      return organ.y + organ.height / 2;
    }

// update available object actions
  override function updateActionList()
    {
      // a multi-tile organ offers one attack, from its part nearest the player
      if (game.player.state != PLR_STATE_HOST ||
          !isAttackableByFriend() ||
          getAttackPartNear(game.playerArea.x, game.playerArea.y) != this)
        return;
      game.ui.hud.addAction({
        id: 'attackRivalBaseOrgan',
        type: ACTION_OBJECT,
        name: T('Attack {obj}', { obj: this }),
        energy: 0,
        obj: this
      });
    }

// handles object actions
  override function onAction(action: _PlayerAction): Bool
    {
      if (action.id != 'attackRivalBaseOrgan')
        return false;
      game.playerArea.attackObjectAction(this, true);
      return false;
    }

// damages the linked rival organ through combat; one still standing shudders as the blow lands
  public override function onDamage(damage: Int, ?attacker: AI)
    {
      var mission = getMission();
      var organ = getOrgan();
      if (mission != null &&
          organ != null)
        {
          mission.onSanctumAttacked(attacker);
          mission.damageOrgan(organ, damage);
          if (!organ.destroyed)
            game.scene.propFx({
              col: organ.x,
              row: organ.y,
              w: organ.width,
              h: organ.height,
              kind: HIT,
              held: true,
              dirX: (attacker != null ? organ.x + organ.width / 2 - attacker.x - 0.5 : 0.0),
              dirY: (attacker != null ? organ.y + organ.height / 2 - attacker.y - 0.5 : 0.0),
            });
        }
    }

// a ward shoots the nearest of the player's side down its four lines, once a turn; a Pharaonic Slumber
// altar's eye puts one to sleep every few turns, a Blooded Mask's blood feeds a defender
  public override function turn()
    {
      var organ = getOrgan();
      if (organ == null ||
          organ.destroyed)
        return;
      if (organ.type == RIVAL_SANCTUM &&
          basePartIndex == 0 &&
          rivalInfoID == CultConst.RIVAL_PHARAONIC_SLUMBER)
        slumberTurn();
      if (organ.type == RIVAL_SANCTUM &&
          basePartIndex == 0 &&
          rivalInfoID == CultConst.RIVAL_BLOODED_MASK)
        bloodTurn();
      if (organ.type != RIVAL_WARD)
        return;
      var target: AI = null;
      var best = 999;
      var shotDir = 0;
      var dirs = [ { dx: 0, dy: -1 }, { dx: 1, dy: 0 }, { dx: 0, dy: 1 }, { dx: -1, dy: 0 } ];
      for (di in 0...dirs.length)
        {
          var dir = dirs[di];
          var tx = x + dir.dx;
          var ty = y + dir.dy;
          var dist = 1;
          while (dist < best &&
              game.area.canSeeThrough(tx, ty))
            {
              var ai = game.area.getAI(tx, ty);
              if (isRivalFoe(ai))
                {
                  target = ai;
                  best = dist;
                  shotDir = di;
                  break;
                }
              tx += dir.dx;
              ty += dir.dy;
              dist++;
            }
        }
      if (target == null)
        return;
      // turn to the shot, then charge, kick and flare (the thorn leaves when the flare peaks)
      if (facing != shotDir)
        {
          facing = shotDir;
          game.scene.updateObjects3D();
        }
      game.scene.propFx({
        col: x,
        row: y,
        w: 1,
        h: 1,
        kind: FIRE,
        dirX: dirs[shotDir].dx,
        dirY: dirs[shotDir].dy,
      });
      var dmg = CultBaseConst.turretDamage(CultConst.RIVAL_DEFENSE_LEVEL);
      var weapon: WeaponInfo = {
        isRanged: true,
        skill: SKILL_ATTACK,
        minDamage: dmg.min,
        maxDamage: dmg.max,
        textMiss: T('{attacker:The} tries to shoot a thorn at {target:the}, but misses.'),
        textMissYou: T('{attacker:The} tries to shoot a thorn at you, but misses.'),
        textHit: T('{attacker:The} shoots a thorn at {target:the} for {damage} damage.'),
        textHitYou: T('{attacker:The} shoots a thorn at you for {damage} damage.'),
        type: WEAPON_KINETIC,
        projectile: 'thorn',
        canConceal: false,
        sound: {
          file: 'action-paralysis-spit',
          radius: 8,
          alertness: 12,
        },
      };
      CommonLogic.logicAttack(
        Attacker.fromObject(game, this, weapon, 100, true), {
          game: game,
          type: TARGET_AI,
          ai: target
        });
    }

// the spire eye: every few turns it opens on a foe in reach, a turn's warning, then its ray puts that
// foe to sleep (or another in reach, if that one got away; it shuts again if none is left)
  function slumberTurn()
    {
      if (eyeTargetID < 0)
        {
          eyeTimer--;
          if (eyeTimer > 0)
            return;
          var foe = slumberFoe(-1);
          if (foe == null)
            return;
          eyeTargetID = foe.id;
          game.log(foe.isPlayerHost() ?
            T('The eye on the false altar opens and turns to you.') :
            T('The eye on the false altar opens and turns to {ai:the}.', { ai: foe }));
          return;
        }
      var foe = slumberFoe(eyeTargetID);
      eyeTargetID = -1;
      eyeTimer = Const.roll(CultConst.RIVAL_SLUMBER_EVERY_MIN, CultConst.RIVAL_SLUMBER_EVERY_MAX);
      if (foe == null)
        {
          game.log(T('The eye on the false altar closes.'));
          return;
        }
      game.scene.propFx({
        col: x,
        row: y,
        w: 2,
        h: 2,
        kind: RAY,
        dirX: foe.x + 0.5 - (x + 1),
        dirY: foe.y + 0.5 - (y + 1),
      });
      game.scene.sounds.play('cult/slumber-ray', {
        x: x,
        y: y,
        always: true,
      });
      game.log(foe.isPlayerHost() ?
        T('A ray from the eye on the false altar puts your host to sleep.') :
        T('A ray from the eye on the false altar puts {ai:the} to sleep.', { ai: foe }));
      foe.onEffect(new Sleep(game, CultConst.RIVAL_SLUMBER_SLEEP));
    }

// the blood pool: every few turns blood arcs out of it into the nearest fighting defender in reach and
// sight that is not still fed, healing it and feeding its blows (waits a turn at a time for one)
  function bloodTurn()
    {
      eyeTimer--;
      if (eyeTimer > 0)
        return;
      var mission = getMission();
      if (mission == null)
        return;
      var best: AI = null;
      var bestDist = CultConst.RIVAL_BLOOD_REACH + 1.0;
      for (ai in mission.rivalBaseDefenders())
        {
          if (ai.state != AI_STATE_ALERT ||
              ai.isPlayerHost() ||
              ai.effects.has(EFFECT_BLOOD_FED))
            continue;
          // the altar tile nearest it
          var nx = Std.int(Math.max(x, Math.min(x + 1, ai.x)));
          var ny = Std.int(Math.max(y, Math.min(y + 1, ai.y)));
          var dist = Math.max(Math.abs(ai.x - nx), Math.abs(ai.y - ny));
          if (dist < bestDist &&
              game.area.isVisible(nx, ny, ai.x, ai.y))
            {
              best = ai;
              bestDist = dist;
            }
        }
      if (best == null)
        return;
      eyeTimer = Const.roll(CultConst.RIVAL_BLOOD_EVERY_MIN, CultConst.RIVAL_BLOOD_EVERY_MAX);
      game.scene.propFx({
        col: x,
        row: y,
        w: 2,
        h: 2,
        kind: BLOOD,
        dirX: best.x + 0.5 - (x + 1),
        dirY: best.y + 0.5 - (y + 1),
      });
      game.scene.sounds.play('cult/blood-arc', {
        x: x,
        y: y,
        always: true,
      });
      game.log(T('Blood arcs out of the false altar and tears into {ai:the}, knitting the wounds shut as it feeds.', { ai: best }));
      best.health = Std.int(Math.min(best.maxHealth, best.health + CultConst.RIVAL_BLOOD_HEAL));
      best.onEffect(new BloodFed(game, CultConst.RIVAL_BLOOD_TURNS));
    }

// a foe awake, in reach of the 2x2 altar and in its sight: the one with `id` if it still is, else a
// random other (null if there is none)
  function slumberFoe(id: Int): AI
    {
      var foes = [];
      for (ai in game.area.getAllAI())
        {
          if (!isRivalFoe(ai) ||
              ai.effects.has(EFFECT_SLEEP))
            continue;
          // the altar tile nearest it
          var nx = Std.int(Math.max(x, Math.min(x + 1, ai.x)));
          var ny = Std.int(Math.max(y, Math.min(y + 1, ai.y)));
          if (Math.max(Math.abs(ai.x - nx), Math.abs(ai.y - ny)) > CultConst.RIVAL_SLUMBER_REACH ||
              !game.area.isVisible(nx, ny, ai.x, ai.y))
            continue;
          if (ai.id == id)
            return ai;
          foes.push(ai);
        }
      return (foes.length == 0 ? null : foes[Std.random(foes.length)]);
    }

// a snare slimes the player's side stepping on it and wears down
  public override function frob(isPlayer: Bool, ai: AI): Int
    {
      var organ = getOrgan();
      if (organ != null &&
          !organ.destroyed &&
          organ.type == RIVAL_TRAP &&
          isRivalFoe(ai))
        {
          ai.onEffect(new Slime(game, CultBaseConst.trapSlime(CultConst.RIVAL_DEFENSE_LEVEL)));
          onDamage(1, ai);
        }
      return 1;
    }

// returns whether an AI is on the player's side: a player cultist, a custos or the host
  function isRivalFoe(ai: AI): Bool
    {
      return (
        ai != null &&
        ai.state != AI_STATE_DEAD &&
        ai.state != AI_STATE_PRESERVED &&
        (ai.isPlayerCultist() ||
         ai.isCustos ||
         ai.isPlayerHost())
      );
    }

// can actors walk through this object tile? (a snare can be crossed)
  public override function isWalkable(): Bool
    {
      var organ = getOrgan();
      return (organ != null &&
        organ.type == RIVAL_TRAP);
    }

// can this object be attacked by player-side actors?
  public override function isAttackableByFriend(): Bool
    {
      var organ = getOrgan();
      return organ != null && !isDestroyed();
    }

// returns whether the object has been destroyed
  function isDestroyed(): Bool
    {
      if (destroyed)
        return true;
      var organ = getOrgan();
      return organ != null && organ.destroyed;
    }

// returns linked rival organ record
  public function getOrgan(): RivalBaseOrgan
    {
      var mission = getMission();
      if (mission == null)
        return null;
      return mission.getOrgan(organID);
    }

// returns an attackable part of this organ near a tile
  public function getAttackPartNear(x: Int, y: Int): RivalBaseOrganObject
    {
      var area = game.region.get(areaID);
      if (area == null)
        return null;
      var best: RivalBaseOrganObject = null;
      var bestDist = 999999;
      for (o in area.getObjects())
        {
          if (o.type != 'rival_base_organ')
            continue;
          var obj: RivalBaseOrganObject = cast o;
          if (obj.missionID != missionID ||
              obj.organID != organID ||
              !obj.isAttackableByFriend() ||
              Math.abs(obj.x - x) > 1 ||
              Math.abs(obj.y - y) > 1)
            continue;
          var dist = Const.distanceSquared(x, y, obj.x, obj.y);
          if (best == null ||
              dist < bestDist)
            {
              best = obj;
              bestDist = dist;
            }
        }
      return best;
    }

// returns linked rival base mission
  function getMission(): RivalBase
    {
      if (game == null ||
          game.cults.length == 0 ||
          game.cults[0].ordeals == null)
        return null;
      var mission = game.cults[0].ordeals.getMissionByID(missionID);
      if (mission == null ||
          !Std.isOfType(mission, RivalBase))
        return null;
      return cast mission;
    }
}
