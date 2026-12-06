package cult.base;

// one OrganFx3D's organ and beat: GameScene.propFx, and what GameScene.organFx builds off a cult base
// organ. replaced OrganFx3D's (organ, kind, onDone) once rival lair organs, which are no CultBaseOrgan,
// took the same animations
typedef OrganFxOpts = {
  var col:Int;                          // the footprint's top-left cell, which its prop stands on
  var row:Int;
  var w:Int;                            // its footprint, cells
  var h:Int;
  var kind:OrganFxKind;
  @:optional var held:Bool;             // waits for the blow's impact beat (Actors.releaseDamage)
  @:optional var dirX:Float;            // the blow's (HIT) or the shot's (FIRE) direction, cells; a RAY's or a BLOOD arc's target off the centre
  @:optional var dirY:Float;
  @:optional var onDone:Void -> Void;   // runs when it ends
}
