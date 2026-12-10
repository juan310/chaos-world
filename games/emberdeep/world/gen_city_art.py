# Claude, 2026-12-10: art for Solmere, the Sunlit City (Sir: "a beautiful large city ... inns with rooms and floors,
# soldiers' barracks, the city has to look bright and warm unlike the rest ... more new pets"). Drawn by SightForge
# Studio's pixel mode (SDXL + its pixel-art LoRA), the same model and settings as gen_world_art.py and gen_people.py,
# but with a bright, warm, sunny brief instead of the dark one. Reads SightForge's files only; writes only under
# runs\city_1210\ (a picture that is already there is kept, so the run can be stopped and started again).
#   python gen_city_art.py [--seeds 11,22] [group or name ...]   groups: building, prop, ground, people, pet, inside
import json, os, sys, time

APP = os.path.join(os.environ["LOCALAPPDATA"], "ClaudeEyesStudio", "app")
sys.path.insert(0, APP)
from eyeslib.sprite import pixelgen as PG  # noqa: E402
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "runs", "city_1210")

NAVY = "plain flat dark navy blue background"
GREY = "plain flat light grey background"
GREEN = "plain flat bright green background"
OBJ = ("pixel art, game asset sprite, {s}, one single object standing in the middle of the picture, top-down three-quarter "
       "rpg view, bright sunny fantasy city, warm vivid colours, warm golden sunlight from the upper left, isolated on a "
       "{b}, the whole object visible, crisp pixels")
TOP = ("pixel art, seamless tileable texture, {s}, top-down view looking straight down, flat even lighting, no perspective, "
       "the texture fills the whole image edge to edge, bright sunny fantasy rpg tileset, warm colours, crisp pixels")
FRONT = ("pixel art, seamless tileable texture, {s}, straight-on front view, flat even lighting, the texture fills the whole "
         "image edge to edge, bright fantasy rpg tileset, warm colours, crisp pixels")
FURN = ("pixel art, game asset sprite, {s}, one single piece of indoor furniture standing in the middle of the picture, "
        "top-down three-quarter rpg view, cosy fantasy interior, warm colours, soft light from the upper left, "
        "isolated on a {b}, the whole object visible, crisp pixels")
PIX = ("pixel art, chibi jrpg sprite, {s}, {v}, big head, short body, bold simple readable silhouette, strong contrast, "
       "vibrant colours, clean dark outlines, single character, centered, whole body visible, {b}")
PET = ("pixel art, chibi jrpg creature sprite, {s}, {v}, cute, small, bold simple readable silhouette, strong contrast, "
       "vibrant colours, clean dark outlines, single creature, centered, whole body visible, {b}")
NEG_T = PG.PIXEL_NEGATIVE + (", character, person, creature, animal, object, item, frame, border, text, perspective, "
                             "horizon, vanishing point, vignette, light rays, shadow")
NEG_O = PG.PIXEL_NEGATIVE + (", character, person, creature, ground, grass field, floor, scenery, landscape, sky, "
                             "several objects, sprite sheet, collage, text, logo, frame, border, cut off, cropped, cast shadow")
NEG_P = PG.PIXEL_NEGATIVE + ", multiple characters, sprite sheet, scenery, floor, shadow, frame, border, text"
STAND = "front view facing the viewer, standing, whole body"
SIDE = "side view facing right, standing on all fours, whole body"
B = "building"; P = "prop"; G = "ground"; H = "people"; A = "pet"; I = "inside"
# a second try for the pictures that came out as scenes or sheets: a plain white ground worked best
ONE = ("pixel art, game asset sprite, {s}, a single isolated object centered on a {b}, top-down three-quarter rpg view, "
       "bright warm vivid colours, the whole object visible with empty space around it, crisp pixels")
