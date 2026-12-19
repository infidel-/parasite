// game state

package game;

import console.Console;
import ui.UI;
import scenario.Timeline;
import cult.Cult;
import cult.RivalCult;
import region.RegionObject;
import const.ItemsConst;
import const.Jobs;
import const.Lang;
import ai.*;
import mods.ModEventRegistry;

@:expose
class Game extends _SaveObject
{
  static var _ignoredFields = [ 'importantMessagesEnabled', 'region',
    'area', 'areaGenerator', 'jobs', 'lang',
  ];
  public static var inst: Game;
  public static var DEBUG_TURN = false; // log slow turn phases to console (toggle: `perf turn`)
  public var config: Config; // game config
  public var profile: Profile; // user profile
  public var scene: GameScene; // ui scene (hashlink OLD)
  public var ui: UI; // new (js)
  public var timeline: Timeline; // scenario timeline
  public var goals: Goals; // game.goals
  public var world: World; // game world
  public var managerWorld: WorldManager; // game world manager
  public var region: RegionGame; // region info link
  public var group: Group; // conspiracy group - antags
  public var console: Console; // game console
  public var jobs: Jobs; // job helper
  public var lang: Lang; // language helper

  public var areaGenerator: AreaGenerator; // generator link
  public var area: AreaGame; // current area link
  public var managerArea: AreaManager; // area event manager
  public var debugArea: DebugArea; // debug actions (area mode)

  public var managerRegion: RegionManager; // event manager (region mode)
  public var playerRegion: PlayerRegion; // game player (region mode)
  public var cults: Array<Cult>; // cults list (player cult ALWAYS exists and is cults[0])

  public var player: Player; // game player
  public var playerArea: PlayerArea; // game player (area mode)
  public var location(default, null): _LocationType; // player location type - area, region, world

  public var turns: Int; // number of turns passed since game start
  public var lastAutosaveTurn: Int = 0; // turns value at last autosave (throttle)
  public var saveSlotPending: Int = 1; // slot awaiting the first-save difficulty pick
  public var isInited: Bool; // is the game initialized?
  public var isStarted: Bool; // has the gameplay started?
  public var state: _GameState; // current game state
  public var messageList: List<_LogMessage>; // last X messages of log
  public var hudMessageList: List<_LogMessage>; // last X messages of hud log
  public var importantMessagesEnabled: Bool; // messages enabled?
  public var scenarioStringID: String; // short name for scenario
  public var firstEverRun: Bool; // game started for the very first time
  // per-mod savegame-scoped data buckets; mods read/write via parasite.savedata
  // (mods.ModSaveData facade). serialized as part of the game save, namespaced
  // by mod id so two mods never collide
  public var modData: Dynamic;

