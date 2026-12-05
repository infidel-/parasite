// summoned monster AI: choir of discord

package ai;

import game.Game;
import game.Effect;

class ChoirOfDiscord extends AI
{
  public function new(g: Game, vx: Int, vy: Int)
    {
      super(g, vx, vy);
      init();
      abilities.addID(ABILITY_CHOIR_SILENT_SCREAM);
      abilities.addID(ABILITY_CHOIR_MELEE);
      game.goals.aiInit(this);
      initPost(false);
    }

// init object before loading/post creation
  public override function init()
    {
      super.init();
      type = 'choirOfDiscord';
      name.real = N('choir of discord');
      name.realCapped = N('Choir of discord');
      name.unknown = N('choir of discord');
      name.unknownCapped = N('Choir of discord');
      isNameKnown = true;
      isJobKnown = true;
      soundsID = 'choir';
      isHuman = false;
      isMale = true;
      isAggressive = true;
      isRelentless = true;
      helpAvailable = false;

      strength = 9;
      constitution = 10;
      intellect = 2;
      psyche = 9;
      derivedStats();
      energy = 999;
      maxEnergy = 999;
    }

// called after load or creation
  public override function initPost(onLoad: Bool)
    {
      super.initPost(onLoad);
    }

// immune to panic, paralysis and sleep — the choir's mind is too discordant to fear, freeze or sleep
  public override function onEffect(effect: Effect)
    {
      if (effect.type == EFFECT_PANIC ||
          effect.type == EFFECT_PARALYSIS ||
          effect.type == EFFECT_SLEEP)
        return;

      super.onEffect(effect);
    }

// check if this AI should use "it" pronouns
  public override function getLocNoun(): _LocNoun
    {
      return getTypeLocNoun();
    }

// not a person: neuter pronouns
  public override function isIt(): Bool
    {
      return true;
    }

// cannot be attached by parasite
  public override function canAttach(): Bool
    {
      return false;
    }

// set choir entity icon
  public override function setIcon(): Bool
    {
      entity.setIcon('entities', Const.FRAME_CHOIR, Const.ROW_PARASITE);
      return true;
    }

// returns black blood splats for choir
  public override function bloodType(): String
    {
      return 'black';
    }

// acquire all visible targets each turn and stay aggressive
  public override function turn()
    {
      if (game.area == null ||
          state == AI_STATE_DEAD)
        return;

      // loop through visible AIs and add as enemies
      var hasTargets = false;
      var seen = game.area.getAIinRadius(x, y, AI.VIEW_DISTANCE, true);
      for (other in seen)
        {
          if (other == this ||
              other.state == AI_STATE_DEAD)
            continue;
          addEnemy(other);
          hasTargets = true;
        }

      // check for player if not invisible
      if (!game.player.invisibleToAI() &&
          seesPosition(game.playerArea.x, game.playerArea.y))
        hasTargets = true;

      // alert if acquired any targets
      if (hasTargets &&
          state != AI_STATE_ALERT)
        setState(AI_STATE_ALERT, REASON_WITNESS);
    }
}