WHITE = "plain flat pure white background"
F = "fix"
SUBJ = {
    # ---- second tries, and three more buildings
    "c_barracks2": (F, ONE, "one long sandstone fortress barracks building with a red tiled roof, a big arched wooden door in the "
                            "middle, small square towers at both ends and red banners", WHITE),
    "c_house_a2": (F, ONE, "one two storey town house building with white plaster walls, a red terracotta tiled roof, blue window "
                           "shutters and flower boxes, a wooden front door", WHITE),
    "c_league": (F, ONE, "one rich merchant bank building with cream stone walls, golden trim, a green copper roof, a big arched "
                         "door and a hanging sign with golden scales", WHITE),
    "c_alchemist": (F, ONE, "one crooked little alchemist shop building with purple roof tiles, a round window glowing green, "
                            "a chimney with green smoke and a hanging potion bottle sign", WHITE),
    "c_smithy": (F, ONE, "one blacksmith forge building of sandstone with a red tiled roof, an open front with a glowing forge, "
                         "an anvil outside and a hanging hammer sign", WHITE),
    "c_bench2": (F, ONE, "one wooden park bench with iron arm rests", WHITE),
    "c_dummy2": (F, ONE, "one straw training dummy on a wooden post with a round painted target on its chest", WHITE),
    "c_hedge2": (F, ONE, "one neat trimmed rectangular green box hedge bush", WHITE),
    "c_well2": (F, ONE, "one round stone water well with a small red tiled roof on two wooden posts and a bucket", WHITE),
    "c_tent2": (F, ONE, "one army canvas tent, cream cloth with red trim, a triangular ridge tent with an open flap", WHITE),
    "c_crates2": (F, ONE, "one stack of three wooden crates and a barrel", WHITE),
    "i_stage2": (F, ONE, "one small low wooden stage platform with red curtains at the back", WHITE),
    "i_desk2": (F, ONE, "one large wooden writing desk with papers, an inkwell and a candle on it", WHITE),
    "i_counter2": (F, ONE, "one long polished wooden shop counter with a brass bell on it", WHITE),
    # ---- the city's buildings
    "c_inn": (B, OBJ, "a grand three storey inn with cream plaster walls, timber balconies with flowers, a red terracotta tiled roof, "
                      "many warm glowing windows, a wide arched door and a hanging golden sign", NAVY),
    "c_barracks": (B, OBJ, "a long sandstone soldiers barracks with a red tiled roof, a big arched doorway, a crossed swords emblem "
                           "over the door and red banners", NAVY),
    "c_guildhall": (B, OBJ, "a grand guild hall with white stone columns, a big arched double door, a golden compass emblem, "
                            "blue banners and a red tiled roof", NAVY),
    "c_temple": (B, OBJ, "a white marble temple with a big golden dome and a tall arched doorway", NAVY),
    "c_palace": (B, OBJ, "a bright white stone palace with golden domes, blue spires and a grand arched gate", NAVY),
    "c_menagerie": (B, OBJ, "a round pet shop pavilion with an orange and white striped tent roof, bird cages hanging by the door "
                            "and a paw print sign", NAVY),
    "c_beacon": (B, OBJ, "a tall white stone beacon tower with a great golden brazier of bright fire on top", NAVY),
    "c_gate": (B, OBJ, "a grand white stone city gatehouse with an open arch, two round towers with red cone roofs and golden banners", NAVY),
    "c_arena": (B, OBJ, "a round sandstone arena colosseum with rows of arches and red banners", NAVY),
    "c_house_a": (B, OBJ, "a two storey town house with white plaster walls, a red terracotta tiled roof, blue shutters and flower boxes", NAVY),
    "c_house_b": (B, OBJ, "a tall narrow three storey town house with warm yellow plaster walls, an orange tiled roof and a small balcony with flowers", NAVY),
    "c_house_c": (B, OBJ, "a small sandstone house with an orange tiled roof, an arched wooden door and potted plants", NAVY),
    "c_shop": (B, OBJ, "a cheerful shop with a red and white striped awning, a big window showing goods and a hanging sign", NAVY),
    "c_bakery": (B, OBJ, "a bakery with cream walls, a terracotta roof, loaves of bread in the window and a yellow striped awning", NAVY),
    "c_stall_a": (B, OBJ, "a market stall with a bright red striped cloth awning, full of fruit and vegetables", NAVY),
    "c_stall_b": (B, OBJ, "a market stall with a bright blue striped cloth awning, full of rolls of colourful cloth and rugs", NAVY),
    "c_stall_c": (B, OBJ, "a market stall with a bright yellow striped cloth awning, full of fish on ice and baskets", NAVY),
    "c_fountain": (B, OBJ, "a grand round white marble fountain with a golden sun statue in the middle and sparkling blue water", NAVY),
    "c_statue": (B, OBJ, "a white marble statue of a knight holding up a golden sun, on a pedestal", NAVY),
    "c_ship": (B, OBJ, "a bright wooden sailing ship with white and gold sails", NAVY),
    # ---- what stands in its streets
    "c_lamp": (P, OBJ, "a tall golden street lamp post with a warm glowing lantern at the top", NAVY),
    "c_planter": (P, OBJ, "a terracotta planter full of bright red, yellow and pink flowers", NAVY),
    "c_bench": (P, OBJ, "a white stone bench", NAVY),
    "c_tree_orange": (P, OBJ, "an orange tree with a round bright green crown full of oranges", GREY),
    "c_tree_blossom": (P, OBJ, "a cherry blossom tree with a big pink crown", GREY),
    "c_tree_cypress": (P, OBJ, "a tall slim green cypress tree", GREY),
    "c_palm": (P, OBJ, "a palm tree with a curved trunk and big green leaves", GREY),
    "c_banner": (P, OBJ, "a tall pole with a long hanging bright red and gold banner with a sun emblem", NAVY),
    "c_cart": (P, OBJ, "a merchant hand cart with two wheels loaded with colourful fruit", NAVY),
    "c_crates": (P, OBJ, "a stack of crates and baskets full of fruit and bread", NAVY),
    "c_dummy": (P, OBJ, "a straw training dummy on a wooden post with a wooden shield and an old helmet", NAVY),
    "c_rack": (P, OBJ, "a wooden weapon rack with spears, swords and round shields", NAVY),
    "c_hedge": (P, OBJ, "a short straight neat trimmed green hedge with small white flowers, seen from the front", GREY),
    "c_board": (P, OBJ, "a wooden notice board on two posts with many paper notes pinned to it", NAVY),
    "c_flowerbed": (P, OBJ, "a square flower bed of red and yellow tulips, seen from above", GREY),
    "c_boat": (P, OBJ, "a small bright wooden gondola boat with a striped canopy, seen from the side", GREY),
    "c_well": (P, OBJ, "a white stone well with a red tiled roof and flowers", NAVY),
    "c_cafe": (P, OBJ, "a small round cafe table with a striped parasol and two chairs", NAVY),
    "c_cage": (P, OBJ, "a golden bird cage on a tall stand", NAVY),
    "c_tent": (P, OBJ, "a soldier's tent of red and white striped cloth", NAVY),
    # ---- the ground
    "g_c_paving": (G, TOP, "warm sandstone paving slabs with thin joints", ""),
    "g_c_plaza": (G, TOP, "an ornate plaza floor of cream and terracotta tiles in a diamond pattern with small blue tiles", ""),
    "g_c_grass": (G, TOP, "a bright green lawn of short grass with tiny white and yellow flowers", ""),
    "g_c_brick": (G, TOP, "a red brick street laid in a herringbone pattern", ""),
    "g_c_sand": (G, TOP, "pale golden beach sand with a few small shells", ""),
    "g_c_water": (G, TOP, "clear bright turquoise shallow sea water with soft light ripples", ""),
    "f_marble": (G, TOP, "polished cream marble floor tiles with small golden diamond inlays", ""),
    "f_carpet": (G, TOP, "a rich red carpet with a golden pattern", ""),
    "w_plaster": (G, FRONT, "a warm cream plaster interior wall with a dark wooden wainscot along the bottom", ""),
    # ---- inside: what the old kit does not have
    "i_bunk": (I, FURN, "a wooden bunk bed with red blankets", NAVY),
    "i_desk": (I, FURN, "a large wooden desk with papers, an inkwell, a quill and a candle", NAVY),
    "i_trophy": (I, FURN, "a monster skull trophy mounted on a wooden wall plaque", NAVY),
    "i_bath": (I, FURN, "a round wooden bathtub full of steaming water", NAVY),
    "i_finebed": (I, FURN, "a large fine bed with a golden canopy and red silk blankets", NAVY),
    "i_stage": (I, FURN, "a small low wooden stage with a red curtain behind it", NAVY),
    "i_petbed": (I, FURN, "a round wicker pet basket with a soft blue cushion", NAVY),
    "i_counter": (I, FURN, "a polished wooden reception counter with a brass bell and a big guest book", NAVY),
    # ---- its people
    "sunguard": (H, PIX, "a city guard soldier, shining golden breastplate and open helmet with a red plume, red cape, holding a tall "
                         "spear and a round shield with a sun emblem", STAND, GREEN),
    "sergeant": (H, PIX, "a tough veteran woman sergeant, short grey hair, a black eyepatch, golden armour with a red sash, a sword at her hip",
                 "front view facing the viewer, standing with arms crossed, whole body", GREEN),
    "recruit": (H, PIX, "a nervous young soldier recruit, an oversized helmet, a simple padded tunic, holding a wooden practice sword", STAND, GREY),
    "commander": (H, PIX, "a proud old knight commander, ornate golden plate armour, a long white cape, a big white moustache, "
                          "holding a great sword point down", STAND, GREEN),
    "hostess": (H, PIX, "a cheerful innkeeper woman, curly red hair, a green dress with a white apron, holding a tray with two foaming mugs", STAND, GREY),
    "cook": (H, PIX, "a fat jolly cook, a tall white chef hat, a white apron, a big black moustache, holding a ladle", STAND, GREEN),
    "guildmaster": (H, PIX, "an old adventurer guild master, a wide brimmed brown hat with a feather, a long grey beard, a leather coat, "
                            "a golden compass medallion, leaning on a walking staff", STAND, GREY),
    "clerk": (H, PIX, "a thin guild clerk woman, round spectacles, brown hair in a bun, a blue vest, holding a quill and a big ledger", STAND, GREY),
    "keeper": (H, PIX, "a friendly animal keeper girl, a green tunic, big leather gloves, a small blue bird on her shoulder, holding a basket", STAND, GREY),
    "priestess": (H, PIX, "a priestess of the sun, white and gold robes, a golden sun circlet, long blonde hair, holding a staff topped "
                          "with a golden sun", STAND, GREEN),
    "prince": (H, PIX, "a rich merchant prince, big purple and gold robes, a jewelled turban, rings on his fingers, holding a coin purse", STAND, GREY),
    "child": (H, PIX, "a small happy child, messy brown hair, a patched yellow tunic, holding a wooden toy sword", STAND, GREY),
    "juggler": (H, PIX, "a street performer juggler, a red and yellow patched costume, a pointed cap with bells, juggling three balls", STAND, GREY),
    "sailor": (H, PIX, "an old sailor, a white beard, a blue striped shirt, a captain's cap, a pipe in his mouth", STAND, GREY),
    "courier": (H, PIX, "a young courier runner, a satchel full of letters across the chest, a short blue cape, a cap with a feather", STAND, GREY),
    "champion": (H, PIX, "an arena champion gladiator, huge muscles, a golden laurel crown, a red half cape, a leather harness, holding a trident", STAND, GREY),
    "alchemist": (H, PIX, "an eccentric alchemist, goggles on the forehead, singed white hair, a stained leather apron, holding a bubbling green flask", STAND, GREY),
    "lady_sun": (H, PIX, "an elegant noble lady in a bright yellow gown, holding a white parasol", STAND, GREEN),
    "gardener": (H, PIX, "an old gardener woman, a big straw hat, a green apron, holding a watering can", STAND, GREY),
    "veiled": (H, PIX, "a mysterious veiled woman in dark blue silk with golden jewellery, only her eyes showing", STAND, GREY),
    # ---- pets
    "p_emberfox": (A, PET, "a small fox with bright orange fur, a white chest and a fluffy tail tipped with a little flame", SIDE, GREEN),
    "p_suncat": (A, PET, "a small golden cat with big amber eyes and a tiny sun mark on its forehead", SIDE, GREEN),
    "p_owl": (A, PET, "a small round barn owl with a white heart shaped face and brown wings", "three-quarter view facing right, perched, whole body", GREEN),
    "p_tortoise": (A, PET, "a small tortoise with moss and tiny flowers growing on its shell", SIDE, GREY),
    "p_ferret": (A, PET, "a small ferret with cream fur, a brown mask and a little red scarf", SIDE, GREEN),
    "p_songbird": (A, PET, "a small round blue songbird with a golden chest", "side view facing right, standing, whole body", GREEN),
    "p_drake": (A, PET, "a tiny baby dragon with red scales, small wings and big eyes", SIDE, GREEN),
    "p_moth": (A, PET, "a big fluffy moth with glowing pale gold wings", "seen from above, wings spread, whole body", GREEN),
    "p_pup": (A, PET, "a chubby puppy with floppy ears, tan and white fur and a red collar", SIDE, GREEN),
    "p_hare": (A, PET, "a grey hare with long ears and a white tail", SIDE, GREEN),
    "p_crab": (A, PET, "a bright red crab with big claws and eyes on stalks", "front view, claws raised, whole body", GREEN),
    "p_golem": (A, PET, "a tiny clay golem with a round body, glowing yellow eyes and a small flower growing on its head", STAND, GREEN),
    "p_piglet": (A, PET, "a pink piglet with a curly tail", SIDE, GREEN),
    "p_monkey": (A, PET, "a small brown monkey with a long curled tail wearing a little red vest", SIDE, GREEN),
}
SEEDS = {B: [11, 22, 33, 44], P: [11, 22, 33], G: [11, 22], H: [11, 22, 33, 44], A: [11, 22, 33, 44], I: [11, 22, 33], F: [11, 22, 33]}


