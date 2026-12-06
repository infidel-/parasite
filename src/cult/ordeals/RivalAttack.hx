// attack a revealed rival cult base
package cult.ordeals;

import l10n.Loc;
import cult.Cult;
import cult.Ordeal;
import cult.missions.RivalBase;
import _PlayerAction;

class RivalAttack extends Ordeal
{
  public var rivalCultID: Int;

  public function new(g: game.Game, rivalCultID: Int)
    {
      super(g);
      init();
      this.rivalCultID = rivalCultID;
      initPost(false);
      var rival = game.getRivalCultByID(rivalCultID);
      missions.push(new RivalBase(game, rivalCultID,
        rival.rivalBaseAreaID));
    }

// init ordeal fields
  public override function init()
    {
      super.init();
      name = N('Raze the False Altar');
      type = ORDEAL_COMMUNAL;
      actions = 0;
      rivalCultID = -1;
      note = N('Destroy the false altar and kill its defenders.');
    }

// get custom name for display
  public override function customName(): String
    {
      var rival = game.getRivalCultByID(rivalCultID);
      if (rival != null)
        return Loc.tr(name) + ' (' + rival.customName() + ')';
      return Loc.tr(name);
    }

// adds attack actions for fully revealed rivals
  public static function initiateAction(cult: Cult, actions: Array<_PlayerAction>)
    {
      for (rival in cult.game.getRivalCults(true))
        {
          if (rival.rivalRevealedLevel < 3 ||
              rival.rivalBaseAreaID < 0)
            continue;
          actions.push({
            id: 'rivalAttack',
            type: ACTION_CULT,
            name: T('Raze {cult}', { cult: Loc.tr(rival.name) }),
            energy: 0,
            obj: { rivalCultID: rival.id }
          });
        }
    }

// the raid is won: the false altar lies in ruins
  override function onSuccess()
    {
      game.message({
        title: T('The False Altar Razed'),
        text: T('The false altar lies in ruins, its candles out and its heretics dead or scattered. The haeresis is broken, and its spoils go to the Sanctum.'),
        img: 'event/rival_altar_destroyed',
      });
    }
}