  public function new()
    {
      inst = this;
      ItemsConst.init(this);
      const.PediaConst.init(this);
      config = new Config(this);
      profile = new Profile(this);
      // mod asset overrides must populate before UI ctor — UI eagerly builds
      // every window subclass, baking borderImage url() strings via AssetPath.resolve
      mods.ModLoader.preInit(this);
      ui = new UI(this);
      cult.ordeals.profane.ProfaneConst.init();
      scene = new GameScene(this);
      console = new Console(this);
      jobs = new Jobs(this);
      lang = new Lang(this);
      managerWorld = new WorldManager(this);
      areaGenerator = new AreaGenerator(this);
      messageList = new List();
      hudMessageList = new List();
      importantMessagesEnabled = true;
      isInited = false;
      isStarted = false;
      state = GAMESTATE_RUNNING;
      scenarioStringID = 'alien';

      area = null;
      region = null;
      modData = {};
      __Math.game = this;
    }

// partial game init to not break stuff
  public function initFake()
    {
      world = new World(this);
      world.generate();
      region = world.get(0);
      area = region.getRandom({ type: AREA_CITY_LOW, noEvents: true });
      timeline = new Timeline(this);
      timeline.create();
    }

// init game stuff
  public function init(firstTime: Bool, ?worldGen: Bool = true)
    {
      trace('init');
      // before the first log line, which is stamped with the turn
      turns = 0;
      var scen = '';
      if (scenarioStringID == 'alien')
        scen = T('[scenario a]');
      else if (scenarioStringID == 'sandbox')
        scen = T('[sandbox]');
      var s = 'Parasite v' + Version.getVersion() + ' ' + Const.smallgray(scen);
//        ' (build: ' + Version.getBuild() + ')';
#if demo
      log (s + ' DEMO');
#else
      log(s);
#end
      log('<font style="font-size: 6px">' + T('Revulsion is a striking color in my palette.') + '</font>', COLOR_DEBUG);
      state = GAMESTATE_RUNNING;
      isInited = false;

      player = new Player(this);
      group = new Group(this);
      managerArea = new AreaManager(this);
      playerArea = new PlayerArea(this);
      debugArea = new DebugArea(this);
      managerRegion = new RegionManager(this);
      playerRegion = new PlayerRegion(this);
      cults = [];
      var cult = new Cult(this);
      cult.isPlayer = true;
      cults.push(cult);

      // allocate world/timeline/goals (loadObject refills these from the save)
      world = new World(this);
      timeline = new Timeline(this);
      goals = new Goals(this);

      // load scaffold: the object graph is now ready for loadObject to refill, so
      // skip the heavy world/area generation + starting-area entry (the save has it all)
      if (!worldGen)
        {
          // region entity isn't serialized (see PlayerRegion._ignoredFields); build it
          // here so playerRegion.loadPost can reposition it (coords come from the save)
          playerRegion.createEntity(0, 0);
          isInited = true;
          return;
        }

      // fresh game: generate world + starting timeline
      world.generate();
      timeline.create();

      // set random region (currently only 1 at all)
      region = world.get(0);

      if (scenarioStringID == 'sandbox') // skip init for sandbox
        {
          // random low-population area
          area = region.getRandom({ type: AREA_CITY_LOW, noEvents: true });
        }
      else
        {
          // find random inhabited area near player starting location
          var event = timeline.getStartEvent();

          // at first we try to find low-population area for easier start
          area = region.getRandomAround(event.location.area, {
            isInhabited: true,
            minRadius: 2,
            maxRadius: 5,
            type: AREA_CITY_LOW,
            canReturnNull: true
          });

          // but if no areas found, backup plan - use any inhabited area
          if (area == null)
            area = region.getRandomAround(event.location.area, {
              isInhabited: true,
              minRadius: 2,
              maxRadius: 5
            });
        }

      // TODO: REMOVE TEST!!!
//      area = region.getRandomWithType(AREA_FACILITY, false);
//      player.vars.losEnabled = false;
//      player.vars.godmodeEnabled = true;
//      @:privateAccess testArea.generate();

      playerRegion.createEntity(area.x, area.y);

      // make area tiles around player known
      for (yy in (area.y - 1)...(area.y + 2))
        for (xx in (area.x - 1)...(area.x + 2))
          {
            var aa = region.getXY(xx, yy);
            if (aa == null)
              continue;

            aa.isKnown = true;
          }

      location = LOCATION_AREA;
      area.enter();

      if (!firstTime)
        {
          // initial goals
          message({
            text: T('You are alone. You are scared. You need to find a host or you will die soon.'),
            img: 'event/start'
          });
          var silent = (config.skipTutorial && config.difficulty > 0);
          for (goal in const.Goals.map.keys())
            if (const.Goals.map[goal].isStarting)
              goals.receive(goal, silent ? SILENT_ALL : SILENT_NONE);
          // initial pedia articles
          var articleAdded = false;
          for (a in const.PediaConst.initialArticles)
            if (profile.addPediaArticle(a, false))
              articleAdded = true;
          if (articleAdded)
            log(Const.small(T('New pedia articles available.')), COLOR_PEDIA);

          // skip tutorial flag
          if (config.skipTutorial)
            skipTutorial();
        }

      ui.hud.goals.rebuild(); // show starting goals instantly (no animation)
      updateHUD(); // update HUD state

      isInited = true;
    }

// skip starting tutorial
  function skipTutorial()
    {
      // only with overall difficulty
      if (config.difficulty == 0)
        {
          system(T('Cannot skip tutorial with overall difficulty unset.'));
          return;
        }
      importantMessagesEnabled = false;
      goals.complete(GOAL_TUTORIAL_ALERT);
      goals.complete(GOAL_TUTORIAL_BODY);
      goals.complete(GOAL_TUTORIAL_BODY_SEWERS);
      goals.complete(GOAL_TUTORIAL_ENERGY);
      goals.complete(GOAL_TUTORIAL_AREA_ALERT);
      goals.complete(GOAL_INVADE_HOST);
      goals.complete(GOAL_INVADE_HUMAN);
      player.evolutionManager.addImprov(IMP_BRAIN_PROBE, 2);
      goals.complete(GOAL_EVOLVE_PROBE);
      goals.complete(GOAL_PROBE_BRAIN);
      goals.complete(GOAL_LEARN_ITEMS);
      goals.complete(GOAL_PROBE_BRAIN_ADVANCED);
      goals.complete(GOAL_LEARN_SKILLS);
      player.skills.increase(KNOW_SOCIETY, 1);
      player.skills.increase(KNOW_SOCIETY, 24);
      turns = 200;
      group.priority = 5;
      group.teamTimeout = 50;
      player.energy = 100;
      importantMessagesEnabled = true;
      system(T('Tutorial skipped.'));
    }

// clear all game stuff
  public function restartPre()
    {
      isInited = false;
      state = GAMESTATE_RUNNING;
      // every id counter back to its boot value: a load restores them (World.loadPost and the rest)
      RegionGame._maxID = 0;
      Cult._maxID = 0;
      AreaGame._maxID = 0;
      ai.AIData._maxID = 0;
      objects.AreaObject._maxID = 0;
      cult.Mission._maxID = 1;
      cult.base.CultBaseOrgan._maxID = 0;
      cult.base.RivalBaseOrgan._maxID = 0;
      RegionObject._maxID = 1;
      scenario.NPC._maxID = 0;
      messageList.clear();
      hudMessageList.clear();
      if (location == LOCATION_AREA)
        area.leave();
      else if (location == LOCATION_REGION)
        region.leave();
      ui.clearEvents();
      ui.hud.state = HUD_DEFAULT;
    }

// game restart
  public function restart()
    {
      restartPre();
      init(false);
      scene.draw();
    }

// get cult by id
  public function getCultByID(id: Int): Cult
    {
      for (cult in cults)
        if (cult.id == id)
          return cult;
      return null;
    }

// get rival cult by ID
  public function getRivalCultByID(id: Int): RivalCult
    {
      for (rival in getRivalCults())
        if (rival.id == id)
          return rival;
      return null;
    }

// get all non-player rival cults
  public function getRivalCults(?activeOnly: Bool = false): Array<RivalCult>
    {
      var rivals: Array<RivalCult> = [];
      for (i in 0...cults.length)
        {
          var cult = cults[i];
          if (i == 0)
            continue;
          if (!Std.isOfType(cult, RivalCult))
            continue;
          var rival: RivalCult = cast cult;
          if (!rival.isPlayer &&
              rival.rivalTemplate != '' &&
              (!activeOnly || rival.state == CULT_STATE_ACTIVE))
            rivals.push(rival);
        }
      return rivals;
    }

// set location
  public function setLocation(vloc: _LocationType, ?newarea: AreaGame)
    {
      // hide previous gui, despawn area, etc
      if (location == LOCATION_AREA &&
          vloc != LOCATION_AREA)
        {
          if (ui.hud.state == HUD_TARGETING)
            ui.hud.targeting.exit(false);
          else if (ui.hud.state == HUD_BASE_BUILDING)
            ui.hud.state = HUD_DEFAULT;
          ui.hud.targeting.clearTarget();
        }
      if (location == LOCATION_AREA)
        {
          // mod event: leaving area (fires before location switches)
          ModEventRegistry.fire(ModEventRegistry.AREA_LEAVE, {
            game: this,
            area: area,
          });
          autosave(); // exit-save safety net (throttled)
          area.leave();
        }

      else if (location == LOCATION_REGION)
        region.leave();

      location = vloc;

      // show new gui
      if (location == LOCATION_AREA)
        {
          area = region.getXY(playerRegion.x, playerRegion.y);
          if (newarea != null) // enter specified area
             area = newarea;
          // windows the entry fires wait for the 3D reveal (GameScene.draw3D resumes the queue)
          ui.pauseQueue();
          area.enter();
          // mod event: entered area
          ModEventRegistry.fire(ModEventRegistry.AREA_ENTER, {
            game: this,
            area: area,
          });
          autosave(); // exit-save safety net (throttled)
        }

      else if (location == LOCATION_REGION)
        {
          region.updateAlertness();
          region.enter();
        }

      // center camera on player
      scene.updateCamera();
    }

// game turn ends (wrapper)
  public function turn()
    {
      if (state != GAMESTATE_RUNNING)
        return;
#if demo
      if (turns >= 500)
        {
          finishDemo();
          return;
        }
#end
      turnInternal();
    }

// game turn ends (internal)
  function turnInternal()
    {
      // mod event: turn about to run (before player acts / counter increment)
      ModEventRegistry.fire(ModEventRegistry.TURN_PRE, {
        game: this,
        turn: turns,
      });

      // player turn
      player.turn();
      if (state != GAMESTATE_RUNNING)
        return;

      // turns counter
      turns++;

      // conspiracy group logic
      group.turn();

      // cults turn
      var cultTime = 1;
      if (location == LOCATION_REGION)
        cultTime = 5;
      for (cult in cults)
        cult.turnInternal(cultTime);

      // AI movement
      if (location == LOCATION_AREA)
        {
          // turn profiler: time each area phase to find turn lag (toggle: game.Game.DEBUG_TURN)
          var dp = Game.DEBUG_TURN;
          var t0 = dp ? haxe.Timer.stamp() : 0.0;
          area.turn();
          var tArea = dp ? haxe.Timer.stamp() : 0.0;
          if (state != GAMESTATE_RUNNING)
            return;

          // area turn
          managerArea.turn();
          var tMgr = dp ? haxe.Timer.stamp() : 0.0;
          if (state != GAMESTATE_RUNNING)
            return;

          // goals turn
          goals.turn();
          var tGoals = dp ? haxe.Timer.stamp() : 0.0;
          if (state != GAMESTATE_RUNNING)
            return;

          // update AI visibility to player
          area.updateVisibility();
          if (dp)
            {
              var tVis = haxe.Timer.stamp();
              var tot = (tVis - t0) * 1000;
              // only log slow turns; break down + growth-suspect counts
              if (tot > 6.0)
                trace('[turn-perf] ' + Std.int(tot) + 'ms' +
                  ' area(ai)=' + Std.int((tArea - t0) * 1000) +
                  ' mgr=' + Std.int((tMgr - tArea) * 1000) +
                  ' goals=' + Std.int((tGoals - tMgr) * 1000) +
                  ' vis=' + Std.int((tVis - tGoals) * 1000) +
                  ' | ai=' + Lambda.count(area.getAllAI()) +
                  ' decals=' + area.dynamicDecalCount());
            }
        }

      else if (location == LOCATION_REGION)
        {
          region.turn();
          if (state != GAMESTATE_RUNNING)
            return;

          // goals turn
          goals.turn();
          if (state != GAMESTATE_RUNNING)
            return;
        }

      // mod event: turn fully processed (skipped on early-return abort above)
      ModEventRegistry.fire(ModEventRegistry.TURN_POST, {
        game: this,
        turn: turns,
      });
    }

// returns true when input should be blocked
  public inline function isInputLocked(): Bool
    {
      return state != GAMESTATE_RUNNING;
    }

// begins rebirth transition and shows the rebirth message
  public function beginRebirth(): Void
    {
      state = GAMESTATE_REBIRTH;

      // clear any active paths
      scene.area.clearPath(true);
      scene.region.clearPath(true);

      // rebirth target
      var ovumObj = region.getObjectsWithType('ovum')[0];
      var msgs = [
        T('I am reborn.'),
        T('I live again.'),
        T('Birth, death and rebirth. The purifying rhythm of the universe.'),
        T('I am alive. Alive.'),
      ];
      var msg: _MessageParams = {
        text: '<center>' + msgs[Std.random(msgs.length)] + '</center>',
        img: 'pedia/parasite'
      };

      // a mission area can't be left: reborn at its entrance. otherwise at the ovum in region mode
      if (player.inMissionArea())
        {
          var loc = area.entryLocation();
          playerArea.moveTo(loc.x, loc.y);
        }
      else
        {
          if (location == LOCATION_AREA)
            setLocation(LOCATION_REGION);
          playerRegion.moveTo(ovumObj.x, ovumObj.y, false);
        }

      // repaint scene and show message
      scene.updateCamera();
      updateHUD();
      message(msg);
      scene.sounds.play('parasite-rebirth');
    }

// ends rebirth and resumes gameplay
  public function endRebirth(): Void
    {
      state = GAMESTATE_RUNNING;
      player.rebirthPost();
      updateHUD();
    }

// game finish
// result - win, lose
// condition - noHost, etc
// if result is win, text is displayed
  static var deathText = [
    'noHost' => T('You cannot survive without a host for long.'),
    'noEnergy' => T('Your energy was completely depleted.'),
    'noHealth' => T("You have succumbed to injuries. It's not wise to go into the direct confrontation."),
    'habitatShock' => T('You have received your final shock from the habitat destruction.'),
    'corNefandum' => T('Cor Nefandum is destroyed. <span class=cult>Cultus Carnis</span> dies its final death.'),
  ];
  public function finish(p: _FinishParams)
    {
      state = GAMESTATE_FINISH;
      var finishText = '';

      // run is over: drop the exit-save so it can't be reloaded post-death
#if electron
      HostBridge.saveDelete(AUTOSAVE_SLOT);
#end

      // game lost
      if (p.result == 'lose')
        {
          log(T('You have lost the game.'));
          finishText = deathText[p.text];
#if demo
          if (p.text == 'demo')
            finishText = T('Demo finished.');
#end

          // parasite death
          scene.sounds.play('parasite-die');

          log(finishText);
        }
      else
        {
          log(T('You have completed the game.'));
          finishText = p.text;
          scene.sounds.play('game-win');
        }

      // mod event: let mods override finish-screen text/image before the UI
      // window is shown. payload is mutable; we read back text/img after fire
      var payload: Dynamic = {
        game: this,
        result: p.result,
        text: finishText,
        img: p.img,
        filter: p.filter,
      };
      ModEventRegistry.fire(ModEventRegistry.GAME_FINISH_PRE, payload);

      // add to event queue
      ui.event({
        type: UIEVENT_STATE,
        state: UISTATE_FINISH,
        obj: {
          result: p.result,
          text: payload.text,
          img: payload.img,
          filter: payload.filter,
        }
      });

      // update HUD info just in case
      updateHUD();
    }

// update HUD state from game state
  public inline function updateHUD()
    {
      ui.hud.update(); // update hud state
    }

// display text message in a window
  public function message(params: _MessageParams)
    {
      // set defaults
      if (params.col == null)
        params.col = 'message';
      if (params.title != null &&
          params.titleCol == null)
        params.titleCol = 'white';

      // add message to log
      log('<span class=narrative>' + Const.col(params.col, params.text) + '</span>');

      if (!importantMessagesEnabled)
        return;

      // add to event queue
      ui.event({
        type: UIEVENT_STATE,
        state: UISTATE_MESSAGE,
        obj: params
      });
    }

// add info about stat change to game log
  public inline function infoChange(name: String, mod: Float, val: Float)
    {
      info(name + ': ' + (mod > 0 ? '+' : '') + Const.round(mod) +
        ' = ' + Const.round(val));
    }


// add info entry to game log
  public inline function info(s: String)
    {
      if (config.extendedInfo)
        log(Const.small('INFO ' + s), COLOR_DEBUG);
    }

// return info-styled string
  public inline function infostr(s: String): String
    {
      if (config.extendedInfo)
        return Const.smalldebug(s);
      else return '';
    }

// add debug entry to game log
  public inline function debug(s: String)
    {
      if (Const.isDebug)
        log(Const.small('DEBUG ' + s), COLOR_DEBUG);
    }

// add narrative entry to game log
  public function narrative(s: String, ?col: _TextColor)
    {
      log('<span class=narrative>' + s + '</span>', col);
    }

// add system log entry to game log
  public function system(s: String)
    {
      log(Const.smallgray(s));
    }

// add entry to log (small and gray)
  public inline function logsg(arg)
    {
      log(Const.smallgray(arg));
    }

// add entry to log (small and hint)
  public inline function smallhint(arg)
    {
      log(Const.small(arg), COLOR_HINT);
    }

// add entry to game log
  public function log(s: String, ?col: _TextColor)
    {
      if (col == null)
        col = COLOR_DEFAULT;
//      Const.p(s);

      // called before init from config
      if (messageList == null)
        return;
      // sentences joined with a space: CJK full stops take none after them
      s = ~/([。！？])\s+/g.replace(s, '$1');

      // check for same message
      var last = messageList.last();
      if (last != null && last.msg == s)
        {
          last.cnt++;
          return;
        }

      // add message to the log and minilog
      var msg: _LogMessage = {
        msg: s,
        col: col,
        cnt: 1,
        turn: turns,
      };
      messageList.add(msg);
      if (messageList.length > 100)
        messageList.pop();
      hudMessageList.add(msg);
      if (hudMessageList.length > config.hudLogLines)
        hudMessageList.pop();

      // update HUD minilog display
      ui.hud.updateLog();
    }

// wrapper for logging failed action with sound/color
  public inline function actionFailed(msg: String)
    {
      log(msg, COLOR_HINT);
      scene.sounds.play('action-fail');
    }

// path movement/continuous actions
// called from timer
  public function update()
    {
      if (state != GAMESTATE_RUNNING)
        return;
      if (ui.hud.state == HUD_TARGETING)
        return;
      // path active, try to move on it
      var ret = false;
      if (location == LOCATION_AREA)
        {
          if (playerArea.path != null)
            ret = playerArea.nextPath();
          else if (playerArea.currentAction != null)
            ret = playerArea.nextAction();
        }
      else if (location == LOCATION_REGION &&
          playerRegion.target != null)
        ret = playerRegion.nextPath();

      if (ret)
        scene.updateCamera();
    }

// save current game into slot
  public function save(slotID: Int)
    {
      // isInited for the reason autosave records: a failed load leaves the game wiped but otherwise
      // looking like a running one, and a manual save then overwrites a slot with an empty world
      if (!isInited ||
          !isStarted ||
          state != GAMESTATE_RUNNING)
        {
          debug('Not in game.');
          return;
        }
      if (ui.hud.state == HUD_CHAT)
        {
          actionFailed(T('You cannot save during a conversation.'));
          return;
        }
      if (player.inMissionArea())
        {
          actionFailed(T('You cannot save your game during a mission.'));
          return;
        }
      if (player.saveDifficulty == UNSET)
        {
          // remember which slot this save targets; restored after the pick
          saveSlotPending = slotID;
          ui.event({
            type: UIEVENT_STATE,
            state: UISTATE_DIFFICULTY,
            obj: 'save'
          });
          return;
        }
      // NOOB save difficulty: unlimited saves (no cap, no decrement)
      if (player.saveDifficulty != NOOB &&
          player.vars.savesLeft < 1)
        {
          actionFailed(T('You cannot save anymore in this game.'));
          return;
        }
      if (player.saveDifficulty != NOOB)
        player.vars.savesLeft--;
      // SPOON: no saves limit
      if (config.spoonNoSavesLimit)
        player.vars.savesLeft = 999;
      Saver.save(this, slotID);
      if (player.saveDifficulty == NOOB)
        {
          log(T('Game saved to slot {slot}. Unlimited saves.', { slot: slotID }));
          return;
        }
      log(T('Game saved to slot {slot}. {n, plural, =0{No saves} =1{Last save} other{# saves}} remaining.', {
        slot: slotID,
        n: player.vars.savesLeft,
      }));
    }

// reserved autosave slot (exit-save safety net); manual slots are 1..MANUAL_SLOTS
  public static inline var AUTOSAVE_SLOT = 0;
  public static inline var MANUAL_SLOTS = 8;
  static inline var AUTOSAVE_THROTTLE = 20; // min turns between throttled autosaves

// autosave to the reserved slot (area enter/leave, quit). difficulty-independent:
// bypasses the savesLeft economy entirely so it works even on NOOB. throttled to
// AUTOSAVE_THROTTLE turns unless force=true (quit). respects the same
// not-allowed-to-save states as manual save (mission/chat/not-running).
  public function autosave(force: Bool = false)
    {
      // isInited is the WIPED-GAME guard and it is the one that matters here. Loader.load calls
      // restartPre() before it reads the file, which clears isInited and tears the world down, and
      // a load that then fails leaves the game sitting there wiped — still isStarted, still
      // GAMESTATE_RUNNING, so every other test below passes. The next autosave then wrote an EMPTY
      // world over the reserved slot and destroyed the save the failed load had been reading. A
      // successful load restores isInited from the save itself, so nothing legitimate is blocked --
      // and so does a load that throws partway, which is why Loader.load clears it again on failure
      if (!canAutosave())
        return;
      if (!force &&
          turns - lastAutosaveTurn < AUTOSAVE_THROTTLE)
        return;
      Saver.save(this, AUTOSAVE_SLOT);
      lastAutosaveTurn = turns;
      log(T('Autosaved.'), COLOR_HINT);
    }

// check if an autosave can be written now: an initialised running game, outside chat and mission areas
  public function canAutosave(): Bool
    {
      return (isInited &&
        isStarted &&
        state == GAMESTATE_RUNNING &&
        ui.hud.state != HUD_CHAT &&
        !player.inMissionArea());
    }

// check if save exists
  public function saveExists(slotID: Int): Bool
    {
      return Saver.exists(slotID);
    }

// load current game from slot
  public function load(slotID: Int)
    {
      // if save's mod snapshot differs from currently-enabled set, prompt user before destructive load.
      var saveMods = Loader.peekActiveMods(slotID);
      var warnings = mods.ModRegistry.diffSaveMods(saveMods);
      if (warnings.length == 0)
        {
          // only on a load that actually restored a game graph — see Loader.load's return
          if (Loader.load(this, slotID))
            applyLoaded();
          else backToMenu();
          return;
        }

      // build warning message
      var buf = new StringBuf();
      buf.add(T('This save was made with a different mod set:') + '<br><br>');
      for (w in warnings)
        {
          if (w.kind == 'missing')
            buf.add(Const.smallgray(T('- <b>{mod} v{version}</b> was active when saved but is no longer enabled', {
              mod: w.id,
              version: w.saveVersion,
            }) + '<br>'));
          else if (w.kind == 'added')
            buf.add(Const.smallgray(T('- <b>{mod} v{version}</b> is now enabled but was not when saved', {
              mod: w.id,
              version: w.activeVersion,
            }) + '<br>'));
          else if (w.kind == 'mismatch')
            buf.add(Const.smallgray(T('- <b>{mod}</b> version differs: save v{saveVersion}, active v{activeVersion}', {
              mod: w.id,
              saveVersion: w.saveVersion,
              activeVersion: w.activeVersion,
            }) + '<br>'));
        }
      buf.add('<br>' + T('State may be inconsistent or load may fail. Load anyway?'));
      var self = this;
      ui.event({
        type: UIEVENT_STATE,
        state: UISTATE_YESNO,
        obj: {
          text: buf.toString(),
          func: function(yes: Bool) {
            if (!yes)
              {
                // a cancelled boot load has no world to return to: the caller already closed
                // the menu
                if (!self.isStarted)
                  self.backToMenu();
                return;
              }
            if (Loader.load(self, slotID))
              self.applyLoaded();
            else self.backToMenu();
          }
        }
      });
    }

// back to the main menu as a game not started: after a cancelled boot load, and after a failed load,
// which has already wiped the game (Loader.load calls restartPre first) so the next HUD update would
// read the missing area. the menu opens a tick later, after a YesNo's dismiss() has closed its dialog
  function backToMenu()
    {
      isStarted = false;
      var self = this;
      js.Browser.window.setTimeout(function() {
        self.ui.canvas.style.visibility = 'hidden';
        self.ui.state = UISTATE_MAINMENU;
      }, 0);
    }

// post-load HUD refresh shared by both sync and deferred load paths
  function applyLoaded()
    {
      // a loaded game is a started game (isStarted is not persisted); without this
      // the main menu's ESC-to-close is suppressed after loading (treated as boot menu)
      isStarted = true;
      ui.hud.goals.rebuild(); // resync goal rows to the loaded model (no animation)
      ui.hud.update();
      // the 3D view is keyed on the shown area's ID, and a load hands back the same IDs attached to
      // brand new AreaGames — so it has to be told, or it keeps the previous save's geometry
      scene.forget3D();
      // first area render is the LAST act of load (like New Game's restart): draw3D's
      // fader.cover defers the heavy 3D build on its own timer, so the black cover paints
      // fully before the build stalls the thread. (the mid-load 3D draw was removed from
      // Loader so this is the first — and only — 3D area entry.)
      scene.updateCamera();
    }

#if demo
// finish the demo
  public function finishDemo()
    {
      message({
        text: T('Thank you for playing the demo! You can restart the game now and play it to this point again but to progress further you will need to buy the full game.'),
        img: 'event/sandbox'
      });
      ui.event({
        type: UIEVENT_FINISH,
        state: null,
        obj: {
          result: 'lose',
          condition: 'demo',
        }
      });
    }
#end

// create AI by type (similar to AreaGame.spawnAI but doesn't add to area)
  public function createAI(type: String, x: Int, y: Int): AI
    {
      var ai: AI = null;
      if (type == 'agent')
        ai = new AgentAI(this, x, y);
      else if (type == 'blackops')
        ai = new BlackopsAI(this, x, y);
      else if (type == 'bum' || type == 'hobo')
        ai = new BumAI(this, x, y);
      else if (type == 'civilian' || type == 'civ')
        ai = new CivilianAI(this, x, y);
      else if (type == 'corpo')
        ai = new CorpoAI(this, x, y);
      else if (type == 'firmus')
        ai = new FirmusCustosAI(this, x, y);
      else if (type == 'mordax')
        ai = new MordaxCustosAI(this, x, y);
      else if (type == 'choirOfDiscord' ||
          type == 'choir' ||
          type == 'choir of discord')
        ai = new ChoirOfDiscord(this, x, y);
      else if (type == 'dog')
        ai = new DogAI(this, x, y);
      else if (type == 'police' || type == 'cop')
        ai = new PoliceAI(this, x, y);
      else if (type == 'officer')
        ai = new OfficerAI(this, x, y);
      else if (type == 'prostitute' || type == 'pro')
        ai = new ProstituteAI(this, x, y);
      else if (type == 'security' || type == 'sec')
        ai = new SecurityAI(this, x, y);
      else if (type == 'scientist' || type == 'sci')
        ai = new ScientistAI(this, x, y);
      else if (type == 'librarian')
        ai = new LibrarianAI(this, x, y);
      else if (type == 'smiler')
        ai = new SmilerAI(this, x, y);
      else if (type == 'soldier')
        ai = new SoldierAI(this, x, y);
      else if (type == 'team')
        ai = new TeamMemberAI(this, x, y);
      else if (type == 'thug')
        ai = new ThugAI(this, x, y);
      else
        {
          // fall through to mod-registered AI types (api.registerAI)
          var cls = mods.ModContentRegistry.aiTypes.get(type);
          if (cls == null)
            throw 'createAI(): AI type [' + type + '] unknown';
          ai = Type.createInstance(cls, [this, x, y]);
        }
      return ai;
    }

  function toString()
    {
      return 'game';
    }
}
