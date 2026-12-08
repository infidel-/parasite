// common AI logic routines
package ai;

import l10n.Loc;

import game.Game;
import particles.Particle;
import _PlayerAction;
import __Math;

class CommonLogic
{
  public static var game: Game;

// runs post-hit weapon hook
  static function logicAttackPost(attacker: Attacker, target: AttackTarget)
    {
      // a custos or a bare-handed AI wields no items.Weapon: it has no post-hit hook
      if (attacker.weaponInfo == null ||
          attacker.ai == null ||
          !Std.isOfType(attacker.weaponInfo, items.Weapon))
        return;
      var weaponItem: items.Weapon = cast attacker.weaponInfo;
      weaponItem.logicAttackPost(attacker.ai, target, attacker.isPlayer);
    }

// handles first-turn raw smash use for melee AI
  public static function useRawSmash(attacker: Attacker,
      weapon: WeaponInfo): Bool
    {
      if (!attacker.canUseAttackAbilities())
        return false;
      var ai = attacker.ai;
      if (ai.state != AI_STATE_ALERT ||
          ai.stateTime != 1)
        return false;
      if (weapon.isRanged ||
          weapon.type != WEAPON_MELEE)
        return false;
      if (!ai.inventory.has('rawSmash') ||
          ai.effects.has(EFFECT_SMASH))
        return false;

      var item = ai.inventory.get('rawSmash');
      if (item == null)
        return false;

      var action: _PlayerAction = {
        id: 'use.' + item.id,
        type: ACTION_INVENTORY,
        name: T('Inject {item}', { item: item }),
        item: item,
        who: ai
      };
      var handled = item.info.action('use', action);
      return (handled == true);
    }

// handles ingrained ability use before normal attack flow
  public static function useAttackAbilities(attacker: Attacker,
      target: AttackTarget): Bool
    {
      if (!attacker.canUseAttackAbilities())
        return false;
      if (target.type == TARGET_OBJECT)
        return false;
      for (ability in attacker.ai.abilities)
        if (ability.logicAttack(attacker.ai, target))
          return true;
      return false;
    }

// returns debug label for attack damage rolls
  static function getTargetDebugName(target: AttackTarget): String
    {
      switch (target.type)
        {
          case TARGET_AI:
            return 'AI';
          case TARGET_OBJECT:
            return 'object';
          case TARGET_PLAYER:
            return 'player';
        }
    }

// mod weapons (trust boundary: every text* field is optional): a 1.0 mod declares verb1/verb2
// ('rip'/'rips') instead of the templates, a newer one may set only some of them; each missing
// template gets an English sentence built from the verbs ('hit'/'hits' without them), once (the
// weapon info object is shared)
  static function legacyWeaponText(weapon: WeaponInfo)
    {
      var v1 = (weapon.verb1 != null ? weapon.verb1 : 'hit');
      var v2 = (weapon.verb2 != null ? weapon.verb2 : 'hits');
      if (weapon.textMiss == null)
        weapon.textMiss = '{attacker:The} tries to ' + v1 + ' {target:the}, but misses.';
      if (weapon.textMissYou == null)
        weapon.textMissYou = '{attacker:The} tries to ' + v1 + ' you, but misses.';
      if (weapon.textHit == null)
        weapon.textHit = '{attacker:The} ' + v2 + ' {target:the} for {damage} damage.';
      if (weapon.textHitYou == null)
        weapon.textHitYou = '{attacker:The} ' + v2 + ' you for {damage} damage.';
      if (weapon.textStun == null)
        weapon.textStun = '{attacker:The} ' + v2 + ' {target:the} for {rounds, plural, one{# round} other{# rounds}}.';
    }

// logic: attack target (player, ai, or object)
  public static function logicAttack(attacker: Attacker, target: AttackTarget)
    {
      if (attacker.ai != null)
        attacker.ai.traceAI('CommonLogic', 'logicAttack()');
      // get current weapon
      var weapon = attacker.weapon;
      legacyWeaponText(weapon);

      // ingrained abilities can consume the attack action
      if (useAttackAbilities(attacker, target))
        {
          if (attacker.ai != null)
            attacker.ai.traceAI('CommonLogic', 'attack ability handled');
          return;
        }

      // first-turn melee users consume raw smash before attacking
      if (useRawSmash(attacker, weapon))
        {
          if (attacker.ai != null)
            attacker.ai.traceAI('CommonLogic', 'raw smash handled');
          return;
        }

      // check for distance on melee
      if (!weapon.isRanged &&
          !attacker.isNear(target.x, target.y))
        {
          if (attacker.ai != null)
            attacker.ai.traceAI('CommonLogic', 'move to melee target');
          if (attacker.canMoveToTarget())
            attacker.logicMoveTo(target.x, target.y);
          return;
        }

      // check for line of sight on ranged (strict: no shooting through a solid wall corner)
      if (attacker.needsRangedLineOfSight() &&
          weapon.isRanged &&
          !attacker.seesPosition(target.x, target.y, true))
        {
          if (attacker.ai != null)
            attacker.ai.traceAI('CommonLogic', 'move for ranged line of sight');
          if (attacker.canMoveToTarget())
            attacker.logicMoveTo(target.x, target.y);
          return;
        }

      // parasite attached to human, do not shoot (blackops are fine)
      if (!attacker.isPlayer &&
          attacker.ai != null &&
          attacker.ai.isHuman &&
          target.type == TARGET_PLAYER &&
          game.player.state == PLR_STATE_ATTACHED &&
          game.playerArea.attachHost.isHuman &&
          attacker.ai.type != 'blackops')
        {
          if (Std.random(100) < 30)
            {
              attacker.log(T('{attacker:The} hesitates to attack you.', { attacker: attacker }));
              if (attacker.ai != null)
                attacker.ai.traceAI('CommonLogic', 'hesitates attached human');
              attacker.emitSound({
                text: T('Shit!'),
                kind: 'shout',
                radius: 5,
                alertness: 10
              });
              return;
            }
        }

      // propagate attacker-side combat noise
      game.managerArea.onAttackNoise(attacker, target);

      // notify target
      if (target.type == TARGET_AI)
        {
          target.ai.attacked({
            who: attacker.getAttackEventWho(),
            ai: attacker.ai,
            weapon: weapon,
          });
        }

      // weapon skill level (ai + parasite bonus)
      var rollMods = [];
      if (attacker.isPlayer)
        rollMods.push({
          name: '0.5x parasite',
          val: 0.5 * game.player.skills.getLevel(weapon.skill)
        });
      var roll = true;
      if (!attacker.alwaysHits)
        roll = __Math.skill({
          id: weapon.skill,
          level: attacker.skillLevel,
          mods: rollMods,
        });

      // +1 from passive when not assimilated, so it becomes 3
      attacker.spendAttackEnergy();
//        (ai.hasTrait(TRAIT_ASSIMILATED) ? 2 : 2);

      var targetBloodType = 'red';
      if (target.type == TARGET_AI)
        targetBloodType = target.ai.bloodType();

      // attacker turns to face what it hits (same billboard flip as a move)
      if (attacker.ai != null)
        attacker.ai.faceToward(target.x);
      // entities + blood icon for the 3D combat bridges (melee lunge / ranged shot)
      var atkE = (attacker.ai != null ? attacker.ai.entity : null);
      // target entity for the hit shake: an AI, or the player's visible body (host or parasite)
      var tgtE = target.entity();
      var bloodIc = Const.bloodIcon(targetBloodType);

      // draw attack effects
      var handledShot = false;
      if (weapon.isRanged)
        {
          if (weapon.projectile != null)
            Particle.createProjectile(weapon.projectile, game.scene,
              attacker.x, attacker.y, { x: target.x, y: target.y },
              roll, targetBloodType);
          else
            {
              // 3D gun-shot choreography; when the view cannot play it, only the impact sound is
              // left (Particle.createShot) and the blood below is written here
              handledShot = game.scene.view3d.playShot(atkE, attacker.x, attacker.y, target.x, target.y,
                  roll, weapon.spawnBlood, bloodIc.row, bloodIc.col,
                  weapon.sound.file, attacker.isPlayer);
              if (!handledShot)
                Particle.createShot(
                  weapon.sound.file, game.scene, attacker.x, attacker.y,
                  { x: target.x, y: target.y }, roll, targetBloodType);
            }
        }

      // 3D melee choreography: the attacker lunges and the hit sound fires on impact (not
      // now). blood/shake are added on a hit below. handled => the view took over the audio
      inline function melee(sound: AISound, hit: Bool): Bool
        {
          if (weapon.isRanged)
            return false;
          return game.scene.view3d.playMelee(atkE, hit ? tgtE : null,
            attacker.x, attacker.y, target.x, target.y,
            sound != null ? sound.file : null, weapon.attackEffect,
            hit && weapon.spawnBlood, bloodIc.row, bloodIc.col);
        }

      // roll skill
      if (!roll)
        {
          if (attacker.ai != null)
            attacker.ai.traceAI('CommonLogic', 'attack misses');
          var sound = (weapon.soundMiss != null ? weapon.soundMiss : weapon.sound);
          attacker.emitSound(sound, !melee(sound, false));
          attacker.log(Loc.fmt(target.type == TARGET_PLAYER ? weapon.textMissYou : weapon.textMiss, {
            attacker: attacker,
            target: target,
          }));

          if (attacker.isPlayer)
            {
              // set alerted state
              if (attacker.ai.state == AI_STATE_IDLE)
                attacker.ai.setState(AI_STATE_ALERT, REASON_DAMAGE);
            }
          return;
        }
      var handledHit = false;
      if (roll)
        {
          if (attacker.ai != null)
            attacker.ai.traceAI('CommonLogic', 'attack hits');
          handledHit = melee(weapon.sound, true);
          attacker.emitSound(weapon.sound, !handledHit);
        }

      // blood effect on hit (2D). skipped when the 3D melee handled it — the lunge's blood
      // burst writes the same SPLAT decorations on impact instead (no double splat)
      if (weapon.spawnBlood &&
          !handledHit &&
          !handledShot)
        Particle.createSplat(targetBloodType, game.scene,
          { x: target.x, y: target.y }, {
            x: attacker.x,
            y: attacker.y,
          });

      // stun damage on ai - stun the host
      // if target is parasite, works as regular damage
      // a stunproof target (custodes) shakes the stun off by its own chance
      var shrug = false;
      if (weapon.type == WEAPON_STUN &&
          target.type == TARGET_AI &&
          target.ai.stunResistChance() > 0)
        {
          var resist = target.ai.stunResistChance();
          var roll = Std.random(100);
          shrug = (roll < resist);
          game.info('Stun resist: ' + resist + '% (roll: ' + roll + ') = ' +
            (shrug ? 'success' : 'fail') + '.');
        }
      if (shrug)
        {
          attacker.log(Loc.fmt(T('{target:The} shrugs off the stun.'), {
            target: target,
          }));
          target.onDamage(0);
        }
      else if (weapon.type == WEAPON_STUN &&
          target.type == TARGET_AI)
        {
          var mods: Array<_DamageBonus> = [];

          // protective cover
          var o = target.ai.organs.get(IMP_PROT_COVER);
          if (o != null)
            mods.push({
              name: 'protective cover',
              val: - Std.int(o.params.armor)
            });

          var roll = __Math.damage({
            name: 'STUN ' + attacker.getDebugName() + '->AI',
            min: weapon.minDamage,
            max: weapon.maxDamage,
            mods: mods
          });

          var resist = __Math.opposingAttr(
            target.ai.constitution, roll, 'con/stun');
          if (resist)
            roll = Std.int(roll / 2);
          if (game.config.extendedInfo)
            game.info('stun for ' + roll + ' rounds, -' + (roll * 2) +
              ' control.');

          // lose control if attacking host
          if (target.ai.isPlayerHost())
            {
              game.player.hostControl -= roll * 2;
              attacker.log(Loc.fmt(weapon.textStun, {
                attacker: attacker,
                target: target,
                rounds: roll,
              }) + ' ' + T("You're losing control."));
              // on damage event
              game.playerArea.onDamage(0);
            }
          else attacker.log(Loc.fmt(weapon.textStun, {
            attacker: attacker,
            target: target,
            rounds: roll,
          }));

          target.ai.onEffect(new effects.Paralysis(game, roll));
          // damage event (for alert)
          target.onDamage(0);
        }

      // normal damage
      else
        {
          var mods: Array<_DamageBonus> = [];
          // all melee weapons have damage bonus
          if (!weapon.isRanged &&
              weapon.type == WEAPON_MELEE)
            mods.push({
              name: 'melee 0.5xSTR',
              min: 0,
              max: Std.int(attacker.strength / 2)
            });

          // protective cover
          if (target.type == TARGET_AI)
            {
              var o = target.ai.organs.get(IMP_PROT_COVER);
              if (o != null)
                mods.push({
                  name: 'protective cover',
                  val: - Std.int(o.params.armor)
                });

              // armor, less the share the weapon pierces (rounded in the wearer's favour)
              var clothing = target.ai.inventory.clothing.info;
              var armor = Math.ceil(clothing.armor.damage * (1 - (weapon.armorPierce == null ? 0 : weapon.armorPierce)));
              if (armor != 0)
                mods.push({
                  name: clothing.name,
                  val: - armor
                });
            }
          // effect-driven damage bonuses
          var effectMods = attacker.damageMods(weapon);
          for (mod in effectMods)
            mods.push(mod);

          var damage = __Math.damage({
            name: attacker.getDebugName() +
              '->' +
              getTargetDebugName(target),
            min: weapon.minDamage,
            max: weapon.maxDamage,
            mods: mods
          });

          attacker.log(Loc.fmt(target.type == TARGET_PLAYER ? weapon.textHitYou : weapon.textHit, {
            attacker: attacker,
            target: target,
            damage: damage,
          }));

          // on damage event
          target.onDamage(damage, attacker);
        }

      // run weapon-specific post-hit effects
      logicAttackPost(attacker, target);
    }
}
