# Cloud checks for Lumenhollow (Claude, 2026-12-11)

Headless Godot 4.7 scripts, run from a scratch project that holds a copy of `godot/*.gd` and `godot/assets/`.
They use the real `lumen.gd`, `solmere.gd`, `society.gd` and `deepcity.gd`, with small stand-ins for the rest of the game.

- `lumlogic_test.gd` - houses (buy, let, furnish, rent over days, the week's cap, midnight), all twelve quests (standing on each
  spot so the city's own trigger fires), the three companions, save and load of both cities, the Great Lift.
  Prints `LC PASS / LC FAIL` lines and `LW DONE pass=N fail=N`.
- `doors_test.gd` - walks a collision body (radius given after `--`, the hero's foot is 7) to every door by the street grid and pushes up.

    xvfb-run -a godot --path <scratch> --rendering-driver opengl3 -s lumlogic_test.gd
    xvfb-run -a godot --path <scratch> --rendering-driver opengl3 -s doors_test.gd -- 10

The same checks run inside the real game as the film mode `lumcheck` (main.gd, `_film_lc`): `lum_run.ps1 -Modes lumcheck` on the PC.
