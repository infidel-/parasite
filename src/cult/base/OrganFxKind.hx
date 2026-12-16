package cult.base;

// what a cult base organ (or a rival lair organ) just went through, for the 3D view's one-shot
// animation of it (render.particles.OrganFx3D)
enum OrganFxKind
{
  DESTROY;  // shudders, slumps to its ruin's height bleeding, then swaps to the ruin
  REPAIR;   // a broken organ rises from its ruin's height while flesh-pink sinew knits into it
  MEND;     // a damaged one only takes the sinew
  UPGRADE;  // one heartbeat swell, a glow at its crown and a ring across the floor
  BIRTH;    // Cor Nefandum tears up out of the floor as the base is born, the place quaking
  GROW;     // an organ or custos grown in Forma rises out of the floor in sprays of blood
  HIT;      // a blow lands: a short shudder and chips and sparks off the struck face
  COLLAPSE; // a false altar falls: shudders, the place quakes, slumps to its ruin in a spray of chips
  FIRE;     // a heretic ward shoots: its texture flares, then it kicks back with a flare out of its slit
  RAY;      // the Pharaonic Slumber altar's spire eye flares and shoots its ray at dirX/dirY (cells off its centre)
  BLOOD;    // the Blooded Mask altar's blood arcs out of its pool into dirX/dirY (cells off its centre), tearing it open
}
