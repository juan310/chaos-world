# Claude, 2026-12-10: art for Lumenhollow, the City Below (Sir: "an underground city, make it unique and beautiful with
# beautiful lakes and forest parks, restaurants, buildings, houses you can buy and rent ... unique building structures,
# more npcs, quests, companions, more unique soldiers patrolling") and for the mounts. The same SightForge pixel model and
# loop as gen_city_art.py (imported), with a glowing cavern brief. Reads SightForge's files only; writes only under
# runs\under_1210\ (a picture that is already there is kept, so the run can be stopped and started again).
#   python gen_under_art.py [--seeds 11,33] [group or name ...]   groups: building, prop, ground, people, mount, inside
import os, sys
import gen_city_art as C

C.OUT = os.path.join(C.HERE, "runs", "under_1210")
WHITE = C.WHITE
GREEN = C.GREEN
GREY = C.GREY
ONE = ("pixel art, game asset sprite, {s}, a single isolated object centered on a {b}, top-down three-quarter rpg view, "
       "fantasy underground cavern city, luminous glowing teal violet and amber colours, the whole object visible with "
       "empty space around it, crisp pixels")
TOP = ("pixel art, seamless tileable texture, {s}, top-down view looking straight down, flat even lighting, no perspective, "
       "the texture fills the whole image edge to edge, fantasy underground cavern rpg tileset, deep blue and teal colours, "
       "crisp pixels")
FRONT = ("pixel art, seamless tileable texture, {s}, straight-on front view, flat even lighting, the texture fills the whole "
         "image edge to edge, fantasy underground rpg tileset, crisp pixels")
FURN = ("pixel art, game asset sprite, {s}, a single isolated piece of indoor furniture centered on a {b}, top-down "
        "three-quarter rpg view, cosy fantasy interior, warm colours, the whole object visible, crisp pixels")
C.PIX = ("pixel art, chibi jrpg sprite, {s}, {v}, big head, short body, bold simple readable silhouette, strong contrast, "
         "vibrant colours, clean dark outlines, single character, centered, whole body visible, {b}")
C.PET = ("pixel art, jrpg creature sprite, {s}, {v}, wearing a brown leather saddle and bridle, no rider, bold simple "
         "readable silhouette, strong contrast, vibrant colours, clean dark outlines, single creature, centered, whole body "
         "visible, {b}")
