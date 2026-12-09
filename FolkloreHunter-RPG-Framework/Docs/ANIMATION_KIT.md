# Animation kit: reusing the game's moves on other characters

Claude, 2026-12-09. Every clip in the game can go on another character in one of three ways, from quickest to most
work. The saved library sits in `AnimLibrary/` on the PC (made by `Tools/anim_kit/save_library.ps1`); its list of
packs, skeletons and clips is copied to `Docs/Assets/anim-library.json`.

| The new character has... | Do this | Tool |
|---|---|---|
| the same skeleton as a library pack (same bone names and parents) | wear the pack | `Tools/slim/clip_pack.py` |
| a different human body (any proportions, any rig) | build it on the slim skeleton; every move is re-solved for its size | `Tools/slim/build_slim.py` |
| four legs | name its bones' roles; the kit solves and bakes the mount's moves for it | `Tools/anim_kit/quadruped.py` |

## 1. Same skeleton: wear a clip pack

A pack is an FBX with only a skeleton and clips. The game loads `Models/<model>_Clips.fbx` before the model's own
clips, so the pack's clips are added, and any of the same name replace the body's (`AnimationDriver`, logged once as
`FH_CLIPPACK <model>: n clip(s) from its pack`).

```
blender -b --python Tools/slim/clip_pack.py -- list AnimLibrary/Humanoid/SlimHunter_Male_AllClips.fbx
blender -b --python Tools/slim/clip_pack.py -- pack <built body .fbx> <out pack .fbx> <Clip,Clip,...|all>
blender -b --python Tools/slim/clip_pack.py -- wear <body .fbx> <pack .fbx> <out .fbx>
```

- To give a character every hunter move: copy `AnimLibrary/Humanoid/SlimHunter_Male_AllClips.fbx` to
  `Assets/Resources/Models/<Model>_Clips.fbx`. Its file name must contain `/Hunter_` or be added to
  `Assets/Framework/Editor/FHModelImport.cs` so Unity imports the clips as Legacy.
- To change a few clips on a body without rebuilding it (the run fix of 2026-12-09): `pack` only those clips from a
  rebuilt body into `<Model>_Clips.fbx`.
- Check before shipping: `wear` makes the body as the game will play it (it stops if the bone names or parents differ,
  and prints how far the rest poses differ: `PACK_REST`). Run the SightForge body gate on that file against the
  installed body (Docs/CHECKLIST.md); it must say no clip got worse.
- A pack made from a body of other proportions plays, but its hands and feet land where that body's did. For a body of
  another size, use way 2.

## 2. Another human body: build it on the slim skeleton

`build_slim.py` gives any human body the game's bone names (`choreo.NAMES` maps the Codex, Tripo and Unity-style
names), hand slots and weapons, then makes every clip for that body's own proportions:

- **Keyposed moves** (`Tools/slim/moves.py`, solved by `Tools/slim/choreo.py`): written as body angles, hand and foot
  targets in metres for the 1.83 m male, scaled by the body's `k`. Gaits take a foot track (`gait(..., track=)`: the
  foot's distance from the middle, so feet land under the hips, not out to the sides).
- **Motion capture** (`Tools/slim/retarget.py`, `--m2m`): the Mesh2Motion library re-solved for the body (hips and
  ankles scaled by leg length, wrists by arm length). Gaits keep a natural track (`TRACK_MIN`).
- **MotionBricks** (`Tools/motionbricks/mb_bridge.py`, `--mb`): generated gaits, also tracked.
- **SightForge's motion library** (`--lib-clips "<pack>:<clip>=<Game_Clip>"`) and a body's own clips
  (`--keep-clips "<source>=<Game_Clip>"`).

The male hunter's command is in `C:\AW\briarhound_work\slimall.ps1`; RESUME.md has the full order (build, gate,
install). Add a new move once in `moves.py` (or a capture row in `retarget.MOCAP`) and every slim body gets it at the
next build.

## 3. Four legs: the quadruped kit

`Tools/anim_kit/quadruped.py` is the mount's move set (made for the Briarhound, now the SightForge wolf), written once
for any four-legged rig. Paws are on IK, so planted paws stay planted while the body moves; clips are baked to plain
keys for Unity's Legacy Animation.

```python
import sys; sys.path.insert(0, '<project>/Tools/anim_kit'); import quadruped
ROLES = {'root': 'root', 'hips': 'hips', 'spine': ['spine'], 'chest': 'chest', 'neck': ['neck', 'neck_2'],
         'head': 'head', 'jaw': 'jaw', 'ears': [], 'tail': ['tail_1', 'tail_2', 'tail_3'], 'seat': 'saddle',
         'legs': {'fore.l': ('fore_upper.l', 'fore_lower.l', 'fore_paw.l'), 'fore.r': (...),
                  'hind.l': ('hind_upper.l', 'hind_lower.l', 'hind_meta.l'), 'hind.r': (...)}}
q = quadruped.Quadruped(armature_object, ROLES)
actions = q.bake(quadruped.MOUNT_CLIPS)       # Idle, Walk, Gallop, Bite, Slash_R, Spin, Pounce, Hop, Sit, Howl, Hit
print(q.measure(actions))                     # lowest paw per clip, the seat's bob and surge (a rider's ride)
q.preview(actions, 'Captures/<name>')         # side, three-quarter, front and top pictures
```

- Space: the body faces -Y, its left is +X. Sizes are for a 1.9 m model and scale with the fore leg's length (`k`).
- `legs`: IK goes on `lower` (two bones up to the paw bone's head: the wrist or the hock); the paw bone turns with the
  IK target and the bones below it follow.
- A role left out is skipped (no jaw, no ears). Lists share a turn (three neck bones bend a third each).
- New moves are plain functions `fn(q, t)` with `t` 0..1 over the clip; add them to a dict like `MOUNT_CLIPS`.
- Worked example: `Tools/rig_wolf_mount.py` (the SightForge wolf: rename the Forge bones, add a ground `root` and the
  `saddle` seat, fit tack and blade, bake, measure, preview, export `Models/Wolf.fbx`). For the companion the bones
  must keep the hound names the game looks for: `saddle`, `fore_paw.l/r`, `hind_paw.l/r`, `head`, `tail_*`.

## Checks every time

- Look at the previews and the in-game pictures yourself (feet under the hips seen from behind, paws on the ground,
  the seat steady).
- Humanoid bodies: the SightForge body gate passes; Proving Grounds pass (they check the sprint's foot width and the
  mount's saddle, blade and seat height).
