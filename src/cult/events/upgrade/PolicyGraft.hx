// event definition for the policy graft political upgrade
package cult.events.upgrade;

import game.Game;
import cult.Cult;
import cult.EventHelper.*;
import cult.effects.*;
import Const.d100;

class PolicyGraft
{
// builds the policy graft event descriptor
  public static function create(): _CultEvent
    {
      return {
        type: TYPE_OCCASIO,
        title: T('Policy Graft'),
        text: T('In a think-tank archive, the newly appointed policy director kneels before grafted neural tissue that encodes legislative models. Policy simulations pulse through dendritic networks, each synapse firing proposed amendments into neural pathways. Analysts press palms to the brain-membrane, reading policy outcomes through synaptic discharge. Outside academics never access the true models, but trusted neurons calculate the hidden agenda.'),
        choices: [
          {
            button: T('Neural Model'),
            text: T('Model policy through neurons.'),
            f: choice1
          },
          {
            button: T('Graft Insight'),
            text: T('Graft analyst into brain-web.'),
            f: choice2
          },
          {
            button: T('Mind Archive'),
            text: T('Seal director into neural vault.'),
            f: choice3
          }
        ]
      };
    }

// handles neural model choice
  public static function choice1(game: Game, cult: Cult, targetID: Int): Void
    {
      // 5% setback check
      if (d100() < 5)
        {
          var failTurns = d100() < 5 ? 10 : 5;
          var drain = new LoseResource(game, failTurns, 'political');
          cult.effects.add(drain);
          cult.logsg(T('{cult} model error leaks into {effect}.', {
            cult: cult,
            effect: Const.col('cult-effect', drain.customName()),
          }));
          return;
        }
      var amount = rollResourcePayout();
      cult.resources.inc('political', amount);
      cult.logsg(T('{cult} neural model computes {n, plural, one{+# political resource} other{+# political resources}}.', {
        cult: cult,
        n: amount,
      }));
    }

// handles graft insight choice
  public static function choice2(game: Game, cult: Cult, targetID: Int): Void
    {
      // 5% setback check
      if (d100() < 5)
        {
          var aiNeg = cult.getMemberByID(targetID);
          if (aiNeg != null &&
              aiNeg.addTrait(TRAIT_DUMB))
            aiNeg.log(T('The graft overload gives {ai:the} the dumb flaw.', { ai: aiNeg }));
          return;
        }
      var granted = addTrait(cult, targetID, 'mind', true);
      if (granted == null)
        cult.logsg(T('{cult} graft insight fails to sharpen mind.', { cult: cult }));
    }

// handles mind archive choice
  public static function choice3(game: Game, cult: Cult, targetID: Int): Void
    {
      // 5% setback check
      if (d100() < 5)
        {
          var penaltyTurns = d100() < 5 ? 10 : 5;
          var setback = new DecreasePower(game, penaltyTurns, 'political');
          cult.effects.add(setback);
          cult.logsg(T('{cult} archive decay erodes into {effect}.', {
            cult: cult,
            effect: Const.col('cult-effect', setback.customName()),
          }));
          return;
        }
      var turns = d100() < 5 ? 10 : 5;
      var effect = new IncreasePower(game, turns, 'political');
      cult.effects.add(effect);
      cult.log(T('{cult} neural archive sparks {effect} for {turns, plural, one{# turn} other{# turns}}.', {
        cult: cult,
        effect: Const.col('cult-effect', effect.customName()),
        turns: turns,
      }));
    }
}
