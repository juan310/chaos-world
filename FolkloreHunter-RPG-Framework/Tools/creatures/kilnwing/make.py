"""Makes the Kilnwing (a standing fire wyvern with its own skeleton and 13 clips) for the game from the flying wyvern model.
The model itself is Sir's art and never goes to git.  blender -b --python make.py -- <wyvern_fire.glb> <work folder> <output folder>
Claude, 2027-01-01"""
import sys, os, shutil
glb, work, out = [os.path.abspath(a) for a in sys.argv[sys.argv.index('--') + 1:][:3]]; here = os.path.dirname(os.path.abspath(__file__))
os.makedirs(work, exist_ok=True); os.makedirs(out, exist_ok=True); shutil.copyfile(glb, os.path.join(work, 'wyvern_fire.glb')); os.chdir(work)
for f in ('1_shape.py', '2_rig.py', '4_export.py'):
    p = os.path.join(here, f); print('STEP', f, flush=True); exec(compile(open(p).read(), p, 'exec'), {'__name__': '__main__', '__file__': p, 'OUT': out})
