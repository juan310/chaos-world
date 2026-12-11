Draws the hero's arm (arm.gd) and a sword (blade.gd) on the hero's side-view sprite in six poses, and saves a PNG. Needs no world data.

    D=$(mktemp -d); cp -r tools/cloud_tests/armtest/* $D/; cp godot/arm.gd godot/hero_parts.gd godot/blade.gd $D/; mkdir $D/assets; cp godot/assets/sprites.png godot/assets/sprites.json $D/assets/
    xvfb-run -a -s "-screen 0 800x400x24" godot --rendering-driver opengl3 --path $D     # writes the PNG named in t.gd (it writes /tmp/armtest.png)
