// event definition for the Uterus Susurro drill combat upgrade
package cult.events.upgrade;

import game.Game;
import cult.Cult;
import cult.EventHelper.*;
import cult.effects.*;
import Const;
import Const.d100;
import Icon;
import _CultEvent;

class UterusSusurroDrill
{
// builds the Uterus Susurro drill event descriptor
  public static function create(): _CultEvent
    {
      return {
        type: TYPE_OCCASIO,
        title: T('Uterus Susurro Drill'),
        text: T('Rain-battered med hangar sits sealed behind blackout screens as the newly sworn squad leader sinks into a Uterus Susurro pod. Chaplain-engineers whisper fetal psalms through scrub masks while biotech interns braid fiber umbilicals along the spine. Only trusted handlers monitor the bio telemetry.'),
        choices: [
          {
            button: T('Umbil Feed'),
            text: T('Shunt donor stipends into the fighter\'s tactical muscle accounts.'),
            f: choice1
          },
          {
            button: T('Tank Hymn'),
            text: T('Sync the tank\'s resonance with urban drone interdiction grids.'),
            f: choice2
          },
          {
            button: T('Spine Code'),
            text: T('Etch neural scripture across the vertebrae to lock the new rank.'),
            f: choice3
          }
        ]
      };
    }

// handles umbil feed choice
  public static function choice1(game: Game, cult: Cult, targetID: Int): Void
    {
      if (d100() < 5)
        {
          var loss = rollMoneyPayout();
          cult.resources.dec('money', loss);
          cult.logsg(T('{cult} silent auditors pinch {money}.', {
            cult: cult,
            money: Const.col('cult-power', '-' + loss) + Icon.money,
          }));
          return;
        }
      var amount = rollMoneyPayout();
      cult.resources.money += amount;
      cult.logsg(T('{cult} umbil feed secures {money}.', {
        cult: cult,
        money: Const.col('cult-power', '+' + amount) + Icon.money,
      }));
    }

// handles tank hymn choice
  public static function choice2(game: Game, cult: Cult, targetID: Int): Void
    {
      if (d100() < 5)
        {
          var penaltyTurns = d100() < 5 ? 10 : 5;
          var setback = new IncreaseTradeCost(game, penaltyTurns);
          cult.effects.add(setback);
          cult.logsg(T('{cult} pod hymn leaks, birthing {effect}.', {
            cult: cult,
            effect: Const.col('cult-effect', setback.customName()),
          }));
          return;
        }
      var turns = d100() < 5 ? 10 : 5;
      var effect = new IncreaseIncome(game, turns);
      cult.effects.add(effect);
      cult.log(T('{cult} Uterus Susurro harmonics awaken {effect} for {turns, plural, one{# turn} other{# turns}}.', {
        cult: cult,
        effect: Const.col('cult-effect', effect.customName()),
        turns: turns,
      }));
    }

// handles spine code choice
  public static function choice3(game: Game, cult: Cult, targetID: Int): Void
    {
      if (d100() < 5)
        {
          var ai = cult.getMemberByID(targetID);
          if (ai != null &&
              ai.addTrait(TRAIT_DRUG_ADDICT))
            ai.log(T('{ai:The} slips into stim reliance after corrupted spinal script, breath fogging {ai, select, m{his} f{her} other{its}} visor.', { ai: ai }));
          return;
        }
      var granted = addTrait(cult, targetID, 'mind', true);
      if (granted == null)
        {
          cult.logsg(T('{cult} spine code stutters without sealing a fresh insight.', { cult: cult }));
          return;
        }
      var ai = cult.getMemberByID(targetID);
      if (ai != null)
        ai.log(T('{ai:The} embraces the {trait} trait threading along {ai, select, m{his} f{her} other{its}} upgraded nerves.', {
          ai: ai,
          trait: granted.name,
        }));
    }
}
