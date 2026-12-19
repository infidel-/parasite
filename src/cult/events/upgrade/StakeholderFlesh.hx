// event definition for the stakeholder flesh corporate upgrade
package cult.events.upgrade;

import game.Game;
import cult.Cult;
import cult.EventHelper.*;
import cult.effects.*;
import Const.d100;

class StakeholderFlesh
{
// builds the stakeholder flesh event descriptor
  public static function create(): _CultEvent
    {
      return {
        type: TYPE_OCCASIO,
        title: T('Stakeholder Flesh'),
        text: T('Conference room leather bleeds as the newly promoted director kneels before a stakeholder table of living flesh. The surface pulses with buried capillaries. Around the slab, other stakeholders press palms to the membrane, feeling dividends whisper through arterial channels. The outside investors never hear the true returns, but trusted flesh carries the stakeholder flow.'),
        choices: [
          {
            button: T('Proxy Rally'),
            text: T('Call a midnight proxy vote, pumping adrenal dividends through the boardroom membrane.'),
            f: choice1
          },
          {
            button: T('Flesh Run'),
            text: T('Run the flesh dividends through a shell subsidiary before the quarterly audit.'),
            f: choice2
          },
          {
            button: T('Stake Dark'),
            text: T('Seclude the promoted director with the stakeholder handlers to graft a silent controlling stake into their mind.'),
            f: choice3
          }
        ]
      };
    }

// handles the proxy rally choice outcome
  public static function choice1(game: Game, cult: Cult, targetID: Int): Void
    {
      // 5% setback check
      if (d100() < 5)
        {
          var penaltyTurns = d100() < 5 ? 10 : 5;
          var setback = new DecreasePower(game, penaltyTurns, 'corporate');
          cult.effects.add(setback);
          cult.logsg(T('{cult} proxy vote splits the table, bleeding into {effect}.', {
            cult: cult,
            effect: Const.col('cult-effect', setback.customName()),
          }));
          return;
        }
      var turns = d100() < 5 ? 10 : 5;
      var effect = new IncreasePower(game, turns, 'corporate');
      cult.effects.add(effect);
      cult.logsg(T('{cult} proxy vote carries, rallying {effect} for {turns, plural, one{# turn} other{# turns}}.', {
        cult: cult,
        effect: Const.col('cult-effect', effect.customName()),
        turns: turns,
      }));
    }

// handles the flesh run choice outcome
  public static function choice2(game: Game, cult: Cult, targetID: Int): Void
    {
      // 5% setback check
      if (d100() < 5)
        {
          var penalty = rollMoneyPayout();
          cult.resources.dec('money', penalty);
          cult.logsg(T('The quarterly audit catches the shell subsidiary: {cult} loses {money}.', {
            cult: cult,
            money: Const.col('cult-power', '-' + penalty) + Icon.money,
          }));
          return;
        }
      var amount = rollMoneyPayout();
      cult.resources.money += amount;
      cult.logsg(T('{cult} flesh dividends clear the shell subsidiary: {money}.', {
        cult: cult,
        money: '+' + amount + Icon.money,
      }));
    }

// handles the stake dark choice outcome
  public static function choice3(game: Game, cult: Cult, targetID: Int): Void
    {
      // 5% setback check
      if (d100() < 5)
        {
          var aiNeg = cult.getMemberByID(targetID);
          if (aiNeg != null &&
              aiNeg.addTrait(TRAIT_WEAK_WILLED))
            aiNeg.log(T('{ai:The} buckles under the silent stake, inheriting the weak-willed flaw.', { ai: aiNeg }));
          return;
        }
      var granted = addTrait(cult, targetID, 'mind', true);
      if (granted == null)
        {
          cult.logsg(T('{cult} silent stake takes no hold and yields no new insight.', { cult: cult }));
          return;
        }
      var ai = cult.getMemberByID(targetID);
      if (ai != null)
        ai.log(T('{ai:The} holds the {trait} trait as a silent stake in the hidden board.', {
          ai: ai,
          trait: granted.name,
        }));
    }
}
