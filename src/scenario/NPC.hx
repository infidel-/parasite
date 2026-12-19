// scenario npc

package scenario;

import game.Game;
import l10n.Loc;
import game.AreaGame;

class NPC extends _SaveObject
{
  static var _ignoredFields = [ 'area', 'ai', 'event' ];
  public var game: Game;
  public var name: String; // name
  public var nameKnown: Bool; // name known to player?
  public var type: String; // npc type
  public var job: String; // job title
  public var jobKnown: Bool; // job known to player?
  public var area(get, null): AreaGame; // location area
  public var areaID: Int; // area id
  public var areaKnown: Bool; // location known to player?
  public var isMale: Bool; // gender
  public var isDead: Bool; // is this npc dead?
  public var statusKnown: Bool; // is dead/alive status known to player?
  public var memoryKnown: Bool; // has this npc's memories been learned?
  public var noEventClues: Bool; // flag: cannot brain probe event clues
  public var event: Event; // event (can be null)
  public var ai: ai.AI; // ai link
  public var tileAtlasX: Int; // image x,y
  public var tileAtlasY: Int;

  public var id: Int; // unique NPC id
  public static var _maxID: Int = 0; // current max ID

  public function new(g: Game)
    {
      game = g;
      isMale = (Std.random(100) < 50 ? true : false);
      name = const.NameConst.getHumanName(isMale);
      id = (_maxID++);
      tileAtlasX = -1;
      tileAtlasY = -1;

      init();
      initPost(false);
    }

// init object before loading/post creation
  public function init()
    {
      nameKnown = false;
      type = 'civilian';
      job = null;
      jobKnown = false;
      areaID = -1;
      areaKnown = false;
      isDead = false;
      statusKnown = false;
      memoryKnown = false;
      noEventClues = false;
      event = null;
      ai = null;
    }

// called after load or creation
  public function initPost(onLoad: Bool)
    {
    }


// is this NPC fully researched?
  public inline function fullyKnown()
    {
      return (nameKnown && jobKnown && areaKnown && statusKnown);
    }


// fully research NPC with computer
  public function researchFull()
    {
      nameKnown = true;
      jobKnown = true;
      areaKnown = true;
      statusKnown = true;
      if (isDead)
        game.player.log(T('You have found out everything about {name} (deceased).',
          { name: Loc.person(name, isMale) }), COLOR_TIMELINE);
      else game.player.log(T('You have found out everything about {name} (alive).',
          { name: Loc.person(name, isMale) }), COLOR_TIMELINE);
    }


// research this npc with computer
  public function research(): Bool
    {
      if (!nameKnown)
        {
          nameKnown = true;
          game.player.log(T('You have found out a name: {name}.', { name: Loc.person(name, isMale) }),
            COLOR_TIMELINE);
          return true;
        }

      if (!jobKnown)
        {
          jobKnown = true;
          game.player.log(T('You have found out the job and photo of {name}.', { name: Loc.person(name, isMale) }),
            COLOR_TIMELINE);
          return true;
        }

      if (!areaKnown)
        {
          areaKnown = true;
          game.player.log(T('You have found out the location of {name}.', { name: Loc.person(name, isMale) }),
            COLOR_TIMELINE);
          return true;
        }

      if (!statusKnown)
        {
          statusKnown = true;
          if (isDead)
            game.player.log(T('You have found out that {name} is dead.',
              { name: Loc.person(name, isMale) }), COLOR_TIMELINE);
          else game.player.log(T('You have found out that {name} is alive.',
              { name: Loc.person(name, isMale) }), COLOR_TIMELINE);
          return true;
        }

      return false;
    }

  function get_area()
    {
      return game.world.get(0).get(areaID);
    }

  public function toString()
    {
      return '{ ' + name + ', ' + job +
        ', (' + area.x + ',' + area.y +
        '), dead: ' + isDead +
        ', statusKnown: ' + statusKnown +
        ', event: ' + (event != null ? event.id : 'null') + ' }';
    }

// the job title as a noun in this NPC's gender, for a window that shows it on its own
  public function getJobLocNoun(): _LocNoun
    {
      return {
        key: job,
        kind: LOC_NOUN,
        gender: (isMale ? 'm' : 'f'),
      };
    }
}
