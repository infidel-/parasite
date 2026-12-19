// game.goals info

package const;

import game.GroupDirector;

class Goals
{
// append a goal info; id collision = last-wins + log. used by
// ModContentApi.registerGoal and any future engine code that registers goals
// dynamically. the goals map is built once at class load and never wiped, so a
// registered goal survives all new-game cycles.
  public static function addGoal(info: GoalInfo)
    {
      if (map.exists(info.id))
        Const.p('mod content collision on goal id: ' + info.id +
          ' (last-wins)');
      map.set(info.id, info);
    }

  public static var map: Map<_Goal, GoalInfo> = [

    // ========================= misc goals (tutorials)

    GOAL_TUTORIAL_ALERT => {
      id: GOAL_TUTORIAL_ALERT,
      isHidden: true,
      isStarting: true,
      name: '',
      note: '',
      messageComplete: T("That host is agitated, I need to flee to avoid trouble."),
    },

    GOAL_TUTORIAL_BODY => {
      id: GOAL_TUTORIAL_BODY,
      isHidden: true,
      isStarting: true,
      name: '',
      note: '',
      messageComplete: T("This host has expired and its body will be found. Troublesome."),
    },

    GOAL_TUTORIAL_BODY_SEWERS => {
      id: GOAL_TUTORIAL_BODY_SEWERS,
      isHidden: true,
      isStarting: true,
      name: '',
      note: '',
      messageComplete: T("This host has expired in the sewers and its body will not bring problems."),
    },

    GOAL_TUTORIAL_ENERGY => {
      id: GOAL_TUTORIAL_ENERGY,
      isHidden: true,
      isStarting: true,
      name: '',
      note: '',
      messageComplete: T("This host will soon expire, time to look for another one."),
    },

    GOAL_TUTORIAL_AREA_ALERT => {
      id: GOAL_TUTORIAL_AREA_ALERT,
      isHidden: true,
      isStarting: true,
      name: '',
      note: '',
      messageComplete: T("This area is getting dangerous to enter. Better to wait until things calm down."),
    },

    GOAL_TUTORIAL_COMMS => {
      id: GOAL_TUTORIAL_COMMS,
      isHidden: true,
      isStarting: true,
      name: '',
      note: '',
      messageComplete: T("They use devices like these to communicate. I can force the hosts to drop them and deny them that."),
    },

    GOAL_TUTORIAL_DEGRADE => {
      id: GOAL_TUTORIAL_DEGRADE,
      isHidden: true,
      isStarting: true,
      name: '',
      note: '',
      messageComplete: T("The evolution has almost completely degraded this host. It will expire soon unless I stop."),
    },

    GOAL_TUTORIAL_AFFINITY => {
      id: GOAL_TUTORIAL_AFFINITY,
      isHidden: true,
      isStarting: true,
      name: '',
      note: '',
      messageComplete: T("My connection with this host allows for meaningful discourse now."),
    },

    GOAL_TUTORIAL_MAX_AFFINITY => {
      id: GOAL_TUTORIAL_MAX_AFFINITY,
      isHidden: true,
      isStarting: true,
      name: '',
      note: '',
      messageComplete: T("I have reached the perfect connection level with this host. I will suffer if it expires while I am attached."),
    },

    GOAL_TUTORIAL_CONSENT => {
      id: GOAL_TUTORIAL_CONSENT,
      isHidden: true,
      isStarting: true,
      name: '',
      note: '',
      messageComplete: T("I have obtained the utmost consent of this host. I can speak with others through their mouth."),
    },

    // ========================= main branch

    GOAL_INVADE_HOST => {
      id: GOAL_INVADE_HOST,
      isStarting: true,
      name: T('Find and invade a host'),
      note: T('You need to find and invade a host or you will die from the lack of energy.'),
      messageComplete: T('The bipedal hosts look like a dominant life form. They may be more useful.'),
      onComplete: function (game, player) {
        game.goals.receive(GOAL_INVADE_HUMAN);
        game.ui.event({
          type: UIEVENT_STATE,
          state: UISTATE_DIFFICULTY,
          obj: 'survival'
        });
      }
    },

    GOAL_INVADE_HUMAN => {
      id: GOAL_INVADE_HUMAN,
      name: T('Find and invade a bipedal host'),
      note: T('You need to find and invade a bipedal host'),
      messageComplete: T('This host is intelligent. I need to evolve and understand it further.'),
      onComplete: function (game, player) {
        player.evolutionManager.state = 1;
        player.evolutionManager.addImprov(IMP_BRAIN_PROBE);
        game.goals.receive(GOAL_EVOLVE_PROBE);
        game.ui.event({
          type: UIEVENT_HIGHLIGHT,
          state: UISTATE_EVOLUTION,
        });
        game.profile.addPediaArticle('evolution');
      },
    },

    GOAL_EVOLVE_PROBE => {
      id: GOAL_EVOLVE_PROBE,
      name: T('Evolve brain probe'),
      note: T('You need to evolve the brain probe improvement.'),
      messageReceive: T('Evolution degrades the host. I need to be careful.'),
      messageComplete: T('I can probe the host brains now. I should also evolve further.'),
      onComplete: function (game, player) {
        player.evolutionManager.state = 2;
        game.player.vars.organsEnabled = true;

        game.goals.receive(GOAL_PROBE_BRAIN);
        game.goals.receive(GOAL_EVOLVE_ORGAN);

        // choose difficulty
        game.ui.event({
          type: UIEVENT_STATE,
          state: UISTATE_DIFFICULTY,
          obj: 'evolution'
        });
        game.profile.addPediaArticle('hostOrgans');
      }
    },

    // ========================= camouflage layer branch

    GOAL_EVOLVE_CAMO => {
      id: GOAL_EVOLVE_CAMO,
      isOptional: true,
      name: T('Evolve camouflage layer'),
      note: T('You need to evolve the camouflage layer improvement.'),
      messageReceive: T('These areas are much more dangerous to me. I need to be less visible on the host body.'),
      onReceive: function (game, player) {
        player.evolutionManager.addImprov(IMP_CAMO_LAYER);
      },
      onComplete: function (game, player) {
        game.goals.receive(GOAL_GROW_CAMO);
      }
    },

    GOAL_GROW_CAMO => {
      id: GOAL_GROW_CAMO,
      isOptional: true,
      name: T('Grow camouflage layer'),
      note: T('You need to grow the camouflage layer body feature.'),
    },

    // fake goal: the first time base personnel eye an outsider host (ai.DefaultLogic.visionIdle)
    GOAL_MILITARY_OUTSIDER => {
      id: GOAL_MILITARY_OUTSIDER,
      isHidden: true,
      name: '-',
      note: '-',
      messageComplete: T('These are trained professionals. Anyone out of place draws their eye at once. I must blend in better.'),
      imageComplete: 'pedia/area_military',
    },

    // ========================= dopamine branch

    GOAL_EVOLVE_DOPAMINE => {
      id: GOAL_EVOLVE_DOPAMINE,
      isOptional: true,
      name: T('Evolve dopamine regulation'),
      note: T('You need to evolve the dopamine regulation improvement.'),
      messageReceive: T('The addiction to chemicals of this host can be useful to me.'),
      onReceive: function (game, player) {
        player.evolutionManager.addImprov(IMP_DOPAMINE);
      },
      onComplete: function (game, player) {
//        player.skills.addID(KNOW_DOPAMINE, 100);
      }
    },

    // ========================= habitat branch

    GOAL_EVOLVE_ORGAN => {
      id: GOAL_EVOLVE_ORGAN,
      isOptional: true,
//      isHidden: true,
      name: T('Evolve any body feature'),
      note: T('You need to evolve any body feature.'),
      messageComplete: T('Evolving allows me to force changes in the host body. I should try it now.'),
      onComplete: function (game, player) {
        game.goals.receive(GOAL_GROW_ORGAN);
      }
    },

    GOAL_GROW_ORGAN => {
      id: GOAL_GROW_ORGAN,
      isOptional: true,
      name: T('Grow any body feature'),
      note: T('You need to grow any body feature.'),
      messageComplete: T('Growing body features and evolving is very inefficient in a hostile environment. I need a microhabitat.'),
      onComplete: function (game, player) {
        player.evolutionManager.addImprov(IMP_MICROHABITAT);
        game.goals.receive(GOAL_EVOLVE_MICROHABITAT);
      }
    },

    GOAL_EVOLVE_MICROHABITAT => {
      id: GOAL_EVOLVE_MICROHABITAT,
      isOptional: true,
      name: T('Evolve the microhabitat knowledge'),
      note: T('You need to evolve the knowledge of microhabitat.'),
      messageComplete: T('Now that I have the knowledge I must find a place somewhere in the sewers for a habitat.'),
      onReceive: function (game, player) {
        game.profile.addPediaArticle('habitat');
      },
      onComplete: function (game, player) {
//        player.skills.addID(KNOW_HABITAT, 100);
        game.goals.receive(GOAL_CREATE_HABITAT);
      }
    },

    GOAL_CREATE_HABITAT => {
      id: GOAL_CREATE_HABITAT,
      isOptional: true,
      name: T('Create a new habitat'),
      note: T('You need to create a microhabitat.'),
      messageComplete: T('My microhabitat is complete. It allows me some degree of calm and safety.'),
      onComplete: function (game, player) {
        player.evolutionManager.addImprov(IMP_BIOMINERAL);
        game.goals.receive(GOAL_PUT_BIOMINERAL);
        // path 1: on learn pills after creating habitat
        // path 2: on creating habitat with pills learned
        if (player.knowsItem('sleepingPills'))
          {
            game.goals.receive(GOAL_LEARN_PRESERVATOR, SILENT_SYSTEM);
            game.goals.complete(GOAL_LEARN_PRESERVATOR, SILENT_SYSTEM);
          }
      }
    },

    GOAL_PUT_BIOMINERAL => {
      id: GOAL_PUT_BIOMINERAL,
      isOptional: true,
      name: T('Construct biomineral formation'),
      note: T('You need to evolve, grow and construct a biomineral formation. It can only be constructed in a habitat.'),
      messageReceive: T('I can improve it further. But I will need energy for that.'),
      messageComplete: T('Ah, yes. I can feel the energy surge. A little more and I can begin the assimilation process.'),
      onReceive: function (game, player) {
        game.profile.addPediaArticle('habitatBiomineral');
      },
      onComplete: function (game, player) {
        player.evolutionManager.addImprov(IMP_ASSIMILATION);
        game.goals.receive(GOAL_PUT_ASSIMILATION);
        // add watcher goal if group is known
        if (game.group.isKnown)
          game.goals.receive(GOAL_PUT_WATCHER);
      }
    },

    GOAL_PUT_ASSIMILATION => {
      id: GOAL_PUT_ASSIMILATION,
      isOptional: true,
      name: T('Construct assimilation cavity'),
      note: T('You need to evolve, grow and construct the assimilation cavity. You can only construct it in a habitat.'),
      messageComplete: T('Finally. I can begin the host assimilation process.'),
      onReceive: function (game, player) {
        game.profile.addPediaArticle('habitatCavity');
      },
      onComplete: function (game, player) {
        game.profile.addPediaArticle('hostAssimilation');
      }
    },

    // continued after player learns about the group
    GOAL_PUT_WATCHER => {
      id: GOAL_PUT_WATCHER,
      isOptional: true,
      name: T('Construct watcher'),
      note: T('You need to evolve, grow and construct the watcher. You can only construct it in a habitat.'),
      messageReceive: T('They might try to ambush me in the habitat. I will need something to warn me.'),
      onReceive: function (game, player) {
        player.evolutionManager.addImprov(IMP_WATCHER);
        game.profile.addPediaArticle('habitatWatcher');
        // quietly add spoon mode info as late as possible
        game.profile.addPediaArticle('spoonMode', false);
      },
    },

    // fake goal
    GOAL_LEARN_PRESERVATOR => {
      id: GOAL_LEARN_PRESERVATOR,
      isHidden: true,
      name: '-',
      note: '-',
      messageReceive: T('Sleep is very important for hosts. I can exploit that by making a habitat growth inducing the state of deep sleep in hosts to preserve them for later use.'),
      onReceive: function (game, player) {
        player.evolutionManager.addImprov(IMP_PRESERVATOR);
        game.profile.addPediaArticle('habitatPreservator');
      },
    },

    // ========================= misc mutations branch

    // fake goal
    GOAL_LEARN_FALSE_MEMORIES => {
      id: GOAL_LEARN_FALSE_MEMORIES,
      isHidden: true,
      name: '-',
      note: '-',
      messageReceive: T('This is one of the humans that are on my trail. If I could implant some false memories about our encounter into their head...'),
      onReceive: function (game, player) {
        player.evolutionManager.addImprov(IMP_FALSE_MEMORIES);
        game.profile.addPediaArticle('impFalseMemories');
      },
    },

    // ========================= group neutralization (any scenario)

    GOAL_GROUP_INTEL => {
      id: GOAL_GROUP_INTEL,
      isOptional: true,
      name: T('Gather intel on the Group'),
      note: T('Probe the brains of Group agents and read their dossiers to learn more.'),
      noteFunc: function (game) {
        return Const.col('gray', Const.small(T('Intel: {intel}/{needed}', {
          intel: game.group.intel,
          needed: game.group.intelNeeded(),
        })));
      },
      onReceive: function (game, player) {
        game.profile.addPediaArticle('groupNeutralize');
      },
      onComplete: function (game, player) {
#if !demo
        // the director's goal leads into a military base, locked in the demo
        if (!game.group.isNeutralized)
          GroupDirector.start(game);
#end
      },
    },

    GOAL_GROUP_DIRECTOR => {
      id: GOAL_GROUP_DIRECTOR,
      isOptional: true,
      name: T('Deal with the regional controller'),
      note: T('Planting false memories into them will close my file. Killing will do too.'),
      noteFunc: GroupDirector.noteFunc,
      markAreaFunc: function (game) {
        return game.group.directorAreaID;
      },
      onEnter: GroupDirector.onEnter,
      onTurn: GroupDirector.onTurn,
      leaveAreaPre: GroupDirector.leaveAreaPre,
      aiInit: GroupDirector.aiInit,
    },

    // fake goal
    GOAL_LEARN_ENGRAM => {
      id: GOAL_LEARN_ENGRAM,
      isHidden: true,
      name: '-',
      note: '-',
      messageReceive: T('While investigating humans I\'ve used their maps. If I could reliably store that data in the host brain...'),
      onReceive: function (game, player) {
        player.evolutionManager.addImprov(IMP_ENGRAM);
//        game.profile.addPediaArticle('impEngram');
      },
    },

    // ========================= main branch

    GOAL_PROBE_BRAIN => {
      id: GOAL_PROBE_BRAIN,
      name: T('Probe the host brain'),
      note: T('You need to probe the brain of any host.'),
      messageComplete: T('Some of the objects the hosts carry can be useful.'),
      onReceive: function (game, player) {
        game.profile.addPediaArticle('hostBrainProbe');
      },
      onComplete: function (game, player) {
        game.player.vars.inventoryEnabled = true;
        game.profile.addPediaArticle('hostInventory');
        game.ui.event({
          type: UIEVENT_HIGHLIGHT,
          state: UISTATE_BODY,
        });
        game.goals.receive(GOAL_LEARN_ITEMS);
      }
    },

    GOAL_LEARN_ITEMS => {
      id: GOAL_LEARN_ITEMS,
      name: T('Learn about any item'),
      note: T('You need to learn information about any item.'),
      messageComplete: T('I can learn how to use items effectively by improving the probe.'),
      onComplete: function (game, player) {
        game.player.vars.skillsEnabled = true;

        // skill advanced brain probe goal
        var level = player.evolutionManager.getLevel(IMP_BRAIN_PROBE);
        if (level >= 2)
          game.goals.receive(GOAL_LEARN_SKILLS);
        else game.goals.receive(GOAL_PROBE_BRAIN_ADVANCED);
      }
    },

    GOAL_PROBE_BRAIN_ADVANCED => {
      id: GOAL_PROBE_BRAIN_ADVANCED,
      name: T('Improve the brain probe'),
      note: T('Your brain probe is not advanced enough to gain information about host skills. You need to improve it.'),
      messageComplete: T('My brain probe has improved significantly.'),
      onReceive: function (game, player) {
        game.profile.addPediaArticle('hostSkills');
      },
      onComplete: function (game, player) {
        game.goals.receive(GOAL_LEARN_SKILLS);
      },
    },

    GOAL_LEARN_SKILLS => {
      id: GOAL_LEARN_SKILLS,
      name: T('Use the brain probe to learn any skill'),
      note: T('Probe the host brain to learn useful skills.'),
    },

    GOAL_LEARN_SOCIETY => {
      id: GOAL_LEARN_SOCIETY,
      name: T('Learn more about the human society'),
      note: T('Probe host brains to raise the human society knowledge to 25%. This might require multiple hosts.'),
      messageReceive: T('The humans have evolved a large and intricate society. I must study it some more.'),
      noteFunc: function (game) {
        return Const.col('gray', Const.small(T('Current level: {level}%', {
          level: game.player.skills.getLevel(KNOW_SOCIETY),
        })));
      },
      onComplete: function (game, player) {
        game.player.vars.objectsEnabled = true;
        if (game.scenarioStringID == 'alien')
          {
            game.message({
              text: T('What am I? What is my purpose? I must know. I remember a place vaguely. I should travel there and learn.'),
              img: 'event/what_am_i'
            });
            player.vars.timelineEnabled = true;
            game.timeline.unlock();
            game.ui.event({
              type: UIEVENT_HIGHLIGHT,
              state: UISTATE_TIMELINE,
            });
            game.profile.addPediaArticle('eventTimeline');
          }
        else if (game.scenarioStringID == 'sandbox')
          game.message({
            text: T('I have learned enough to leave this place.'),
            img: 'event/sandbox'
          });
        game.goals.receive(GOAL_ENTER_SEWERS);
      }
    },

    // finish of the tutorial in sandbox mode
    GOAL_ENTER_SEWERS => {
      id: GOAL_ENTER_SEWERS,
      name: T('Enter the sewers'),
      note: T('Find a sewer hatch and enter the sewers.'),
      onComplete: function (game, player) {
        if (game.scenarioStringID == 'alien')
          game.goals.receive(GOAL_TRAVEL_EVENT);
        else if (game.scenarioStringID == 'sandbox')
          game.message({
            text: T('I am now free to do as I see fit.'),
            img: 'event/sandbox2'
          });
        game.profile.addPediaArticle('regionMode');
      }
    },

    GOAL_TRAVEL_EVENT => {
      id: GOAL_TRAVEL_EVENT,
      name: T('Travel to the location you remember'),
      note: T('Find the location you remember on the region map and travel there.'),
      messageComplete: T('I found the location. There should be some clues here.'),
      onComplete: function (game, player) {
        game.goals.receive(GOAL_LEARN_CLUE);
      }
    },

    GOAL_LEARN_CLUE => {
      id: GOAL_LEARN_CLUE,
      name: T('Find a clue'),
      note: T('Find any clue about the events that happened.'),
      messageComplete: T('The chain of events that led to my current state is long. There were many humans involved.'),
      onComplete: function (game, player) {
        player.vars.npcEnabled = true;
        game.goals.receive(GOAL_LEARN_NPC);

        // choose difficulty
        game.ui.event({
          type: UIEVENT_STATE,
          state: UISTATE_DIFFICULTY,
          obj: 'timeline'
        });
        }
      },

    GOAL_LEARN_NPC => {
      id: GOAL_LEARN_NPC,
      name: T('Learn a clue about any human'),
      note: T('Find a clue about any event participant.'),
      messageComplete: T('I can investigate the involved humans further by using their computational devices.'),
      onComplete: function (game, player) {
        player.vars.searchEnabled = true;
        game.goals.receive(GOAL_USE_COMPUTER);
      }
    },

    GOAL_USE_COMPUTER => {
      id: GOAL_USE_COMPUTER,
      name: T('Use a computer'),
      note: T('Find a laptop or a smartphone and use it successfully. You can only do that in a habitat.'),
      messageComplete: T('I will learn what happened to me.'),
      onComplete: function (game, player) {
        game.goals.receive(GOAL_PROGRESS_TIMELINE);
      }
    },

    GOAL_PROGRESS_TIMELINE => {
      id: GOAL_PROGRESS_TIMELINE,
      name: T('Uncover more events'),
      note: T('Continue your progress through the timeline.'),
    },
    ];
}

