Draws the hero's arm (arm.gd) and a sword (blade.gd) on the hero's side-view sprite in six poses, and saves a PNG. Needs no world data.

    D=$(mktemp -d); cp -r tools/cloud_tests/armtest/* $D/; cp godot/arm.gd godot/hero_parts.gd godot/outfit.gd godot/regalia.gd godot/knight_art.gd godot/knight_fx.gd godot/arms_art.gd godot/blade.gd $D/; mkdir $D/assets; cp godot/assets/sprites.png godot/assets/sprites.json $D/assets/
    xvfb-run -a -s "-screen 0 800x400x24" godot --rendering-driver opengl3 --path $D     # writes the PNG named in t.gd (it writes /tmp/armtest.png)

For the side-swing regression, copy cape_check.gd into a scratch copy of the
full Godot project and run godot --headless --path <copy> -s res://cape_check.gd.
It checks both facings through light, heavy and finisher transitions. The
weapon hand stays forward and the loose arm must render behind the torso.

For mounts and automatic weapon visibility, copy ride_check.gd into the
same scratch project with its imported under.png atlas. Run
godot --headless --path <copy> -s res://ride_check.gd --quit-after 20.
Check for PASS and no script errors. The test builds its own hero without
loading the game or writing any save.

### Visible armor checks

Copy outfit_check.gd and widow_gear_check.gd into a disposable, imported copy of the full Godot project. Run these commands from the copy. The first test writes Armour-Fittings.png one directory above it. The second uses synthetic save data.

    godot --rendering-driver opengl3 --resolution 1390x920 --audio-driver Dummy -s res://outfit_check.gd --quit-after 120
    godot --headless --fixed-fps 60 -s res://widow_gear_check.gd --quit-after 100

Copy boss_set_check.gd and boss_fittings.gd into the same scratch project for the nine boss hunts. The first test covers first kills, repeat kills, set powers, mixing, cache and save round trips. The second renders the player equipment sheets. The bossgear film mode records the first six sets at 20 fps. Run knight_fittings.gd at 960x980 to inspect three more sets and use the knightgear film mode to capture all four elemental effects against approaching level-one skeletons.

    godot --headless --fixed-fps 60 -s res://boss_set_check.gd --quit-after 100
    godot --rendering-driver opengl3 --resolution 1500x980 --audio-driver Dummy -s res://boss_fittings.gd --quit-after 120

The Acer film modes widowgear and outfit show the UI and a 15 fps sequence of the five armor changes, walking, melee and riding.
