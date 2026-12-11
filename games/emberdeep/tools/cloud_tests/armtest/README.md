Draws the hero's arm (arm.gd) and a sword (blade.gd) on the hero's side-view sprite in six poses, and saves a PNG. Needs no world data.

    D=$(mktemp -d); cp -r tools/cloud_tests/armtest/* $D/; cp godot/arm.gd godot/hero_parts.gd godot/blade.gd $D/; mkdir $D/assets; cp godot/assets/sprites.png godot/assets/sprites.json $D/assets/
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
