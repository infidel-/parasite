// blood-fed effect: the Blooded Mask altar's blood arced into a defender, its blows harder while it lasts

package effects;

import game.Effect;
import game.Game;
import const.CultConst;

class BloodFed extends Effect
{
// creates blood-fed effect instance
  public function new(game: Game, points: Int)
    {
      super(game, EFFECT_BLOOD_FED, points, true);
      init();
      initPost(false);
    }

// sets effect defaults
  public override function init()
    {
      super.init();
      name = N('blood-fed');
    }

// adds flat damage to every attack while it lasts
  public override function damageMods(weapon: WeaponInfo): Array<_DamageBonus>
    {
      return [{
        name: 'blood-fed',
        val: CultConst.RIVAL_BLOOD_DAMAGE,
      }];
    }

// returns effect icon for world entity badge
  public override function icon(): _Icon
    {
      return {
        row: Const.ROW_ALERT,
        col: Const.FRAME_BLOOD_FED,
      };
    }
}
