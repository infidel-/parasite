// AI for security guards

package ai;

import ai.AI;
import _AIState;
import game.Game;
import const.*;

class SecurityAI extends HumanAI
{
  public var isBackup: Bool; // is this AI itself backup?
  var isBackupCalled: Bool; // did this ai called for backup already?

  public function new(g: Game, vx: Int, vy: Int)
    {
      super(g, vx, vy);
      init();
      // skill trait for security guards
      if (Std.random(100) < 30)
        addTraitFromGroup('skill');
      if (Std.random(100) < 20)
        {
          inventory.addID('pistol');
          skills.addID(SKILL_PISTOL, 25 + Std.random(25));
        }

      inventory.addID('baton');
      skills.addID(SKILL_BATON, 50 + Std.random(25));

      if (Std.random(100) < 70)
        skills.addID(SKILL_COMPUTER, 20 + Std.random(20));
      inventory.addID('radio');
      initPost(false);
    }

// init object before loading/post creation
  public override function init()
    {
      super.init();
      type = 'security';
      name.unknown = N('security guard');
      name.unknownCapped = N('Security guard');
      soundsID = 'security';
      isAggressive = true;
      var jobData = game.jobs.getRandom(type);
      job = jobData.name;
      income = jobData.income;
      isBackup = false;
      isBackupCalled = false;
    }

// called after load or creation
  public override function initPost(onLoad: Bool)
    {
      super.initPost(onLoad);
    }

// event: on being attacked 
  public override function onAttack()
    {
      if (!canCallForHelp())
        return;
      // the library's bell was the call: after it its guards radio for no one
      if (game.area.bellRung)
        return;

      // if this ai has not called for backup yet
      // try it on next turn if not struggling with parasite
      if (!isBackupCalled)
        {
          isBackupCalled = true;
          game.managerArea.addAI(this, AREAEVENT_CALL_BACKUP, 1);
        }
    }


// event: on state change
  public override function onStateChange()
    {
      // backup despawns when it loses alert state
      // i could make it roam around for a bit but it's probably not worth it
      if (state == AI_STATE_IDLE && isBackup)
        game.area.removeAI(this);
    }
}
