// state (area mode)

package game;

import ai.*;
import entities.PlayerEntity;
import objects.AreaObject;
import objects.base.RivalBaseOrganObject;
import const.*;
import __Math;
import l10n.Loc;

class PlayerArea extends _SaveObject
{
  static var _ignoredFields = [
    'player', 'entity', 'actionTS',
    'currentAction', 'attachHost',
    'isCultLeaveConfirmed',
  ];
  var game: Game; // game state link
  var player: Player; // state link

  // how far a host sees, in tiles
  public static inline var SIGHT = 20;

  public var entity: PlayerEntity; // player ui entity
  public var x: Int; // x,y on grid
  public var y: Int;
  public var ap: Int; // player action points (2 per turn)
  var knownObjects: List<String>; // list of known area object types
  var state(get, set): _PlayerState; // state link
  public var path(default, null): Array<aPath.Node>; // current player path
  var actionTS: Float; // last time player moved on a path/did action
  public var currentAction(default, null): _PlayerAction; // current continuous action
  var isCultLeaveConfirmed: Bool; // confirmed leaving followers in combat
  public var hiddenIn: Int; // id of the object the parasite hides inside (objects.Dumpster), -1 none

  // state "parasite"

  // state "attach"
  var attachHostID: Int;
  public var attachHost: AI; // host player is attached to
  public var attachHold(default, set): Int; // hold strength


  public function new(g: Game)
    {
      game = g;
      player = game.player;
      path = null;
      actionTS = 0;
      currentAction = null;
      isCultLeaveConfirmed = false;
      x = 0;
      y = 0;
      ap = 2;
      attachHold = 0;
      attachHost = null;
      attachHostID = -1;
      hiddenIn = -1;
      knownObjects = new List<String>();
      knownObjects.add('body');
      knownObjects.add('pickup');
      knownObjects.add('habitat');
      knownObjects.add('nutrients');
      entity = new PlayerEntity(game, x, y);
    }

// called before loading: this object outlives a load, so a save made before hiding existed must
// not inherit the current session's hiding place
  public function init()
    {
      hiddenIn = -1;
    }

// called post-loading game
  public function loadPost()
    {
      if (state == PLR_STATE_ATTACHED &&
          attachHostID >= 0)
        {
          attachHost = game.area.getAIByID(attachHostID);
          attachHost.updateMask(Const.FRAME_MASK_ATTACHED);
        }
      entity.setPosition(x, y);
    }

// end of turn for player (in area mode)
  public function turn()
    {
      // these can only happen in area mode
      // (region mode will throw player in area mode before that)

      // state: host (we might lose it if energy drops to zero earlier)
      if (state == PLR_STATE_HOST)
        {
          // control grows while in habitat
          if (game.area.isHabitat)
            player.hostControl++;

          // also when player has dopamine control
          else if (player.evolutionManager.getLevel(IMP_DOPAMINE) > 0)
            player.hostControl += 5;

          // also when player has consent
          else if (player.host.chat.consent >= 100)
            player.hostControl++;

          else player.hostControl--;

          if (player.hostControl <= 0)
            {
              player.host.onDetach('default');
              onDetach();

              log(T("You've lost control of the host."));
            }
        }

      ap = 2;
    }


// does player know about this object?
  public inline function knowsObject(id: String): Bool
    {
      return (Lambda.has(knownObjects, id));
    }


// ==============================   ACTIONS   =======================================


// get actions list (area mode)
  public function updateActionList()
    {
      // hiding inside an object: climbing out is all there is (the HUD adds Wait on its own)
      if (isHidden())
        {
          game.ui.hud.addAction({
            id: 'climbOut',
            type: ACTION_AREA,
            name: T('Climb out'),
            energy: 0,
          });
          return;
        }

      var base = (game.cults.length > 0 ? game.cults[0].base : null);
      if (base != null &&
          game.area.isHabitat &&
          base.areaID == game.area.id &&
          !game.area.isMissionArea())
        game.ui.hud.addKeyAction({
          id: 'forma',
          type: ACTION_AREA,
          name: T('Forma'),
          energy: 0,
          isVirtual: true,
          key: 'f'
        });

      if (state == PLR_STATE_PARASITE)
        {
          if (game.area.hasAI(x, y))
            game.ui.hud.addAction({
              id: 'attachHost',
              type: ACTION_AREA,
              name: T('Attach To Host'),
              energy: 0
            });
        }

      // parasite is attached to host
      else if (state == PLR_STATE_ATTACHED)
        {
          if (attachHold >= 90)
            game.ui.hud.addAction({
              id: 'invadeHost',
              type: ACTION_AREA,
              name: T('Invade Host'),
              energy: 10
            });
          if (attachHold < 90)
            game.ui.hud.addAction({
              id: 'hardenGrip',
              type: ACTION_AREA,
              name: T('Harden Grip'),
              canRepeat: true,
              energy: 5
            });
          if (game.player.energy <= 30)
            game.ui.hud.addAction({
              id: 'invadeEarly',
              type: ACTION_AREA,
              name: T('Early Invasion'),
              energy: 1
            });
        }

      // parasite in control of host
      else if (state == PLR_STATE_HOST)
        {
          if (player.hostControl < 100)
            game.ui.hud.addAction({
              id: 'reinforceControl',
              type: ACTION_AREA,
              name: T('Reinforce Control'),
              canRepeat: true,
              energy: 5
            });
          // add converse action
          game.player.chat.addConverseAction();

          // organ-based actions
          player.host.organs.updateActionList();

          // evolution manager actions
          player.evolutionManager.updateActionList();

          // host-specific actions
          player.host.updateActionList();

          // inventory items-based actions
          player.host.inventory.updateActionList();

          game.ui.hud.addKeyAction({
            id: 'leaveHost',
            type: ACTION_AREA,
            name: T('Leave host'),
            key: 'x'
          });

          // improvement actions
          for (imp in player.evolutionManager)
            {
              var info = imp.info;
              if (info.action != null)
                game.ui.hud.addAction(info.action);
            }
        }

      // area object actions - need to learn about objects
//      var olist = game.area.getObjectsAt(x, y);
      // THE EIGHT NEIGHBOURS AND NOT THE FOUR. getObjectsInRadius is euclidean, so a radius of 1
      // was the compass cells alone and a diagonal (distance squared 2) fell outside it — which
      // left the crash-landing scenario's console and slots, standing on the study pad's four
      // unwalkable CORNERS, activatable from nowhere at all. No integer radius is sqrt(2), so it is
      // asked at 2 and narrowed to chebyshev below
      var olist = game.area.getObjectsInRadius(x, y, 2, false);
      if (olist != null && game.goals.completed(GOAL_PROBE_BRAIN))
        for (o in olist)
          {
            // the radius-2 overshoot: a knight's move and a two-cell step are not "next to"
            if (Std.int(Math.max(Math.abs(o.x - x), Math.abs(o.y - y))) > 1)
              continue;
            // check if object is near and can be activated when near
            if ((o.x != x || o.y != y) && !o.canActivateNear())
              continue;
            // player does not know what this is, cannot activate it
            if (state == PLR_STATE_HOST &&
                !o.known() &&
                player.host.isHuman &&
                game.player.vars.objectsEnabled)
              game.ui.hud.addAction({
                id: 'learnObject',
                type: ACTION_AREA,
                name: T('Learn About Object'),
                energy: 10,
                isAgreeable: true,
                obj: o,
              });
            // object known - add all actions defined by object. item-pickup actions (body
            // loot, loose pickups) are grouped into one action / submenu after the loop
            else if (o.known())
              o.updateActionList();
          }

      // gettable items on the player's tile: one -> a single Get action (as before);
      // several -> one action that opens the pickup submenu (full list)
      var items = getTileItemActions();
      if (items.length == 1)
        game.ui.hud.addAction(items[0]);
      else if (items.length > 1)
        game.ui.hud.addAction({
          id: 'pickupMenu',
          type: ACTION_AREA,
          name: T('Pick up items… {count}', { count: Const.col('inventory-item', '(' + items.length + ')') }),
          isVirtual: true,
        });

      // leave area action
      if (canLeaveArea())
        game.ui.hud.addAction({
          id: 'leaveArea',
          type: ACTION_AREA,
          name: T('Leave Area'),
          energy: 0
        });

      // mod-registered area actions (api.registerAreaAction)
      for (fn in mods.ModContentRegistry.areaActions)
        fn(game);
    }

// do a player action
// action energy availability is checked when the list is formed
// all item-pickup actions offered by objects on the player's own tile (body loot + loose
// pickups), plus those of a pickup next to it that is worked from beside it. used both to group them (one Get vs submenu) and to fill the open submenu
  public function getTileItemActions(): Array<_PlayerAction>
    {
      // no known() gate: unknown items are grabbable too (they show as their unknown name,
      // same as loot on a searched body). each object's getItemActions() applies its own rule
      var list: Array<_PlayerAction> = [];
      // a pickup that is worked from BESIDE it counts too: a clue document or a ship part lying on a
      // lab table sits on a tile nobody can stand on. the radius-2 + chebyshev pair is the object
      // loop's own, for its own reason (no integer radius reaches the diagonals alone)
      for (o in game.area.getObjectsInRadius(x, y, 2, false))
        {
          if (Std.int(Math.max(Math.abs(o.x - x), Math.abs(o.y - y))) > 1 ||
              ((o.x != x || o.y != y) && !o.canActivateNear()))
            continue;
          for (a in o.getItemActions())
            list.push(a);
        }
      return list;
    }

