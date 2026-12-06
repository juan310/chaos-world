# Copy of the script on the studio PC (Documents\Emberdeep-SightForge\img2pix.py); it runs there, next to SightForge.
# Claude, 2026-12-06: "generate art, then make it pixel art" with SightForge's own model: a painted companion picture
# from gen_companions.py is redrawn by SightForge's SDXL with its pixel-art LoRA on (image to image), so the pixel
# version keeps the painted design. Reads SightForge's files only; writes next to the input picture.
#   python img2pix.py <run folder> <name> <seed> [strength ...]
import os, sys, time
import numpy as np
from PIL import Image

APP = os.path.join(os.environ["LOCALAPPDATA"], "ClaudeEyesStudio", "app")
sys.path.insert(0, APP)
from eyeslib.sprite import pixelgen as PG  # noqa: E402
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_companions as GC  # noqa: E402  (prompts only; its main() does not run on import)

run, name, seed = sys.argv[1], sys.argv[2], int(sys.argv[3])
strengths = [float(s) for s in sys.argv[4:]] or [0.45, 0.6, 0.75]
import torch
from diffusers import StableDiffusionXLImg2ImgPipeline
base = PG._pipeline()
pipe = StableDiffusionXLImg2ImgPipeline.from_pipe(base)
try:
    pipe.enable_lora()
except Exception:  # noqa: BLE001
    pass
src = Image.open(os.path.join(run, "%s_s%d_art_full.png" % (name, seed))).convert("RGB")
prompt = GC.PIX.format(s=GC.COMP[name])
for st in strengths:
    t = time.time()
    g = torch.Generator("cuda").manual_seed(seed)
    im = pipe(prompt=prompt, negative_prompt=GC.PIX_NEG, image=src, strength=st, num_inference_steps=40,
              guidance_scale=7.0, generator=g).images[0]
    out = os.path.join(run, "%s_s%d_i2p%02d.png" % (name, seed, int(st * 100)))
    im.save(out)
    print("saved", out, "%.1fs" % (time.time() - t), flush=True)
print("DONE", flush=True)
