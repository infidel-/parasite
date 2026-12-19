// event definition for the vein ticker corporate upgrade
package cult.events.upgrade;

import game.Game;
import cult.Cult;
import cult.EventHelper.*;
import cult.effects.*;
import Const.d100;

class VeinTicker
{
// builds the vein ticker event descriptor
  public static function create(): _CultEvent
    {
      return {
        type: TYPE_OCCASIO,
        title: T('Vein Ticker'),
        text: T('Trading floor neon stutters red as the newly promoted analyst kneels before a ticker woven from pulsing forearm veins. Each heartbeat sends stock symbols scrolling across translucent flesh. Around the pit, other brokers press palms against the membrane, reading the market\'s arterial rhythm. The outside exchanges never hear the true price, but trusted veins carry the insider flow.'),
        choices: [
          {
            button: T('Pump Ticker'),
            text: T('Inject adrenaline into the vein-ticker to accelerate the pulse and push favorable trades.'),
            f: choice1
          },
          {
            button: T('Short Veins'),
            text: T('Drain rival veins from the ticker network, consolidating flow into our arterial channels.'),
            f: choice2
          },
          {
            button: T('Seal Ticker'),
            text: T('Suture the promoted broker into a hidden ticker node for vetted trades only.'),
            f: choice3
          }
        ]
      };
    }

// handles the pump ticker choice outcome
  public static function choice1(game: Game, cult: Cult, targetID: Int): Void
    {
      // 5% setback check
      if (d100() < 5)
        {
          var failTurns = d100() < 5 ? 10 : 5;
          var drain = new LoseResource(game, failTurns, 'corporate');
          cult.effects.add(drain);
          cult.logsg(T('{cult} pumps the ticker too hard and the pulse crashes, leaving {effect}.', {
            cult: cult,
            effect: Const.col('cult-effect', drain.customName()),
          }));
          return;
        }
      var amount = rollResourcePayout();
      cult.resources.inc('corporate', amount);
      cult.logsg(T('{cult} rides the pumped pulse for {n, plural, one{+# corporate resource} other{+# corporate resources}}.', {
        cult: cult,
        n: amount,
      }));
    }

// handles the short veins choice outcome
  public static function choice2(game: Game, cult: Cult, targetID: Int): Void
    {
      // 5% setback check
      if (d100() < 5)
        {
          var loss = rollMoneyPayout();
          cult.resources.dec('money', loss);
          cult.logsg(T('{cult} shorts the wrong veins and bleeds {money}.', {
            cult: cult,
            money: Const.col('cult-power', '-' + loss) + Icon.money,
          }));
          return;
        }
      var amount = rollMoneyPayout();
      cult.resources.money += amount;
      cult.logsg(T('{cult} shorts the rival veins and pockets {money}.', {
        cult: cult,
        money: Const.col('cult-power', '+' + amount) + Icon.money,
      }));
    }

// handles the seal ticker choice outcome
  public static function choice3(game: Game, cult: Cult, targetID: Int): Void
    {
      // 5% setback check
      if (d100() < 5)
        {
          var aiNeg = cult.getMemberByID(targetID);
          if (aiNeg != null &&
              aiNeg.addTrait(TRAIT_WEAK_WILLED))
            aiNeg.log(T('{ai:The} buckles inside the sealed ticker node, inheriting the weak-willed flaw.', { ai: aiNeg }));
          return;
        }
      var granted = addTrait(cult, targetID, 'mind', true);
      if (granted == null)
        {
          cult.logsg(T('{cult} seals the ticker node, but no new insight flows.', { cult: cult }));
          return;
        }
      var ai = cult.getMemberByID(targetID);
      if (ai != null)
        ai.log(T('{ai:The} reads the {trait} trait off the sealed ticker, sworn to vetted trades.', {
          ai: ai,
          trait: granted.name,
        }));
    }
}