def main():
    args = sys.argv[1:]
    seeds = None
    if "--seeds" in args:
        i = args.index("--seeds"); seeds = [int(x) for x in args[i + 1].split(",")]; del args[i:i + 2]
    which = [n for n in SUBJ if not args or n in args or SUBJ[n][0] in args]
    os.makedirs(OUT, exist_ok=True)
    import torch
    t0 = time.time()
    pipe = PG._pipeline()
    try:
        pipe.enable_lora()
    except Exception:  # noqa: BLE001
        pass
    print("model ready in %.0fs" % (time.time() - t0), flush=True)
    for name in which:
        sub = SUBJ[name]
        grp, tpl = sub[0], sub[1]
        if tpl in (PIX, PET):
            prompt, neg = tpl.format(s=sub[2], v=sub[3], b=sub[4]), NEG_P
        else:
            prompt, neg = tpl.format(s=sub[2], b=sub[3]), (NEG_T if grp == G else NEG_O)
        for seed in seeds or SEEDS[grp]:
            f = os.path.join(OUT, "%s_s%d_pix_full.png" % (name, seed))
            if os.path.exists(f):
                continue
            t = time.time()
            g = torch.Generator("cuda").manual_seed(seed)
            im = pipe(prompt=prompt, negative_prompt=neg, num_inference_steps=30, guidance_scale=7.0, width=1024, height=1024,
                      generator=g).images[0]
            im.save(f)
            print(name, seed, "%.1fs" % (time.time() - t), flush=True)
    json.dump({k: list(v) for k, v in SUBJ.items()}, open(os.path.join(OUT, "subjects.json"), "w"), indent=1)
    print("DONE", OUT, "%.0fs" % (time.time() - t0), flush=True)


if __name__ == "__main__":
    main()
