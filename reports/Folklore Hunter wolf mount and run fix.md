# Folklore Hunter: the SightForge wolf as the mount, the run fix, the animation kit

2026-12-09. Sir asked for three things:
- Replace the dog with the wolf made in SightForge, as big, with the saddle and blade.
- Fix the run: the hunter's legs opened to the sides.
- Save the animations so other characters can use them.

## The wolf
- **Source:** the black wolf from SightForge's Forge, made 2026-11-30. I used its own body, skeleton and skin; nothing new was generated. It was copied into the project (`SourceArt/Wolf`), and SightForge's own files were not changed.
- **Size:** as long as the Briarhound, 3.3 m nose to tail, and 2.27 m to the ear tips. Reach and collision are the Briarhound's.
- **Gear:**
  - A saddle with a red blanket, seat, girth, stirrups and two saddlebags, fitted to its back and moving with its body.
  - The crescent blade held across its jaws, moving with the head.
  - Each has its own painted texture.
- **Moves:** idle, trot, gallop, the blade slash both ways, spinning slash, pounce, hop, sit, howl and flinch. They come from the new four-legged kit.
- **Pictures checked:** side, front, top and three-quarter views, plus a frame of each move. The saddle sits low on the back and the stirrups hang at the belly line. The blade reads as a crescent from above. The paws stay on the ground: the lowest paw is 1–2 cm up in every clip.
- **Game:** the companion uses the wolf whenever its model is present. Proving checks three things: the tack and blade textures, the blade at the head, and the seat height.

## The run
- Gaits now keep a foot track, so the feet land under the hips. This covers the keyposed moves, the motion capture and MotionBricks.
- Measured from behind:

| Move | Feet apart before | Feet apart after |
|---|---|---|
| Sprint | 46 cm | 20 cm |
| Backwards walk | 53 cm | 26 cm |
| Strafe | 41 cm | 26 cm |

- **How it's installed:** as clip packs (skeleton plus clips) for both hunters. Rebuilding them whole fails the body gate on two older regressions, so only the fixed clips are swapped in.
- Both hunters pass the SightForge body gate wearing the packs.
- Proving gains a check that a sprint's feet are under 30 cm apart.

## The animation kit
`Docs/ANIMATION_KIT.md` gives three ways to put the moves on another character:
- **Same skeleton:** wear a clip pack (`Tools/slim/clip_pack.py`).
- **Another human body:** build it on the slim skeleton, and every move is re-solved for its proportions.
- **Four legs:** name the bones' roles (`Tools/anim_kit/quadruped.py`).

`Tools/anim_kit/save_library.ps1` saves the hunters' and the mount's clips as a library in `AnimLibrary/`, with a list of every clip.

## State
- **Pushed:** framework branch `claude/new-session-xoe3g1`, commits e53b245, 490782e, 675f9a2 and 5cd5b47.
- **Done on the PC:** synced to 675f9a2 and the wolf built.
- **Unity build:** started; the first import was running.
- **Still to do:** the PC stopped answering during the build, so these haven't run:
  - the Unity build result;
  - the library save;
  - the Proving run;
  - the in-game close-ups.
