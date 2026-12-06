# Copy of the script on the studio PC (Documents\Emberdeep-SightForge\pack_b2hd.py); it runs there, next to SightForge.
# Claude, 2026-12-06: packs the batch-2 picks (pets and item icons) at 256 px into one atlas for the HD conversion.
# Reads runs\20261205_220107_b2 only; writes hd\b2hd_atlas.png and hd\b2hd_atlas.txt (the order).
import os
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "runs", "20261205_220107_b2")
PICKS = [("dfire", "drake_fire_s33"), ("dice", "drake_ice_s33"), ("dthunder", "drake_thunder_s33"), ("dwind", "drake_wind_s33"),
         ("dwater", "drake_water_s33"), ("phoenix", "phoenix_s33"), ("gloam", "gloamling_s33"), ("hound", "hound_s33"),
         ("wisp", "wisp_s22"), ("moth", "moth_s33"), ("toad", "toad_s11"), ("pup", "pup_s33"), ("fox", "fox_s33"),
         ("beetle", "beetle_s33"), ("batling", "batling_s33"), ("cat", "cat_s33"), ("golem", "golem_s33"),
         ("sword", "i_sword_s22"), ("axe", "i_axe_s11"), ("dagger", "i_dagger_s11"), ("mace", "i_mace_s11"),
         ("jerkin", "i_jerkin_s22"), ("mail", "i_mail_s22"), ("plate", "i_plate_s22"), ("tin", "i_tin_s22"),
         ("brass", "i_brass_s22"), ("crystal", "i_crystal_s22"), ("emberblade", "u_emberblade_s11"),
         ("gravecleaver", "u_gravecleaver_s11"), ("wardenshroud", "u_wardenshroud_s22"), ("cowardsmail", "u_cowardsmail_s11"),
         ("marenslamp", "u_marenslamp_s22"), ("gloamheart", "u_gloamheart_s11"), ("lamphook", "s_lamphook_s11"),
         ("lamplantern", "s_lamplantern_s22")]
S, PER = 256, 6
os.makedirs(os.path.join(HERE, "hd"), exist_ok=True)
rows = (len(PICKS) + PER - 1) // PER
at = Image.new("RGB", (PER * S, rows * S), (0, 0, 0))
for i, (n, src) in enumerate(PICKS):
    im = Image.open(os.path.join(SRC, src + "_full.png")).convert("RGB").resize((S, S), Image.BOX)
    at.paste(im, ((i % PER) * S, (i // PER) * S))
at.save(os.path.join(HERE, "hd", "b2hd_atlas.png"))
open(os.path.join(HERE, "hd", "b2hd_atlas.txt"), "w").write(" ".join(n for n, _ in PICKS))
print("atlas", at.size, len(PICKS))
