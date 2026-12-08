// AI for blackops agents
// NOTE: game.group.team can become null after creation!

package ai;

import game.Game;

class BlackopsAI extends HumanAI
{
//  public var isBackup: Bool; // is this AI itself backup?
//  var isBackupCalled: Bool; // did this ai called for backup already?

  public function new(g: Game, vx: Int, vy: Int)
    {
      super(g, vx, vy);
      init();
      // skill traits for blackops agents
      addTraitFromGroup('skill');
      addTraitFromGroup('skill');
      if (Std.random(100) < 50)
        addTraitFromGroup('skill');
      var bonusStat = 1;
      // team level changes loadout (director guards spawn with no team)
      var level = (game.group.team != null ? game.group.team.level :
        game.group.guardLevel());
      if (level == 1)
        {
          inventory.addID(
            Std.random(100) < 75 ? 'assaultRifle' : 'combatShotgun');
          skills.addID(SKILL_RIFLE, 60 + Std.random(25));
          skills.addID(SKILL_SHOTGUN, 60 + Std.random(25));
          skills.addID(SKILL_PISTOL, 60 + Std.random(25));
          inventory.addID('kevlarArmor', true);
        }

      else if (level == 2)
        {
          inventory.addID(
            Std.random(100) < 75 ? 'assaultRifle' : 'combatShotgun');
          skills.addID(SKILL_RIFLE, 65 + Std.random(25));
          skills.addID(SKILL_SHOTGUN, 65 + Std.random(25));
          skills.addID(SKILL_PISTOL, 65 + Std.random(25));
          inventory.addID(
            Std.random(100) < 75 ? 'kevlarArmor' : 'fullBodyArmor',
            true);
        }

      else if (level == 3)
        {
          bonusStat = 2;
          if (Std.random(100) < 75)
            inventory.addID(
              Std.random(100) < 75 ? 'assaultRifle' : 'combatShotgun');
          else
            {
              // a stun rifle comes with a lethal sidearm for a target already down
              inventory.addID('stunRifle');
              inventory.addID('pistol');
            }
          skills.addID(SKILL_RIFLE, 70 + Std.random(25));
          skills.addID(SKILL_SHOTGUN, 70 + Std.random(25));
          skills.addID(SKILL_PISTOL, 70 + Std.random(25));
          inventory.addID(
            Std.random(100) < 50 ? 'kevlarArmor' : 'fullBodyArmor',
            true);
        }

      else if (level == 4)
        {
          bonusStat = 3;
          if (Std.random(100) < 50)
            inventory.addID(
              Std.random(100) < 75 ? 'assaultRifle' : 'combatShotgun');
          else
            {
              // a stun rifle comes with a lethal sidearm for a target already down
              inventory.addID('stunRifle');
              inventory.addID('pistol');
            }
          skills.addID(SKILL_RIFLE, 70 + Std.random(25));
          skills.addID(SKILL_SHOTGUN, 70 + Std.random(25));
          skills.addID(SKILL_PISTOL, 70 + Std.random(25));
          inventory.addID('fullBodyArmor', true);
        }
      // higher stats that ordinary humans
      strength = 4 + bonusStat + Std.random(6 - bonusStat);
      constitution = 4 + bonusStat + Std.random(6 - bonusStat);
      intellect = 4 + bonusStat + Std.random(6 - bonusStat);
      psyche = 4 + bonusStat + Std.random(6 - bonusStat);
      derivedStats();

      // senior teams carry the parasite case file
      if (game.group.team != null &&
          level >= 3)
        inventory.addID('dossier');

      if (inventory.clothing.id == 'fullBodyArmor')
        {
          var tmp = game.scene.images.getSpecialAI('blackops-heavy', isMale);
          tileAtlasX = tmp.x;
          tileAtlasY = tmp.y;
        }
      initPost(false);
    }

// init object before loading/post creation
  public override function init()
    {
      super.init();
      type = 'blackops';
      name.unknown = N('blackops agent');
      name.unknownCapped = N('Blackops agent');
      soundsID = 'team';
      isAggressive = true;
      isRelentless = true;
      inventory.clear();
      var jobData = game.jobs.getRandom(type);
      job = jobData.name;
      income = jobData.income;

//      isBackup = false;
//      isBackupCalled = false;
    }

// called after load or creation
  public override function initPost(onLoad: Bool)
    {
      super.initPost(onLoad);
    }

// event: on AI probed
  public override function onBrainProbe()
    {
      // knowledge about group and false memories
      game.group.brainProbe();
      game.group.probeIntel(this, 2);
      game.goals.receive(GOAL_LEARN_FALSE_MEMORIES);
    }

// event hook: on AI death
// NOTE: called after the AI is removed from the area list!
  public override function onDeath()
    {
      if (game.group.team != null)
        game.group.team.checkFightFinish(true);
    }

// event hook: on despawning live AI
  public override function onRemove()
    {
      if (game.group.team != null)
        game.group.team.checkFightFinish(false);
    }
/*
// event: on being attacked
  public override function onAttack()
    {
      // if this ai has not called for backup yet
      // try it on next turn if not struggling with parasite
      if (!isBackupCalled && state == AI_STATE_ALERT && !parasiteAttached)
        {
          isBackupCalled = true;
          game.area.manager.addAI(this, AreaManager.EVENT_CALL_POLICE_BACKUP, 1);
        }
    }


// event: on state change
  public override function onStateChange()
    {
      // backup despawns when it loses alert state
      // i could make it roam around for a bit but it's probably not worth it
      if (state == AI_STATE_IDLE && isBackup)
        game.area.removeAI(this);
    }*/
}