  public function action(action: _PlayerAction)
    {
      // restart
      if (action.id == 'restart')
        {
          game.restart();
          return;
        }

      var ret = true;
      // cannot do some actions while in paralysis
      if ((action.type == ACTION_OBJECT || action.id == 'leaveArea') &&
          hostHeld())
        {
          game.updateHUD();
          return;
        }

      // direct action callback
      if (action.f != null)
        action.f();
      // area object action
      else if (action.type == ACTION_OBJECT)
        {
          var ao: AreaObject = action.obj;
          ret = ao.action(action);
        }
      // host organ-based action
      else if (action.type == ACTION_ORGAN)
        ret = player.host.organs.areaAction(action);
      // host-specific action (dog bark)
      else if (action.type == ACTION_HOST)
        player.host.action(action);
      // evolution manager action
      else if (action.type == ACTION_EVOLUTION)
        ret = player.evolutionManager.action(action);
      // harden grip on the victim
      else if (action.id == 'hardenGrip')
        hardenGripAction();
      // attach host
      else if (action.id == 'attachHost')
        {
          var ai = game.area.getAI(x, y);
          ret = attachToHostAction(ai);

          game.updateHUD();
        }
      // invade host
      else if (action.id == 'invadeHost')
        invadeHostAction(false);
      // invade host early
      else if (action.id == 'invadeEarly')
        invadeEarlyAction();
      // try to reinforce control over host
      else if (action.id == 'reinforceControl')
        reinforceControlAction();
      // try to leave current host
      else if (action.id == 'leaveHost')
        {
          log(T('You release the host.'));
          leaveHostAction('default');
        }
      // probe host brain
      else if (action.id == 'probeBrain')
        probeBrainAction();
      // plant false memories
      else if (action.id == 'plantMemories')
        ret = plantMemoriesAction();
      // open the ground-items submenu (several pickups on the tile)
      else if (action.id == 'pickupMenu')
        {
          game.ui.hud.pickupFrom = null;
          game.ui.hud.state = HUD_PICKUP_MENU;
          game.updateHUD();
        }
      // close the ground-items submenu (Back)
      else if (action.id == 'pickupMenu.abort')
        {
          game.ui.hud.state = HUD_DEFAULT;
          game.updateHUD();
        }
      // learn about object
      else if (action.id == 'learnObject')
        learnObjectAction(action.obj);
      // enter forma
      else if (action.id == 'forma')
        {
          var base = game.cults[0].base;
          base.cursorX = x;
          base.cursorY = y;
          game.ui.hud.state = HUD_BASE_BUILDING;
          // the far camera frames the whole habitat, so the cursor cannot walk off screen
          game.scene.view3d.setTactical(true);
          game.updateHUD();
          game.scene.mouse.update(true);
        }
      // try to leave area
      else if (action.id == 'leaveArea')
        ret = leaveAreaAction(action);
      // climb out of the hiding place
      else if (action.id == 'climbOut')
        ret = climbOutAction();
      // wait
      else if (action.id == 'skipTurn')
        game.turn();
      else if (action.id == 'converseHost')
        player.chat.start(player.host);
      else if (action.id == 'converseMenu')
        game.ui.hud.state = HUD_CONVERSE_MENU;
      else if (action.id == 'converseMenu.chat')
        player.chat.start(action.obj);

      // virtual actions do not pass time
      if (action.isVirtual)
        {
          game.updateHUD();
          return;
        }
      // action interrupted for some reason
      if (!ret)
        return;

      player.actionEnergy(action); // spend energy
      actionPost(); // post-action call
    }

// post-action call: remove AP and new turn
  public function actionPost()
    {
      // host death
      if (state == PLR_STATE_HOST &&
          (player.host.state == AI_STATE_DEAD ||
           player.host.energy <= 0))
        {
          game.player.onHostDeath(T('Your host has expired. You have to find a new one.'));

          // close window just in case
          if (game.ui.state != UISTATE_MESSAGE)
            game.ui.state = UISTATE_DEFAULT;
        }

      // parasite could also be dead
      if (state == PLR_STATE_PARASITE && player.energy <= 0)
        {
          game.player.death('noHost');
          return;
        }

      else if (state == PLR_STATE_ATTACHED && player.energy <= 0)
        {
          game.player.death('noEnergy');
          return;
        }

      else if (player.health <= 0)
        {
          game.player.death('noHealth');
          return;
        }

      // fix for when player enters sewers and host dies
      // we need to recheck player icon
      if (game.location == LOCATION_REGION)
        game.scene.region.show();

      // remove 1 AP
      ap--;
      if (ap > 0)
        {
          // update AI and cell visibility to player
          if (game.location == LOCATION_AREA)
            game.area.updateVisibility();

          // update HUD info
          game.updateHUD();

          return;
        }

      // new turn and update visibility (only if still in area mode)
      if (game.location == LOCATION_AREA)
        {
          game.turn();

          // update AI and cell visibility to player
          game.area.updateVisibility();
        }

      // update HUD info
      game.updateHUD();
    }


// fails the action and returns true while the host is paralyzed or asleep
  function hostHeld(): Bool
    {
      if (state != PLR_STATE_HOST)
        return false;
      if (player.host.effects.has(EFFECT_PARALYSIS))
        game.actionFailed(T('Your host is paralyzed.'));
      else if (player.host.effects.has(EFFECT_SLEEP))
        game.actionFailed(T('Your host is asleep.'));
      else return false;
      return true;
    }

// action: move player by dx,dy
  public function moveAction(dx: Int, dy: Int): Bool
    {
      // cannot move while in paralysis or asleep
      if (hostHeld())
        return false;

      // try to move to the new location
      return moveBy(dx, dy);
    }


// frob the AI - atm just attach to host as a parasite
  function frobAIAction(ai: AI): Bool
    {
      var ret = false;

      // attach to new host
      if (state == PLR_STATE_PARASITE)
        {
          ret = attachToHostAction(ai);
        }

      // push past AI
      else if (state == PLR_STATE_HOST)
        {
          if (ai.state == AI_STATE_PRESERVED)
            {
              log(T('Your host is unable to budge {ai:the}.', { ai: ai }));
              return true;
            }
          // opposing strength check
          if (!__Math.opposingAttr(player.host.strength, ai.strength, 'strength'))
            {
              log(T('Your host does not manage to push past {ai:the}.', { ai: ai }));
              return true;
            }

          var newx = ai.x, newy = ai.y;
          ai.setPosition(x, y, true);
          // the AI takes its own turn later this same action; if it steps further away the
          // renderer sees a 2-cell net jump and would snap (teleport). flag the slide so it
          // animates the contiguous move instead
          ai.entity.slideNoSnap = true;
          moveTo(newx, newy);
          log(T('Your host pushes past {ai:the}.', { ai: ai }));
          ret = true;
        }

      return ret;
    }


// debug action: attach and invade
  public function debugAttachAndInvadeAction(ai: AI)
    {
      attachToHostAction(ai);
      attachHold = 100;
      invadeHostAction(false);
    }


// get current player weapon
  public function getCurrentWeapon()
    {
      // get current weapon
      var item: _Item = null;
      var info: ItemInfo = null;

      // check if player has active weapon
      var inventory = player.host.inventory;
      if (inventory.weaponID != null &&
          inventory.has(inventory.weaponID))
        item = inventory.get(inventory.weaponID);

      // no active weapon, just get first weapon player knows how to use
      if (item == null)
        for (ii in inventory)
          if (ii.info.weapon != null &&
              player.knowsItem(ii.id))
            {
              item = ii;
              break;
            }

      // use animal attack
      if (!player.host.isHuman)
        info = ItemsConst.getInfo('animal');
      // use fists
      else if (item == null)
        info = ItemsConst.getInfo('fists');
      else info = item.info;

      return info.weapon;
    }


// get first known melee weapon from inventory
  public function getKnownMeleeWeapon(): _Item
    {
      for (item in player.host.inventory)
        if (item.info.weapon != null &&
            !item.info.weapon.isRanged &&
            player.knowsItem(item.id))
          return item;

      return null;
    }


// action: attack this target wrapper
  public function attackTargetAction(target: AttackTarget,
      ?preferMelee: Bool = false)
    {
      switch (target.type)
        {
          case TARGET_AI:
            attackAction(target.ai, preferMelee);
          case TARGET_OBJECT:
            attackObjectAction(target.obj, preferMelee);
          default:
        }
    }

// action: attack this ai
  public function attackAction(ai: AI, ?preferMelee: Bool = false)
    {
      // not in a host mode
      if (state != PLR_STATE_HOST)
        return;

      // cannot attack when paralyzed or asleep
      if (hostHeld())
        return;

      // check if player can see that spot
      if (!game.area.isVisible(x, y, ai.x, ai.y))
        return;

      // use common attack routine
      var target: AttackTarget = {
        game: game,
        type: TARGET_AI,
        ai: ai,
      };

      var inventory = player.host.inventory;
      inventory.forceMelee = preferMelee;
      CommonLogic.logicAttack(Attacker.fromAI(game, player.host, true), target);
      inventory.forceMelee = false;

      actionPost(); // post-action call
    }

// action: attack this object
  public function attackObjectAction(obj: AreaObject, ?preferMelee: Bool = false)
    {
      // not in a host mode
      if (state != PLR_STATE_HOST)
        return;

      // cannot attack when paralyzed or asleep
      if (hostHeld())
        return;

      // check if player can see that spot
      if (!game.area.isVisible(x, y, obj.x, obj.y))
        return;
      if (!obj.isAttackableByFriend())
        return;

      var inventory = player.host.inventory;
      inventory.forceMelee = preferMelee;
      var weapon = player.host.getCurrentWeaponItemInfo().weapon;
      if (!weapon.isRanged &&
          !isNearObject(obj))
        {
          if (Std.isOfType(obj, RivalBaseOrganObject))
            {
              var rivalObj: RivalBaseOrganObject = cast obj;
              var attackPart = rivalObj.getAttackPartNear(x, y);
              if (attackPart != null)
                obj = attackPart;
            }
          if (!isNearObject(obj))
            {
              inventory.forceMelee = false;
              return;
            }
        }

      // use common attack routine
      var target: AttackTarget = {
        game: game,
        type: TARGET_OBJECT,
        ai: null,
        obj: obj,
      };

      CommonLogic.logicAttack(Attacker.fromAI(game, player.host, true), target);
      inventory.forceMelee = false;

      actionPost(); // post-action call
    }

// checks whether player is near object tile
  inline function isNearObject(obj: AreaObject): Bool
    {
      return (Math.abs(obj.x - x) <= 1 && Math.abs(obj.y - y) <= 1);
    }


// action: attach to host
  function attachToHostAction(ai: AI): Bool
    {
      // armor protection
      if (ai.inventory.clothing.info.armor != null &&
          !ai.inventory.clothing.info.armor.canAttach)
        {
          game.actionFailed(T('You cannot attach to this host due to its clothing.'));
          return false;
        }
      if (!ai.canAttach())
        {
          game.actionFailed(T('You cannot attach to this host.'));
          return false;
        }

      // check for pre-attach hook
      if (!ai.attachPre())
        return false;

      // move to the same spot as AI
      moveTo(ai.x, ai.y);

      // set starting attach parameters
      state = PLR_STATE_ATTACHED;
      attachHost = ai;
      attachHostID = ai.id;

      if (ai.isAgreeable())
        {
          attachHold = 99;
          log(T('The host is agreeable to your actions.'));
        }
      else if (ai.state == AI_STATE_PRESERVED)
        {
          attachHold = 99;
          log(T('You smoothly attach to the preserved host.'));
        }
      else
        {
          // improv: attach efficiency
          var params = player.evolutionManager.getParams(IMP_ATTACH);
          attachHold = params.attachHoldBase;
          log(T('You have managed to attach to the host.'));
        }

      game.profile.addPediaArticle('hostInvading');
      // the 3D leap plays the attach sound on landing; play it here only when that view
      // isn't running (other area types / debug) so it isn't doubled or lost
      if (!game.scene.view3d.running)
        game.scene.sounds.play('parasite-attach');
      ai.onAttach(); // callback to AI

      return true;
    }


// action: harden grip when attached to host
  function hardenGripAction()
    {
      log(T('You harden your grip on the host.'));

      // 3D view: parasite + host shake against each other (the struggle)
      game.scene.view3d.playGripStruggle(entity, attachHost.entity);

      // improv: harden grip bonus
      var params = player.evolutionManager.getParams(IMP_HARDEN_GRIP);

      var tmp = params.attachHoldBase;

      // effect: paralysis or sleep
      if (!attachHost.effects.has(EFFECT_PARALYSIS) &&
          !attachHost.effects.has(EFFECT_SLEEP))
        tmp -= Std.int(attachHost.strength / 2);

      attachHold += tmp;
    }


// action: try to invade this AI host early
  function invadeEarlyAction()
    {
      // calculate and roll chance
      var chance = attachHold;
      if (game.player.difficulty == HARD)
        chance -= 20;
      else if (game.player.difficulty == NORMAL)
        chance -= 10;
      else if (game.player.difficulty == EASY)
        chance -= 10;
      if (chance < 5)
        chance = 5;
      if (chance > 90)
        chance = 90;
      var roll = Std.random(100);
      game.info('invade early, ' + chance + '% (roll: ' + roll + '), ' +
        (roll <= chance ? 'success' : 'fail'));
      if (roll > chance)
        {
          player.health -= 2;
          log(T('The host wrestles with you frantically, injuring you in the process.'));
          return;
        }
      player.health -= 1;
      if (player.health == 0)
        {
          log(T('The host violently wrestles with you which results in a fatal injury.'));
          return;
        }
      log(T('Your proboscis painfully penetrates the warm flesh. You are now in control of the host.'));
      invadeHostAction(true);
    }

// action: try to invade this AI host
  function invadeHostAction(fromInvadeEarly: Bool)
    {
      // when player health drops to 0 during invadeEarlyAction,
      // the health setter triggers death() which calls detachAction()
      // and clears attachHost before we get here
      if (attachHost == null)
        return;
      if (!fromInvadeEarly)
        log(T('Your proboscis penetrates the warm flesh. You are now in control of the host.'));
      game.scene.sounds.play('parasite-invade');

      // save AI link
      player.host = attachHost;
      player.hostID = attachHostID;
      player.hostControl = Player.HOST_CONTROL_BASE;
      if (attachHost.hasTrait(TRAIT_ASSIMILATED) ||
          attachHost.isAgreeable())
        player.hostControl = Player.HOST_CONTROL_ASSIMILATED;
      attachHost = null;
      attachHostID = -1;
      player.host.onInvadeWrapped(); // notify ai

      // disable evolution for dogs - they can die in the same turn
      if (!player.host.isHuman)
        game.player.evolutionManager.stop();

      // set state
      state = PLR_STATE_HOST;

      // update AI visibility to player
      game.area.updateVisibility();

      // goal completed: host invaded
      game.goals.complete(GOAL_INVADE_HOST);

      // goal completed: human host invaded
      if (player.host.isHuman)
        game.goals.complete(GOAL_INVADE_HUMAN);
      game.profile.addPediaArticle('hudInfoHost');
    }


// action: try to reinforce control over host
  function reinforceControlAction()
    {
      log(T('You reinforce mental control over the host.'));

      // improv: control efficiency
      var params = player.evolutionManager.getParams(IMP_REINFORCE);
      player.hostControl += params.reinforceControlBase -
        Std.int(player.host.psyche / 2);
    }


// action: try to leave this AI host
// NOTE: also called from preservator
  public function leaveHostAction(src: String)
    {
      player.host.onDetach(src);
      onDetach();
    }

// check if current habitat has a habitat exit object
  function hasHabitatExit(): Bool
    {
      if (!game.area.isHabitat)
        return false;

      for (o in game.area.getObjects())
        if (o.type == 'habitat_exit')
          return true;
      return false;
    }

// check if player can leave current area from the HUD
// NOTE: this is for displaying the leave area action, the actual checks are done in leaveAreaAction and can be different
  function canLeaveArea(): Bool
    {
      // a military base is left on foot from outside its fence (shown even while the soldiers are
      // alerted, so leaveAreaAction can say why it refuses; inside it would only clutter the list)
      if (game.area.typeID == AREA_MILITARY_BASE)
        return state != PLR_STATE_ATTACHED &&
          game.area.isOutsideBase(x, y);
      return state != PLR_STATE_ATTACHED &&
        !game.area.info.isInhabited &&
        (!game.area.isHabitat || !hasHabitatExit());
    }

// action: leave area
  public function leaveAreaAction(action: _PlayerAction): Bool
    {
      // special checks for habitat
      if (game.area.typeID == AREA_HABITAT)
        {
          var skipOutsiderCheck = false;
          if (game.group.team != null)
            {
              var leaveHabitat = game.group.team.leaveHabitat();
              if (!leaveHabitat.canLeave)
                return false;
              skipOutsiderCheck = leaveHabitat.skipOutsiderCheck;
            }

          // no free AI allowed with some exceptions
          if (!skipOutsiderCheck &&
              game.area.hasAnyAI())
            {
              // preserved AI are allowed, and so are the custodes: they guard the base and stay; the player's
              // own cultists are no outsiders, they leave with the player like from any area
              var ok = true;
              for (ai in game.area.getAllAI())
                if (ai.state != AI_STATE_PRESERVED &&
                    ai.state != AI_STATE_HOST &&
                    !ai.isCustos &&
                    !ai.isPlayerCultist())
                  {
                    ok = false;
                    break;
                  }
              if (!ok)
                {
                  game.actionFailed(T('You cannot leave the habitat with outsiders in it!'));
                  return false;
                }
            }

          // no leaving with any construction molds
          if (state == PLR_STATE_HOST &&
              player.host.organs.hasMold())
            {
              game.actionFailed(T('You cannot leave the habitat with a mold.'));
              return false;
            }
        }
      // and out of a military base only from outside the fence, unseen
      if (game.area.typeID == AREA_MILITARY_BASE &&
          !game.area.canLeaveBase(x, y))
        {
          game.actionFailed(game.area.isOutsideBase(x, y) ?
            T('You cannot slip away while the soldiers are alerted.') :
            T('You have to get outside the fence first.'));
          return false;
        }
      if (!game.area.canLeave())
        return false;
      if (!cultLeavePre(action))
        return false;

      log(T('You leave the area.'));
      path = null; // clear path
      game.turns++; // manually increase number of turns
      game.setLocation(LOCATION_REGION);
      return true;
    }

// handles player cult danger before leaving area
  public function cultLeavePre(action: _PlayerAction): Bool
    {
      var cult = game.cults[0];
      if (!cult.hasFollowersInCombatArea())
        return true;
      if (isCultLeaveConfirmed)
        {
          cult.leavePre();
          return true;
        }

      game.ui.event({
        type: UIEVENT_STATE,
        state: UISTATE_YESNO,
        obj: {
          text: Const.col('cult', T('There are followers still in combat. If you leave now, they may die. Leave anyway?')),
          func: function(yes: Bool) {
            if (!yes)
              return;
            isCultLeaveConfirmed = true;
            game.playerArea.action(action);
            isCultLeaveConfirmed = false;
          }
        }
      });
      return false;
    }


// action: remove attached parasite from host
  public function detachAction()
    {
      attachHost.parasiteAttached = false;
      if (attachHost.entity != null)
        attachHost.entity.setMask(-1);
      onDetach();

      log(T('You detach from the potential host.'));
    }

// updates probe brain action color
  public function getProbeBrainActionName()
    {
      var col = 'white';
      if (player.host.isHuman)
        {
          var params: Dynamic =
            player.evolutionManager.getParams(IMP_BRAIN_PROBE);
          if (player.host.isNPC &&
              !player.host.npc.memoryKnown)
            col = 'timeline';
          else if (player.host.chat.clues > 0)
            col = 'timeline';
          else if (player.vars.skillsEnabled &&
              params.hostSkillsMod > 0)
            {
              var hostSkill = player.host.skills.getRandomLearnableSkill();
              if (hostSkill != null)
                col = 'skill-title';
            }
        }
      return Const.col(col, T('Probe brain'));
    }

// action: probe host brain
  function probeBrainAction()
    {
      // animals do not have any useful memories
      if (!player.host.isHuman)
        {
          game.actionFailed(T('This host is not intelligent enough.'));
          return;
        }

      log(T('You probe the brain of the host and learn its contents. The host grows weaker.'));
      game.scene.sounds.play('action-probe');

      // skills and knowledge
      var params: Dynamic = player.evolutionManager.getParams(IMP_BRAIN_PROBE);
      if (player.vars.skillsEnabled)
        {
          // can access skills from level 2
          if (params.hostSkillsMod > 0)
            accessSkillsAction(params.hostSkillsMod);

          // can access attributes and traits on level 3
          if (params.hostAttrsMod > 0 &&
              !player.host.isAttrsKnown)
            {
              player.host.isAttrsKnown = true;
              log(T('You have learned the parameters of this host.'));
              game.profile.addPediaArticle('hostAttributes');

              // drug addict goal chain
              if (player.host.hasTrait(TRAIT_DRUG_ADDICT))
                game.goals.receive(GOAL_EVOLVE_DOPAMINE);
            }

          // human society knowledge
          player.skills.increase(KNOW_SOCIETY,
            params.humanSociety * player.host.intellect);
        }

      // get host name
      if (!player.host.isNameKnown)
        {
          player.host.isNameKnown = true;
          log(T('You find out that the name of this host is {name}.', { name: player.host.getName() }));
        }

      // learn job/income once society knowledge is high enough (independent of name)
      if (!player.host.isJobKnown &&
          player.skills.getLevel(KNOW_SOCIETY) > 25)
        {
          player.host.isJobKnown = true;
          log(T('You find out that this host works as {job} <span class="small gray">(income: {income})</span>.', {
            job: player.host.getJobLocNoun(),
            income: player.host.income,
          }));
        }

      // on first brain probe learn about items and area objects
      game.goals.complete(GOAL_PROBE_BRAIN);

      // get clues (chat first)
      if (player.host.chat.clues > 0)
        {
          var event = game.timeline.getEvent(
            player.host.chat.eventID);
          var ret = game.timeline.learnSingleClue(event, false);
          // no more clues
          if (!ret)
            {
              game.log(T('You did not learn any new information.'), COLOR_TIMELINE);
              player.host.chat.clues = 0;
            }
          else player.host.chat.clues--;
        }
      // get clues (npc)
      else if (player.host.isNPC)
        {
          if (!player.host.npc.memoryKnown)
            {
              var ret = game.timeline.learnClues(player.host.event, true);
              if (!ret)
                log(T('You did not learn any new information.'), COLOR_TIMELINE);

              // knowledge about group timer
              game.group.brainProbe();
            }

          // mark npc as scanned (after 3 times)
          if (player.host.brainProbed >= 2 &&
              !player.host.npc.memoryKnown)
            {
              player.host.npc.memoryKnown = true;

              log(T('This human does not know anything else.'), COLOR_TIMELINE);
            }
          player.host.brainProbed++; // increase counter
        }

      // damage
      var damage = __Math.damage({
        name: 'brain probe',
        val: params.hostHealthBase,
        mods: [{
          name: 'luck',
          val: params.hostHealthMod,
          chance: 25
        }]
      });

      player.host.onBrainProbe();
      player.host.onDamage(damage); // damage host
    }

// action: plant false memories
  function plantMemoriesAction(): Bool
    {
      if (game.area.isHabitat)
        {
          game.actionFailed(T('You cannot do this in a habitat.'));
          return false;
        }
      var msg = T('You release the host triggering the pseudocampus.');
      var deactivated = false;
      if (player.host.isGroup() &&
          !player.host.hasFalseMemories)
        {
          // a blackops agent reports the false trail back to the whole team
          // (priority -25 is one team level, see Team.new)
          if (player.host.type == 'blackops' &&
              game.group.team != null)
            {
              game.group.deactivateTeam(25);
              deactivated = true;
            }
          else
            {
              var params: { distanceBonus: Int } =
                player.host.organs.getParams(IMP_FALSE_MEMORIES);
              game.group.raiseTeamDistance(params.distanceBonus);
            }
          msg += ' ' + T('A set of implanted false memories about the encounter will help your survival.');
        }
      // false memories in the group regional controller close the parasite file
      if (player.host.id == game.group.directorID &&
          game.goals.has(GOAL_GROUP_DIRECTOR))
        game.group.onDirectorMemories();
      player.host.hasFalseMemories = true;
      game.log(msg);
      if (deactivated)
        game.message({
          text: T("The agent will report a false trail. It will be some time before they get on my trail again."),
          img: 'pedia/team_deactivation'
        });
      leaveHostAction('memories');
      return true;
    }

// action: learn about area object
  function learnObjectAction(o: AreaObject)
    {
      log(T('You probe the brain of the host and learn what that object is for.'));

      knownObjects.add(o.type);
      if (o.item != null)
        player.addKnownItem(o.item.id);
    }


// action: access host skills (called from probeBrain)
  function accessSkillsAction(hostSkillsMod: Float)
    {
      var hostSkill = player.host.skills.getRandomLearnableSkill();
      if (hostSkill == null)
        return;

      // goal completion
      game.goals.complete(GOAL_LEARN_SKILLS);

      var amount = Std.int((player.host.intellect / 10.0) *
        hostSkillsMod * hostSkill.level);
      player.learnSkill(hostSkill, amount);
    }

// move player by dx, dy
// returns true on success
  public function moveBy(dx: Int, dy: Int): Bool
    {
      // hiding: a step is a climb out onto that cell
      if (isHidden())
        return climbOut(x + dx, y + dy, true);

      // if player tries to move when attached, that detaches the parasite
      // (and the HUD drops the attached-state actions now: a blocked step returns before actionPost)
      if (state == PLR_STATE_ATTACHED)
        {
          detachAction();
          game.ui.hud.update();
        }

      var nx = x + dx;
      var ny = y + dy;

      // random: change movement direction
      if (state == PLR_STATE_HOST &&
          player.hostControl < 90 &&
          Std.random(100) < 0.75 * (100 - player.hostControl))
        {
          log(T('The host resists your command.'));
          var dir = game.area.getRandomDirection(x, y);
          // boxed in (walls, followers): the host goes nowhere, the turn is spent
          if (dir == -1)
            {
              actionPost();
              return true;
            }
          nx = x + Const.dirx[dir];
          ny = y + Const.diry[dir];
          // shake the host as it lurches off the commanded path
          game.scene.view3d.playResistShake(player.host.entity);
        }

      // frob objects on this position
      var objs = game.area.getObjectsAt(nx, ny);
      for (o in objs)
        {
          // 0 - return false
          // 1 - ok, continue
          var ret = o.frob(true, player.host);
          if (ret == 0)
            return false;
          else if (ret == 1)
            1;
        }

      // frob the AI
      var ai = game.area.getAI(nx, ny);
      if (ai != null)
        {
          var ret = frobAIAction(ai);
          if (!ret)
            return false;
          actionPost(); // post-action call
          // update AI visibility to player
          game.area.updateVisibility();
          return true;
        }

      moveTo(nx, ny, true);
      return true;
    }

// move player to random x, y
  public function moveToRandom(?doPost: Bool = false): Bool
    {
      var dir = game.area.getRandomDirection(x, y);
      if (dir == -1)
        return false;
      return moveTo(x + Const.dirx[dir],
        y + Const.diry[dir], false);
    }

// move player to x, y
// returns true on success
  public function moveTo(nx: Int, ny: Int, ?doPost: Bool = false): Bool
    {
      if (!game.area.isWalkable(nx, ny))
        return false;

      x = nx;
      y = ny;

      // move invaded host entity with invisible player entity
      if (state == PLR_STATE_HOST)
        player.host.setPosition(x, y);


      entity.setPosition(x, y); // move player entity (even if invisible)

      if (doPost)
        actionPost(); // post-action call

      // describe objects on the ground
      var s = new StringBuf();
      var cnt = 0;
      var objs = game.area.getObjectsAt(x, y);
      for (o in objs)
        {
          if (!o.visible())
            continue;
          cnt++;
          s.add(Const.col('inventory-item', o.getDisplayName()));
          if (cnt < objs.length)
            s.add(', ');
        }
      if (s.length == 0)
        return true;

      log(cnt > 1 ?
        T('You can see the following objects here: {list}.', { list: s.toString() }) :
        T('You can see an object here: {obj}.', { obj: s.toString() }));

      // run trigger on move to
      for (o in objs)
        o.onMoveTo();

      return true;
    }


// is the parasite hiding inside an object? read against the area rather than trusted, so an id
// left behind by an area change, a death or a teleport reads false instead of hiding the player
// somewhere it is not
  public function isHidden(): Bool
    {
      if (hiddenIn < 0 ||
          game.location != LOCATION_AREA)
        return false;
      var o = game.area.getObject(hiddenIn);
      return (o != null &&
        o.x == x &&
        o.y == y);
    }

// slip inside an object: the parasite takes its cell, which nobody can walk onto, and is gone from
// every AI's sight until it climbs out (Player.invisibleToAI)
  public function hideIn(o: AreaObject)
    {
      clearPath();
      x = o.x;
      y = o.y;
      entity.setPosition(x, y);
      hiddenIn = o.id;
    }

// climb out of the hiding place onto (nx,ny). doPost ends the action here (a step does, the HUD
// action leaves that to PlayerArea.action). returns true on success
  function climbOut(nx: Int, ny: Int, doPost: Bool): Bool
    {
      if (!game.area.isWalkable(nx, ny) ||
          game.area.hasAI(nx, ny))
        {
          game.actionFailed(T('Something blocks the way out.'));
          return false;
        }
      log(T('You climb out of {obj:the}.', { obj: game.area.getObject(hiddenIn) }));
      // the dumpster is the only hiding place
      game.scene.sounds.play('city/dumpster-close');
      hiddenIn = -1;
      return moveTo(nx, ny, doPost);
    }

// action: climb out onto the first free cell around the hiding place
  function climbOutAction(): Bool
    {
      for (i in 0...Const.dirx.length)
        {
          var nx = x + Const.dirx[i];
          var ny = y + Const.diry[i];
          if (game.area.isWalkable(nx, ny) &&
              !game.area.hasAI(nx, ny))
            return climbOut(nx, ny, false);
        }
      game.actionFailed(T('Something blocks the way out.'));
      return false;
    }


// does the player hear something in this location?
// technically we should separate parasite/host hearing radius
// but nobody will probably notice the difference :)
  public inline function hears(xx: Int, yy: Int): Bool
    {
      return (distanceSquared(xx, yy) <
        player.vars.listenRadius * player.vars.listenRadius);
    }

// is this spot near enough for a host's eyes, with nothing in between?
  public inline function hasLOS(xx: Int, yy: Int): Bool
    {
      return (distanceSquared(xx, yy) <= SIGHT * SIGHT &&
        game.area.isVisible(x, y, xx, yy));
    }

// does player sees this spot
  public function sees(xx: Int, yy: Int): Bool
    {
      // host vision
      if (player.state == PLR_STATE_HOST)
        return hasLOS(xx, yy);
      else
        {
          // parasite vision
          if (Math.abs(x - xx) < 4 &&
              Math.abs(y - yy) < 4)
            return true;
        }
      return false;
    }

// distance from player to point
  public inline function distanceSquared(xx: Int, yy: Int): Int
    {
      return Const.distanceSquared(x, y, xx, yy);
    }

// distance from player to point
  public inline function distance(xx: Int, yy: Int): Int
    {
      return Const.distance(x, y, xx, yy);
    }

// set action to repeat continuously
  public function setAction(a: _PlayerAction)
    {
      currentAction = a;
      game.ui.hud.showOverlay();

      // start doing it
      nextAction();
    }

// stop the repeating action, if any
  public function clearAction()
    {
      if (currentAction == null)
        return;
      currentAction = null;
      game.ui.hud.hideOverlay();
    }

// create a path to given x,y and start moving on it
  public function setPath(destx: Int, desty: Int)
    {
      path = game.area.getPath(x, y, destx, desty);
      if (path == null)
        return;
      game.ui.hud.showOverlay();
      // start moving
      nextPath();
    }

// repeat action
// returns true on success
  public function nextAction(): Bool
    {
      // path clear
      if (currentAction == null ||
          (haxe.Timer.stamp() - actionTS) * 1000.0 <
          game.config.repeatDelay)
        return false;

      // pre-checks
      var stop = false;
      // probe brain stops when its color changes
      if (currentAction.id == 'probeBrain')
        {
          var actionName = getProbeBrainActionName();
          if (actionName.indexOf('white') > 0)
            stop = true;
        }
      else
        {
          // stop when the player state changes or not enough energy
          var energy = (currentAction.energyFunc != null ?
            currentAction.energyFunc(player) : currentAction.energy);
          if (player.energy < energy)
            stop = true;
          // grip fully hardened
          else if (currentAction.id == 'hardenGrip')
            {
              if (attachHost == null)
                stop = true;
              if (attachHold >= 100)
                stop = true;
            }
          // fully in control
          else if (currentAction.id == 'reinforceControl')
            {
              if (player.hostControl >= 90)
                stop = true;
            }
        }

      actionTS = haxe.Timer.stamp();
      var prevState = player.state;
      if (!stop)
        action(currentAction);
      // player changed state
      if (player.state != prevState)
        stop = true;
      if (stop)
        {
          currentAction = null;
          game.ui.hud.hideOverlay();
          return true;
        }
      return true;
    }

// move to next path waypoint
// returns true on success
  public function nextPath(): Bool
    {
      // path clear
      if (path == null ||
          (haxe.Timer.stamp() - actionTS) * 1000.0 < game.config.repeatDelay)
        return false;

      var n = path.shift();
      actionTS = haxe.Timer.stamp();
      var ret = moveAction(n.x - x, n.y - y);
      if (!ret)
        {
          path = null;
          game.ui.hud.hideOverlay();
          return true;
        }

      if (path != null && path.length == 0)
        {
          game.ui.hud.hideOverlay();
          path = null;
        }

      return true;
    }


// clear path
  public inline function clearPath()
    {
      path = null;
    }

// ================================ EVENTS =========================================


// event: on taking damage
  public function onDamage(damage: Int)
    {
      // reset hud state
      game.ui.hud.resetState();
      if (player.vars.godmodeEnabled)
        return;

      if (state == PLR_STATE_HOST)
        onDamageHost(damage);

      else onDamagePlayer(damage);
    }


// helper: on taking host damage
  function onDamageHost(damage: Int)
    {
      // stop moving
      game.scene.clearPath();

      player.host.onDamage(damage, null, true);
      if (player.host != null &&
          player.host.state == AI_STATE_DEAD)
        {
          var pain = player.affinityLoss(true);
          onDetach();

          log(T('Your host has died from injuries.') + (pain != null ? ' ' + pain : ''));

          return;
        }
    }


// helper: on taking player damage
  function onDamagePlayer(damage: Int)
    {
      // not attached to host
      if (damage > 0)
        game.scene.view3d.playDamage(entity, damage, true);
      player.health -= damage;

      if (player.health <= 0)
        game.player.death('noHealth');
    }


// event: parasite detached from AI
  public function onDetach()
    {
      // set state
      state = PLR_STATE_PARASITE;

      // max energy loss (a dead host was already charged for its death)
      if (player.host != null &&
          player.host.state != AI_STATE_DEAD)
        {
          var pain = player.affinityLoss(false);
          if (pain != null)
            game.log(pain);
        }

      attachHost = null;
      player.host = null;

      // clear any stored attack target — without a host the player has no
      // weapon/range, and the stale target would still paint a marker on the
      // scene and survive across host swaps
      game.ui.hud.targeting.clearTarget();

      // the 3D leap-off plays the detach sound on launch; play it here only when that view
      // isn't running (other area types / debug) so it isn't doubled or lost
      if (!game.scene.view3d.running)
        game.scene.sounds.play('parasite-detach');
    }


// event: host expired
  public inline function onHostDeath()
    {
      // close open windows
      if (game.ui.state != UISTATE_MESSAGE)
        game.ui.state = UISTATE_DEFAULT;

      player.host.die();
      onDetach();
    }


// debug: learn about object
  public inline function debugLearnObject(t: String )
    {
      knownObjects.add(t);
    }

// get all AI that the player can talk to
  public function getTalkersAround(): Array<AI>
    {
      var list = [];
      for (i in 0...Const.dirx.length)
        {
          var ai = game.area.getAI(
            x + Const.dirx[i],
            y + Const.diry[i]);
          if (ai == null || !ai.isHuman ||
              ai.state != AI_STATE_IDLE)
            continue;
          list.push(ai);
        }
      return list;
    }

// ===============================================

// log
  public inline function log(s: String, ?col: _TextColor)
    {
      game.log(s, col);
    }


// =================================  SETTERS  ====================================

  function get_state()
    { return player.state; }

  function set_state(v: _PlayerState)
    { return player.state = v; }

  function set_attachHold(v: Int)
    { return attachHold = Const.clamp(v, 0, 100); }


// =================================================================================
}
