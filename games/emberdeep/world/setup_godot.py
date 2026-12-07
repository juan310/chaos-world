# Claude, 2026-12-06: puts Emberdeep's Godot project together on the studio PC.
#   1. fetches the project's own files (and the world scripts) from the repo branch on GitHub
#   2. copies SightForge Studio's Godot runtime (world streamer, minimap, movement controller, skeleton, effects)
#      into the project - read from SightForge's folder, never changed there
#   3. lets Godot import the project once, and reports any script error
#   python setup_godot.py [--branch <name>] [--no-fetch] [--no-import]
import os, shutil, subprocess, sys, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ARGS = sys.argv[1:]
BRANCH = ARGS[ARGS.index("--branch") + 1] if "--branch" in ARGS else "ccr-96a7f16a-rihpd8"
RAW = "https://raw.githubusercontent.com/juan310/chaos-world/%s/games/emberdeep/" % BRANCH
PROJ = os.path.join(HERE, "godot")
GAME = ["project.godot", "main.tscn", "main.gd", "hero.gd", "follower.gd", "critter.gd", "combat.gd", "dragon.gd", "interior.gd", "play.gd", "dungeon.gd", "events.gd", "touch.gd", "loot.gd", "base.gd", "build.gd", "walls.gd", "society.gd", "people.gd", "story.gd", "scenes3d.gd", "assets/sprites.png", "assets/dragon_hoarwing.png",
        "assets/sprites.json", "assets/interior.png", "assets/interior.json", "assets/buildings.json", "README.md"]
TOOLS = ["continent.py", "build_world.py", "towns.py", "setup_godot.py", "interiors.py", "audit_world.py"]
SF = os.path.join(os.environ["LOCALAPPDATA"], "ClaudeEyesStudio", "app", "eyeslib", "sprite", "godot")
SF_FILES = ["sf_world.gd", "sf_minimap.gd", "sf_mover.gd", "sf_skeleton.gd", "sf_skeleton_node.gd", "sf_fx.gd", "sf_directions.gd"]
sys.path.insert(0, os.path.join(os.environ["LOCALAPPDATA"], "ClaudeEyesStudio", "app"))
# the Godot SightForge uses: the real exe in its own folder (the .NET build looks for its assemblies beside it; run
# through WinGet's link it stops on a ".NET assemblies not found" window)
from eyeslib.sprite.godotpreview import find_godot  # noqa: E402
GODOT = find_godot() or ""


def fetch(url, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    data = urllib.request.urlopen(url + "?nocache=%d" % os.getpid(), timeout=60).read()
    if os.path.exists(dst):
        old = open(dst, "rb").read()
        if old == data:
            return "same"
        bak = os.path.join(HERE, "backup")
        os.makedirs(bak, exist_ok=True)
        shutil.copy2(dst, os.path.join(bak, os.path.basename(dst) + ".bak"))
    open(dst, "wb").write(data)
    return "%d bytes" % len(data)


def main():
    if "--no-fetch" not in ARGS:
        for f in GAME:
            print(f, fetch(RAW + "godot/" + f, os.path.join(PROJ, *f.split("/"))), flush=True)
        for f in TOOLS:
            print(f, fetch(RAW + "world/" + f, os.path.join(HERE, f)), flush=True)
    for f in SF_FILES:
        src = os.path.join(SF, f)
        if os.path.exists(src):
            shutil.copy2(src, os.path.join(PROJ, f))
    print("SightForge runtime copied", flush=True)
    if "--no-import" not in ARGS and os.path.exists(GODOT):
        p = subprocess.run([GODOT, "--headless", "--path", PROJ, "--import"], capture_output=True, text=True, timeout=900)
        log = (p.stdout or "") + (p.stderr or "")
        errs = [l for l in log.splitlines() if "ERROR" in l or "error" in l.lower() and "script" in l.lower()]
        print("import exit", p.returncode, "errors", len(errs))
        for l in errs[:30]:
            print("  ", l)
    print("DONE", flush=True)


if __name__ == "__main__":
    main()
