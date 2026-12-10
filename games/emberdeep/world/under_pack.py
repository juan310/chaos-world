# Claude, 2026-12-10: Lumenhollow's and the mounts' pictures (gen_under_art.py -> runs\under_1210), laid in grids.
#   python under_pack.py review            every seed of every subject, in small sheets to look at (review\ur_*.png)
#   python under_pack.py pack <picks.json> the chosen ones, lossless, to carry to the game's cutter (review\u_*.png + .txt)
#       picks.json: {"u_b": [cell, columns, "name:seed name:seed ..."], ...}
import os, sys, json
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
RUN = os.path.join(HERE, "runs", "under_1210")
OUT = os.path.join(HERE, "review")
os.makedirs(OUT, exist_ok=True)

def grid(name, cell, cols, picks):
    rows = (len(picks) + cols - 1) // cols
    at = Image.new("RGB", (cell * cols, cell * rows), (255, 0, 255))
    for i, p in enumerate(picks):
        n, s = p.rsplit(":", 1)
        f = os.path.join(RUN, "%s_s%s_pix_full.png" % (n, s))
        if not os.path.exists(f):
            print("MISSING", p); continue
        at.paste(Image.open(f).convert("RGB").resize((cell, cell), Image.BOX), ((i % cols) * cell, (i // cols) * cell))
    at.save(os.path.join(OUT, name + ".png"))
    open(os.path.join(OUT, name + ".txt"), "w").write("%d %d %s" % (cell, cols, " ".join(picks)))
    print("ok", name, at.size)

B = "u_court u_inn u_rest_a u_rest_b u_house_a u_house_b u_house_c u_house_d u_manor u_bank u_keep u_lift u_gemshop u_shrine u_market u_stable u_baths u_spire u_boathouse u_theatre u_stall_a u_stall_b".split()
P = ("u_shroom_a u_shroom_b u_shroom_c u_tree_glow u_tree_pink u_tree_gold u_fern u_crystal_a u_crystal_b u_crystal_c u_stalag u_rock u_lamp u_lamp_b u_bench u_fountain u_statue u_boat u_barge "
     "u_table u_cart u_flowerbed u_lily u_board u_sign u_brazier u_banner u_hitch u_arch u_pillar u_crates u_gazebo u_hedge").split()
G = "g_u_moss g_u_slate g_u_plaza g_u_rock g_u_shore f_u_tile w_u_stone".split()
I = "i_u_dining i_u_range i_u_ledger i_u_vault i_u_pool".split()
H = ("deepwatch deepscout deepcaptain lampmother reeve chef teahost noodleman miner gemcutter shroomer lakefisher stablehand liftman ferryman glassbard deepchild tenant bather starpriest "
     "brannoch sela quillon").split()
M = "m_horse m_grey m_ram m_lizard m_wolf m_stag m_beetle".split()

def sheets(tag, names, seeds, cell, per_row, rows_per):
    picks = ["%s:%d" % (n, s) for n in names for s in seeds]
    cols = per_row * len(seeds); step = cols * rows_per
    for k in range(0, len(picks), step):
        grid("ur_%s%d" % (tag, k // step + 1), cell, cols, picks[k:k + step])

if sys.argv[1] == "review":
    sheets("b", B, (11, 22, 33), 200, 2, 4)      # 6 x 4: 8 buildings a sheet
    sheets("p", P, (11, 33), 160, 4, 5)          # 8 x 5: 20 things a sheet
    sheets("g", G + I, (11, 22) if False else (11,), 160, 6, 2)
    sheets("h", H, (11, 22, 33), 160, 3, 4)      # 9 x 4: 12 people a sheet
    sheets("m", M, (11, 22, 33), 200, 2, 4)
    grid("ur_g2", 160, 6, ["%s:22" % n for n in G] + ["%s:33" % n for n in I])
else:
    for name, (cell, cols, picks) in json.load(open(sys.argv[2])).items():
        grid(name, int(cell), int(cols), picks.split())
print("PACK DONE")
