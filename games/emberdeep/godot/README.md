# Emberdeep: the Ashen World (Godot 4.7)

The open world for Emberdeep, built with SightForge Studio on the studio PC. The browser game
(`../index.html`) stays as it is; this is the open-world game.

## What is here

| File | What it does |
|---|---|
| `main.gd` | Runs the world: streaming, camera, lava and ice, the Gloam darkness, day and night, settlement lights, region banners, place names, minimap, creatures, and a `film` mode for checks |
| `hero.gd` | The hero. Smooth walk and run, a dash with i-frames and input buffering, and terrain effects (roads, water, bog, slippery ice) |
| `follower.gd` | Pip and Sister Ione, who follow the hero, find a way round when stuck, and catch up when left behind |
| `critter.gd` | Creatures at the world's spawn spots. They wander and watch the hero (combat comes next) |
| `assets/sprites.png` | The HD hero, companions and monsters from the browser game |

Files not in this folder:

- **SightForge runtime (`sf_*.gd`).** These are SightForge's own files. `../world/setup_godot.py` copies them in on the PC.
- **The world itself (`world/ashen_world/`).** This is built on the PC by `../world/continent.py` and `../world/build_world.py`.

## Building it (on the studio PC)

```
python continent.py sfws\gametools\maps\ashen_world 2048 7   # the continent: lands, cliffs, rivers, roads, places
python gen_world_art.py ; python gen_world_art2.py            # SightForge draws the ground, trees, rocks, buildings
python build_world.py                                          # kit + towns + SightForge map engine -> godot\world
python setup_godot.py                                          # project files + SightForge runtime + import
godot --path godot                                             # play
godot --path godot -- film <folder>                            # pictures of 13 places, prints ED_FILM {json}
```

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Walk | WASD or arrow keys | Left stick |
| Run | Shift | RB |
| Dash | Space | A |
| Zoom | Mouse wheel or +/- | |
| Map | M | |
| Lantern | L | |
| Skip time | T | |
| Info | F3 | |