STAND = C.STAND
SIDE = "side view facing right, standing on all four legs, whole body from nose to tail"
B = "building"; P = "prop"; G = C.G; H = "people"; M = "mount"; I = "inside"
C.SUBJ = {
    # ---- the city's buildings: carved stone, giant mushrooms, crystal and brass
    "u_court": (B, ONE, "one grand carved dark stone hall building with a huge glowing cyan crystal dome on top, tall arched "
                        "golden doors and teal banners", WHITE),
    "u_inn": (B, ONE, "one inn building made inside a giant glowing mushroom, a huge teal spotted mushroom cap as the roof, round "
                      "warm glowing windows in the thick white stalk, a round wooden door and a hanging lantern sign", WHITE),
    "u_rest_a": (B, ONE, "one lakeside restaurant pavilion building on wooden stilts with a curved teal tiled roof, open sides, "
                         "many hanging amber paper lanterns and small tables", WHITE),
    "u_rest_b": (B, ONE, "one round noodle house building of dark stone with a curved red and gold roof, rows of hanging red "
                         "lanterns, a steaming chimney and a wooden door with a bowl sign", WHITE),
    "u_house_a": (B, ONE, "one cosy carved stone cottage building with round glowing amber windows, a roof covered in glowing "
                          "green moss and a round wooden door", WHITE),
    "u_house_b": (B, ONE, "one small house building made from a mushroom with a big violet spotted mushroom cap roof, a white "
                          "stalk wall, a little round door and one round glowing window", WHITE),
    "u_house_c": (B, ONE, "one tall narrow town house building of dark blue slate with a teal copper roof, tall glowing crystal "
                          "windows and a brass door", WHITE),
    "u_house_d": (B, ONE, "one house building carved into a big pointed stalagmite rock, small glowing windows spiralling up it, "
                          "a wooden door at the bottom and a tiny balcony", WHITE),
    "u_manor": (B, ONE, "one rich manor house building of pale carved stone with a glass and brass crystal conservatory dome, "
                        "golden trim, glowing windows and a grand double door", WHITE),
    "u_bank": (B, ONE, "one counting house bank building of heavy dark stone with a great round brass vault door in the front, "
                       "golden coins sign and two blue crystal lamps", WHITE),
    "u_keep": (B, ONE, "one squat dark stone fortress keep building with battlements, glowing blue crystal lanterns, teal banners "
                       "with a silver star and a heavy iron gate", WHITE),
    "u_lift": (B, ONE, "one great mine lift tower building of iron and brass with a big cog wheel on top, chains, a cage "
                       "elevator door at the bottom and glowing amber lamps", WHITE),
    "u_gemshop": (B, ONE, "one gem cutter workshop building of dark stone with a glowing violet crystal growing through its "
                          "roof, a glowing furnace window and a hanging diamond sign", WHITE),
    "u_shrine": (B, ONE, "one small round shrine temple building of white stone with open columns and a giant glowing blue star "
                         "crystal floating above its roof", WHITE),
    "u_market": (B, ONE, "one covered market hall building with a curved roof of glowing green and blue glass panes on iron "
                         "arches, open front with crates of mushrooms", WHITE),
    "u_stable": (B, ONE, "one wooden stable building with a mossy roof, two wide stall doors, hay bales, a water trough and a "
                         "hanging horseshoe sign with a lantern", WHITE),
    "u_baths": (B, ONE, "one hot spring bath house building of pale stone with a round turquoise tiled dome, steam rising from "
                        "the roof and a curtain door with a wave sign", WHITE),
    "u_spire": (B, ONE, "one tall thin tower building made of glowing pale blue crystal with a brass observatory telescope dome "
                        "on top and a small door", WHITE),
    "u_boathouse": (B, ONE, "one wooden boathouse building with a mossy roof, a wide open boat door, coiled ropes, oars and "
                            "glowing blue glass floats hanging outside", WHITE),
    "u_theatre": (B, ONE, "one small round theatre building of dark stone with a purple and gold curtain entrance, glowing "
                          "golden mask sign and a ring of little lights", WHITE),
    "u_stall_a": (B, ONE, "one market stall with a glowing blue mushroom cap as its roof, a wooden counter with baskets of "
                          "glowing mushrooms", WHITE),
    "u_stall_b": (B, ONE, "one market stall with a striped teal and gold cloth awning, a counter of sparkling gems and crystals "
                          "and a hanging lantern", WHITE),
    # ---- what stands in its streets and parks
    "u_shroom_a": (P, ONE, "one giant tall glowing teal mushroom tree with a wide spotted cap and a thick pale stalk", WHITE),
    "u_shroom_b": (P, ONE, "one giant tall glowing violet mushroom tree with a wide cap and a thick pale stalk", WHITE),
    "u_shroom_c": (P, ONE, "one cluster of small glowing orange mushrooms growing on a mossy stone", WHITE),
    "u_tree_glow": (P, ONE, "one willow tree with a dark trunk and long hanging glowing light blue leaves", WHITE),
    "u_tree_pink": (P, ONE, "one tree with pale white bark and a round crown of softly glowing pink leaves", WHITE),
    "u_tree_gold": (P, ONE, "one tree with a twisted dark trunk and a round crown of glowing golden leaves", WHITE),
    "u_fern": (P, ONE, "one big bush of glowing green cave ferns", WHITE),
    "u_crystal_a": (P, ONE, "one tall cluster of glowing cyan crystals growing from a rock", WHITE),
    "u_crystal_b": (P, ONE, "one tall cluster of glowing violet crystals growing from a rock", WHITE),
    "u_crystal_c": (P, ONE, "one small cluster of glowing amber crystals growing from a rock", WHITE),
    "u_stalag": (P, ONE, "one tall pointed grey stalagmite rock with a little glowing moss", WHITE),
    "u_rock": (P, ONE, "one big mossy grey cave boulder", WHITE),
    "u_lamp": (P, ONE, "one iron street lamp post with a glowing blue crystal in a glass lantern on top", WHITE),
    "u_lamp_b": (P, ONE, "one wooden post with two hanging glowing amber paper lanterns", WHITE),
    "u_bench": (P, ONE, "one carved stone park bench with a teal cushion", WHITE),
    "u_fountain": (P, ONE, "one round stone fountain with glowing turquoise water and a tall glowing crystal in the middle", WHITE),
    "u_statue": (P, ONE, "one stone statue on a pedestal of a woman miner holding up a glowing lantern", WHITE),
    "u_boat": (P, ONE, "one small wooden rowing boat with a glowing lantern on a pole at the front, seen from above", WHITE),
    "u_barge": (P, ONE, "one long flat wooden river barge with a small cabin, a steering pole and glowing amber lanterns, seen "
                        "from above", WHITE),
    "u_table": (P, ONE, "one round outdoor restaurant table with a small lantern, bowls of food and two stools", WHITE),
    "u_cart": (P, ONE, "one wooden mine cart full of glowing blue crystals", WHITE),
    "u_flowerbed": (P, ONE, "one stone edged flower bed full of glowing blue and pink flowers", WHITE),
    "u_lily": (P, ONE, "one group of three big glowing green water lily pads with pink glowing flowers, seen from above", WHITE),
    "u_board": (P, ONE, "one wooden notice board on two posts with papers pinned to it and a small lantern", WHITE),
    "u_sign": (P, ONE, "one wooden signpost with a hanging board that shows a little house and a golden coin", WHITE),
    "u_brazier": (P, ONE, "one iron brazier bowl on a stand burning with bright blue flames", WHITE),
    "u_banner": (P, ONE, "one tall pole with a hanging teal banner with a silver star on it", WHITE),
    "u_hitch": (P, ONE, "one wooden hitching rail with a water trough and a hay bale", WHITE),
    "u_arch": (P, ONE, "one carved stone garden archway with glowing vines and two small hanging lanterns", WHITE),
    "u_pillar": (P, ONE, "one thick carved stone pillar with glowing blue runes", WHITE),
    "u_crates": (P, ONE, "one stack of two wooden crates and a barrel with glowing ore inside", WHITE),
    "u_gazebo": (P, ONE, "one small round park gazebo with stone columns and a glowing mushroom cap roof", WHITE),
    "u_hedge": (P, ONE, "one low trimmed hedge of glowing blue green moss bushes", WHITE),
    # ---- the ground
    "g_u_moss": (G, TOP, "a soft lawn of glowing teal and green cave moss with tiny glowing dots", ""),
    "g_u_slate": (G, TOP, "dark blue slate paving stones with thin lines of glowing teal moss between them", ""),
    "g_u_plaza": (G, TOP, "ornate round floor tiles of dark stone with teal and gold inlay patterns", ""),
    "g_u_rock": (G, TOP, "rough dark grey blue cavern rock floor", ""),
    "g_u_shore": (G, TOP, "pale smooth lake shore pebbles and sand", ""),
    # ---- inside
    "f_u_tile": (G, TOP, "polished dark teal and cream checkered floor tiles", ""),
    "w_u_stone": (G, FRONT, "a wall of pale carved stone blocks with a band of teal mosaic", ""),
    "i_u_dining": (I, FURN, "one round restaurant dining table with a white cloth, a glowing lantern, plates of food and four "
                            "chairs", WHITE),
    "i_u_range": (I, FURN, "one big iron kitchen cooking range with steaming pots and hanging pans", WHITE),
    "i_u_ledger": (I, FURN, "one tall clerk's wooden counting desk with a big open ledger book, stacks of gold coins and a "
                            "brass scale", WHITE),
    "i_u_vault": (I, FURN, "one heavy round brass vault door set in a stone frame", WHITE),
    "i_u_pool": (I, FURN, "one round stone hot spring bath pool with steaming turquoise water", WHITE),
    # ---- its people
    "deepwatch": (H, C.PIX, "a city guard soldier in dark teal plate armour with a glowing blue crystal on the chest, a closed helm "
                            "with a glowing visor slit, holding a tall halberd with a glowing crystal blade", STAND, GREEN),
    "deepscout": (H, C.PIX, "a city guard scout in a dark teal hooded cloak and leather armour, round glowing amber goggles, "
                            "holding a crossbow, a small lantern on the belt", STAND, GREEN),
    "deepcaptain": (H, C.PIX, "a stern woman guard captain in silver and teal plate armour with a long teal cape, short white "
                              "hair, a glowing blue crystal sword at her side", STAND, GREEN),
    "lampmother": (H, C.PIX, "an old wise queen with silver braided hair, a crown of glowing blue crystals, long deep blue and "
                             "gold robes, holding a tall lantern staff", STAND, GREEN),
    "reeve": (H, C.PIX, "a thin neat land agent man with round spectacles, a grey waistcoat, a big ring of brass keys on his belt "
                        "and a thick ledger book under his arm", STAND, GREEN),
    "chef": (H, C.PIX, "a jolly fat restaurant chef with a big moustache, white chef hat and apron, holding a steaming bowl", STAND, GREEN),
    "teahost": (H, C.PIX, "an elegant restaurant hostess in a long teal silk dress with gold trim, black hair in a bun with a "
                          "glowing flower, holding a paper lantern", STAND, GREEN),
    "noodleman": (H, C.PIX, "a cheerful old noodle cook with a headband, rolled sleeves and a red apron, holding long chopsticks "
                            "and a bowl of noodles", STAND, GREEN),
    "miner": (H, C.PIX, "a sturdy miner with a helmet with a glowing lamp, a dusty brown coat and a pickaxe over the shoulder", STAND, GREEN),
    "gemcutter": (H, C.PIX, "a young woman gem cutter with a leather apron, a magnifying lens over one eye and a glowing violet "
                            "gem in her hand", STAND, GREEN),
    "shroomer": (H, C.PIX, "a mushroom farmer girl with a wide hat shaped like a mushroom cap, a green dress and a basket of "
                           "glowing mushrooms", STAND, GREEN),
    "lakefisher": (H, C.PIX, "an old lake fisherman with a straw hat, a blue coat, a fishing rod and a glowing blue fish on a line", STAND, GREEN),
    "stablehand": (H, C.PIX, "a strong stable mistress with a red ponytail, riding boots and gloves, a brown leather vest, "
                             "holding a horse bridle", STAND, GREEN),
    "liftman": (H, C.PIX, "a brass engineer man with goggles on his forehead, oily overalls, a big wrench and a grey beard", STAND, GREEN),
    "ferryman": (H, C.PIX, "a quiet river ferryman in a long grey hooded cloak holding a long pole with a lantern on its tip", STAND, GREY),
    "glassbard": (H, C.PIX, "a musician in a purple coat and feathered cap playing a small glowing crystal harp", STAND, GREEN),
    "deepchild": (H, C.PIX, "a happy small child in a yellow raincoat holding a glowing blue balloon mushroom", STAND, GREEN),
    "tenant": (H, C.PIX, "a friendly townsman in a brown coat and green scarf carrying a travel bag and a rolled blanket", STAND, GREEN),
    "bather": (H, C.PIX, "a relaxed plump man in a white bath robe and wooden sandals with a towel on his head", STAND, GREEN),
    "starpriest": (H, C.PIX, "a calm priest in white and deep blue robes with a silver star on the chest, holding a glowing blue "
                             "star crystal", STAND, GREEN),
    # ---- three who may walk with you
    "brannoch": (H, C.PIX, "a stout broad miner warrior with a big braided ginger beard, a dented iron helmet with a lamp, heavy "
                           "leather armour, holding a huge two handed war hammer", STAND, GREEN),
    "sela": (H, C.PIX, "a graceful young dancer woman with short silver hair, a flowing violet and blue scarf, light leather "
                       "armour, holding two thin glowing blue curved blades", STAND, GREEN),
    "quillon": (H, C.PIX, "a lean young man deserter soldier in worn teal armour with a torn grey cloak, messy black hair, "
                          "amber goggles pushed up, holding a brass crossbow with a glowing crystal bolt", STAND, GREEN),
    # ---- mounts
    "m_horse": (M, C.PET, "a strong chestnut brown horse with a black mane", SIDE, GREEN),
    "m_grey": (M, C.PET, "a tall dapple grey war horse with a white mane and a blue saddle blanket", SIDE, GREEN),
    "m_ram": (M, C.PET, "a big shaggy white mountain ram with huge curled horns", SIDE, GREEN),
    "m_lizard": (M, C.PET, "a big friendly blue cave lizard with glowing teal spots along its back and a long tail", SIDE, GREEN),
    "m_wolf": (M, C.PET, "a huge grey dire wolf with a thick mane of fur and yellow eyes", SIDE, GREEN),
    "m_stag": (M, C.PET, "a noble white stag with glowing pale blue antlers", SIDE, GREEN),
    "m_beetle": (M, C.PET, "a giant round armoured beetle with a shiny violet shell and glowing amber spots", SIDE, GREEN),
}
C.SEEDS = {B: [11, 22, 33], P: [11, 33], G: [11, 22], H: [11, 22, 33], M: [11, 22, 33], I: [11, 33]}

if __name__ == "__main__":
    C.main()
