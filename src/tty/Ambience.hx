// the sounds of the area around the player. in the 3D game its view runs them (render.Area3D's kinds); no view runs
// here, so the same classes are built off the same area models and ticked by the terminal's clock
package tty;

import game.AreaGame;
import game.Game;
import render.LightCone.ConeSet;
import render.facility.FacilityModel;

class Ambience
{
  var game: Game;
  // the area the sounds are for, null for none
  var area: AreaGame;
  // that area's sounds: the player's cell and the milliseconds since the last call. null for an area with none
  var sounds: Int->Int->Float->Void;
  var last: Float;

  public function new(g: Game)
    {
      game = g;
      last = 0;
    }

// one step of the clock
  public function tick()
    {
      var now = haxe.Timer.stamp() * 1000;
      var ms = now - last;
      last = now;
      // Sounds.onEnterArea silences the loops of the area left
      var a = (game.isStarted && game.location == LOCATION_AREA ? game.area : null);
      if (a != area)
        {
          // first: a build that throws is not tried again every step
          area = a;
          sounds = null;
          render.SoundSources.sources = [];
          if (a != null)
            sounds = build();
        }
      if (sounds != null)
        sounds(game.playerArea.x, game.playerArea.y, ms);
    }

// the sounds of the area entered: the choice GameScene.draw3D makes, and what each 3D area hands its sounds
// ponytail: no sputtering lamps in the sewers, wall clocks in the library or sink drips in the labs: their places
// come out of the 3D builders
  function build(): Int->Int->Float->Void
    {
      if (area.isCave())
        return new render.cave.CaveSounds(game, render.cave.CaveModel.fromArea(area)).tick;
      switch (area.info.type)
        {
          case 'city':
            return city();
          case 'wilderness':
            render.wild.WildBand.use(game);
            return new render.wild.WildSounds(game, render.wild.WildModel.fromArea(area)).tick;
          case 'facility':
            return new render.facility.FacilitySounds(game, FacilityModel.fromArea(area)).tick;
          case 'militaryBase':
            return new render.military.MilitarySounds(game,
              FacilityModel.fromArea(area, null, render.military.MilitaryStyle.shell())).tick;
          case 'corp':
            return new render.corp.CorpSounds(game, render.corp.CorpModel.fromArea(area)).tick;
          case 'undergroundLab':
            return lab();
          case 'library':
            return new render.library.LibrarySounds(game, []).tick;
          default:
        }
      // a habitat has its own through Sounds.setAmbient
      if (area.typeID != AREA_SEWERS)
        return null;
      return new render.sewer.SewerSounds(game, render.sewer.SewerModel.fromArea(area), [], cones(0)).tick;
    }

// a city's: its plan off the seed or the saved tiles, and the lamps that sputter
  function city(): Int->Int->Float->Void
    {
      var plan = (area.cityGenSeed >= 0 ?
        citygen.CityGen.generate(area.cityGenSeed,
          citygen.CityProfile.Profiles.forArea(area.typeID, area.cityGenVersion)) :
        @:privateAccess game.scene.reconstructCity());
      var style = render.world.AreaStyle.forArea(area.typeID);
      render.world.WorldCtx.style = style;
      var lamps = [for (l in plan.lamps)
        if (render.SceneSetup.lampFate(l.col, l.row, style) == render.SceneSetup.LAMP_FLICKER)
          { col: l.col, row: l.row }];
      return new render.CitySounds(game, plan, lamps, cones(lamps.length)).tick;
    }

// the underground lab's: its vats stand from the mission's first turn on and die one by one
  function lab(): Int->Int->Float->Void
    {
      var m = render.lab.LabModel.fromArea(area);
      // only the vats are read of the set, the rest is their 3D
      var vats: render.lab.LabVats.LabVatSet = cast { roots: [] };
      // the lift has landed: nobody sees it come down
      var lift: render.lab.LabLift.LabLiftSet = cast {
        col: -1,
        row: -1,
        t: 1.0,
      };
      for (row in 0...m.h)
        for (col in 0...m.w)
          if (lift.col < 0 &&
              m.surf[row][col] == LIFT)
            {
              lift.col = col;
              lift.row = row;
            }
      var lab = new render.lab.LabSounds(game, m, vats, render.lab.LabLamps.build(m), lift);
      var mission = Std.downcast(area.getAreaMission(), cult.missions.CombatUndergroundLabPurge);
      return function(col, row, ms) {
        if (vats.roots.length == 0)
          {
            for (o in area.getObjects())
              {
                var v = Std.downcast(o, objects.mission.CloneVat);
                if (v != null &&
                    v.vatPartIndex == 0)
                  vats.roots.push(v);
              }
            if (vats.roots.length > 0)
              lab.setVats(vats);
          }
        lab.tick(col, row, ms, lift, mission != null && mission.leadTriggerDone,
          vats.roots.length > 0 && Lambda.foreach(vats.roots, function(v) return v.isFlushed));
      };
    }

// lamps with their light on, for the buzz of the sputtering ones: here they never go out
  static function cones(n: Int): ConeSet
    {
      return {
        mesh: null,
        matrices: [],
        phases: [],
        on: [for (_ in 0...n) true],
      };
    }
}
