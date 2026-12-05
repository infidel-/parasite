// sleep effect: a paralysis that a blow ends early (the Pharaonic Slumber altar's ray)

package effects;

import ai.AI;
import game.Effect;
import game.Game;

class Sleep extends Effect
{
// creates sleep effect instance
  public function new(game: Game, points: Int)
    {
      super(game, EFFECT_SLEEP, points, true);
      init();
      initPost(false);
    }

// sets effect defaults
  public override function init()
    {
      super.init();
      name = N('sleep');
    }

// returns true if effect should skip default AI turn logic
  public override function skipDefaultTurnLogic(): Bool
    {
      return true;
    }

// the player's host waking up says so
  public override function onRemove(ai: AI)
    {
      if (ai.isPlayerHost())
        game.log(T('Your host wakes up.'));
    }

// returns effect icon for world entity badge
  public override function icon(): _Icon
    {
      return {
        row: Const.ROW_ALERT,
        col: Const.FRAME_SLEEP,
      };
    }
}
