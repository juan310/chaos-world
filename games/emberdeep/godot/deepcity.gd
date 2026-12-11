extends "res://city.gd"
## Claude, 2026-12-10: Lumenhollow, the City Below (Sir: "an underground city ... unique and beautiful with beautiful
## lakes and forest parks restaurants buildings houses u can buy and rent ... more unique soldiers patrolling").
## A lit cavern under the ash, reached by river barge from any port (and from Solmere's pier):
##   the Lamphall on its court in the north, Glowcap Park and the Glasspond beside it, the Great Lift in the north-east;
##   Crystal Row (the Glasswrights, the Star Spire, the Counting House, Echo Hall, the Steamwell, Mirrormere Manor);
##   Lantern Square in the middle, on the west shore of the Mirrormere - a lake lit from below, with the Shrine of
##   the First Lamp on its island, a causeway and a footbridge out to it;
##   Lamp Row (the Capstool Inn, the Glass Market), the Shore Walk (the Mirrormere Table on its stilts, the boathouse),
##   the Glimmerwood in the south-west, Low Street (the Slurping Eel, the Deepwatch Keep, the Glowstable) and the
##   barge dock on the black river.
## The streets, ground, light and scenery are here; the people, quests, rooms and the houses to own are lumen.gd's.
## Pictures: SightForge (assets/under.png + under.json, world/gen_under_art.py).

const LAKE := Vector2(75.0, 45.0)
const LAKE_R := Vector2(19.5, 10.5)
const ISLE := Vector2(76.0, 44.5)
const ISLE_R := Vector2(7.0, 4.4)
const POND := Vector2(18.0, 11.0)
const POND_R := Vector2(6.0, 2.6)
const TEAL := Color(0.35, 0.95, 0.9)
const VIOLET := Color(0.75, 0.5, 1.0)
const AMBER := Color(1.0, 0.72, 0.36)
const PINK := Color(1.0, 0.55, 0.8)
const GOLD := Color(1.0, 0.86, 0.42)
const GREEN := Color(0.5, 1.0, 0.6)
const ICE := Color(0.6, 0.85, 1.0)
## the boards by the houses that are for sale: house -> where its board stands (tiles)
const BOARDS := {"home_moss": Vector2(23.2, 63.8), "home_violet": Vector2(36.8, 50.5), "home_slate": Vector2(25.7, 29.5),
	"home_stalag": Vector2(66.0, 72.5), "home_manor": Vector2(100.4, 29.5)}

var _estate := {}                    # house -> {"tag": the sign's Label, "door": its entry in doors, "board": sprite, "talk": its entry in _talk}
var _est_t := 0.0
var _lantern: Sprite2D               # the party's own light
var _keep_out: Array = []            # where nothing may be scattered (tiles)
var _wish_n := -1


func _data() -> void:
	W = 112
	H = 84
	ARRIVE = Vector2(45.5, 75.6)
	HOME_WORDS = "a Lumenhollow home"
	WINDOW = Color(1.0, 0.78, 0.46)
	DUMMIES = []
	BUILDINGS = [
		["u_court", 45.0, 14.0, "court", "The Lamphall"],
		["u_lift", 103.0, 15.0, "", "The Great Lift"],
		# Lampwick Lane
		["u_house_e", 58.0, 17.0, "house", ""], ["u_house_a", 66.5, 17.0, "house", ""], ["u_house_f", 75.0, 17.0, "house", ""],
		["u_house_c", 83.0, 17.0, "house", ""], ["u_house_b", 91.0, 17.0, "house", ""],
		# Crystal Row
		["u_gemshop", 13.0, 29.0, "gem", "The Glasswrights' Workshop"],
		["u_house_c", 22.0, 29.0, "home_slate", "The Slate House"],
		["u_spire", 31.0, 29.0, "spire", "The Star Spire"],
		["u_bank", 54.5, 29.0, "bank", "The Counting House"],
		["u_theatre", 66.0, 29.0, "theatre", "Echo Hall"],
		["u_baths", 79.0, 29.0, "baths", "The Steamwell"],
		["u_manor", 94.0, 29.0, "home_manor", "Mirrormere Manor"],
		# Lamp Row
		["u_inn", 12.5, 50.0, "inn", "The Capstool Inn"],
		["u_market", 23.5, 50.0, "market", "The Glass Market"],
		["u_house_b", 33.0, 50.0, "home_violet", "Violet Cap Cottage"],
		# the lake
		["u_shrine", 76.0, 46.2, "shrine", "Shrine of the First Lamp"],
		["u_rest_a", 64.0, 58.0, "table", "The Mirrormere Table"],
		["u_boathouse", 85.5, 58.0, "", "The Boathouse"],
		# the Glimmerwood
		["u_house_a", 19.0, 63.0, "home_moss", "Mosslight Cottage"],
		# Low Street
		["u_rest_b", 54.0, 72.0, "eel", "The Slurping Eel"],
		["u_house_d", 62.6, 72.0, "home_stalag", "The Stalagmite House"],
		["u_house_f", 69.4, 72.0, "house", ""],
		["u_keep", 80.0, 72.0, "keep", "The Deepwatch Keep"],
		["u_stable", 98.0, 72.0, "stable", "The Glowstable"],
	]
	PROPS = [
		# the Lamphall's court
		["u_brazier", 40.4, 15.4, "prop"], ["u_brazier", 49.6, 15.4, "prop"], ["u_banner", 41.0, 18.6, "post"], ["u_banner", 49.0, 18.6, "post"],
		["u_pillar", 38.6, 18.9, "big"], ["u_pillar", 51.4, 18.9, "big"], ["u_lamp", 43.4, 23.0, "post"], ["u_lamp", 47.6, 23.0, "post"],
		["u_lamp", 50.8, 16.4, "post"],
		# Lantern Square
		["u_fountain", 45.5, 44.6, "big"], ["u_statue", 41.0, 39.8, "big"], ["u_board", 50.6, 39.4, "prop"],
		["u_stall_a", 40.6, 48.0, "big"], ["u_stall_b", 50.6, 48.2, "big"], ["u_table", 49.6, 43.2, "prop"], ["u_table", 41.2, 44.0, "prop"],
		["u_bench", 45.5, 40.2, "prop"], ["u_bench", 45.5, 48.6, "prop"], ["u_lamp_b", 38.6, 37.8, "post"], ["u_lamp_b", 52.4, 37.8, "post"],
		["u_lamp_b", 38.6, 49.6, "post"], ["u_lamp_b", 52.4, 49.6, "post"], ["u_flowerbed", 48.6, 37.9, "flat"], ["u_flowerbed", 42.6, 49.4, "flat"],
		["u_tree_gold", 52.0, 45.6, "tree"],
		# Hollow Way
		["u_lamp", 43.4, 26.6, "post"], ["u_lamp", 47.6, 33.6, "post"], ["u_lamp", 43.4, 55.0, "post"], ["u_lamp", 47.6, 62.0, "post"],
		["u_lamp", 43.4, 67.6, "post"], ["u_banner", 47.6, 55.0, "post"], ["u_banner", 43.4, 62.0, "post"], ["u_lamp", 47.4, 76.2, "post"],
		# Crystal Row
		["u_lamp", 9.0, 32.4, "post"], ["u_lamp", 18.0, 32.4, "post"], ["u_lamp", 27.0, 32.4, "post"], ["u_lamp", 36.0, 32.4, "post"],
		["u_lamp", 50.0, 32.4, "post"], ["u_lamp", 61.0, 32.4, "post"], ["u_lamp", 73.5, 32.4, "post"], ["u_lamp", 87.0, 32.4, "post"],
		["u_lamp", 100.6, 32.4, "post"], ["u_crystal_b", 17.6, 29.4, "prop"], ["u_crystal_a", 8.6, 29.2, "prop"], ["u_cart", 18.6, 31.9, "prop"],
		["u_crystal_a", 34.6, 29.5, "prop"], ["u_crystal_c", 27.6, 29.4, "prop"], ["u_crates", 60.6, 29.4, "prop"], ["u_banner", 62.0, 29.2, "post"],
		["u_banner", 72.4, 29.2, "post"], ["u_bench", 74.4, 29.4, "prop"], ["u_flowerbed", 86.6, 29.5, "flat"], ["u_hedge", 88.6, 29.6, "prop"],
		["u_hedge", 99.6, 29.6, "prop"], ["u_tree_pink", 38.6, 28.6, "tree"], ["u_tree_gold", 49.0, 28.4, "tree"], ["u_shroom_b", 40.6, 34.4, "tree"],
		# Lampwick Lane and the lift yard
		["u_lamp_b", 54.0, 19.4, "post"], ["u_lamp_b", 62.4, 19.4, "post"], ["u_lamp_b", 70.8, 19.4, "post"], ["u_lamp_b", 79.0, 19.4, "post"],
		["u_lamp_b", 87.0, 19.4, "post"], ["u_lamp_b", 95.4, 19.4, "post"], ["u_shroom_c", 62.4, 17.2, "prop"], ["u_fern", 70.8, 17.2, "prop"],
		["u_shroom_c", 87.2, 17.2, "prop"], ["u_cart", 98.6, 14.6, "prop"], ["u_cart", 107.0, 17.6, "prop"], ["u_crates", 99.6, 16.4, "prop"],
		["u_crystal_a", 97.0, 11.6, "prop"], ["u_crystal_b", 100.2, 10.4, "prop"], ["u_crystal_a", 106.8, 12.6, "prop"], ["u_crystal_c", 98.6, 12.8, "prop"],
		["u_brazier", 100.6, 15.6, "prop"], ["u_brazier", 105.4, 15.6, "prop"], ["u_crystal_b", 107.0, 24.0, "prop"], ["u_stalag", 99.6, 24.6, "big"],
		["u_rock_b", 52.6, 11.0, "prop"], ["u_crystal_a", 54.4, 14.0, "prop"], ["u_stalag", 95.0, 12.0, "big"],
		# Glowcap Park and the Glasspond
		["u_gazebo", 30.0, 13.4, "arch"], ["u_arch", 37.6, 16.9, "arch"], ["u_bench", 14.0, 14.6, "prop"], ["u_bench", 22.0, 14.6, "prop"],
		["u_bench", 33.6, 17.9, "prop"], ["u_lamp_c", 10.0, 17.6, "prop"], ["u_lamp_c", 18.0, 17.6, "prop"], ["u_lamp_c", 26.0, 17.6, "prop"],
		["u_lamp_c", 34.6, 14.6, "prop"], ["u_flowerbed", 12.6, 18.4, "flat"], ["u_flowerbed", 22.6, 18.6, "flat"], ["u_flowerbed", 30.6, 18.6, "flat"],
		["u_lily", 15.4, 11.0, "sea"], ["u_lily", 20.8, 12.2, "sea"], ["u_hedge", 8.6, 19.8, "prop"], ["u_hedge", 26.2, 19.6, "prop"],
		["u_shroom_a", 26.0, 9.8, "tree"], ["u_shroom_b", 9.4, 10.2, "tree"], ["u_shroom_a", 35.4, 10.6, "tree"], ["u_shroom_b", 35.8, 20.6, "tree"],
		["u_shroom_a", 17.8, 20.6, "tree"], ["u_tree_pink", 8.8, 13.6, "tree"], ["u_tree_teal", 26.4, 13.4, "tree"],
		["u_shroom_c", 12.6, 14.4, "prop"], ["u_shroom_c", 24.4, 9.4, "prop"], ["u_fern", 36.0, 13.8, "prop"], ["u_fern", 20.6, 19.6, "prop"],
		# the Cap Gardens (between Crystal Row and the backs of Lamp Row)
		["u_shroom_a", 10.6, 37.4, "tree"], ["u_shroom_b", 18.4, 36.4, "tree"], ["u_tree_gold_b", 27.0, 37.2, "tree"], ["u_shroom_a", 33.0, 36.6, "tree"],
		["u_tree_pink", 36.2, 38.0, "tree"], ["u_flowerbed", 14.0, 35.0, "flat"], ["u_flowerbed", 29.6, 35.0, "flat"], ["u_bench", 19.6, 34.6, "prop"],
		["u_fountain_b", 23.0, 36.6, "big"], ["u_table", 13.6, 37.6, "prop"], ["u_shroom_c", 25.4, 38.0, "prop"], ["u_fern", 30.4, 38.0, "prop"],
		["u_hedge", 16.4, 38.2, "prop"], ["u_lamp_c", 21.0, 37.6, "prop"], ["u_lamp_c", 25.2, 35.4, "prop"],
		# Lamp Row
		["u_inn", 12.5, 50.0, "inn", "The Capstool Inn"],
		["u_market", 23.5, 50.0, "market", "The Glass Market"],
		["u_house_b", 33.0, 50.0, "home_violet", "Violet Cap Cottage"],
		# the lake
		["u_shrine", 76.0, 46.2, "shrine", "Shrine of the First Lamp"],
		["u_rest_a", 64.0, 58.0, "table", "The Mirrormere Table"],
		["u_boathouse", 85.5, 58.0, "", "The Boathouse"],
		# the Glimmerwood
		["u_house_a", 19.0, 63.0, "home_moss", "Mosslight Cottage"],
		# Low Street
		["u_rest_b", 54.0, 72.0, "eel", "The Slurping Eel"],
		["u_house_d", 62.6, 72.0, "home_stalag", "The Stalagmite House"],
		["u_house_f", 69.4, 72.0, "house", ""],
		["u_keep", 80.0, 72.0, "keep", "The Deepwatch Keep"],
		["u_stable", 98.0, 72.0, "stable", "The Glowstable"],
	]
	PROPS = [
		# the Lamphall's court
		["u_brazier", 40.4, 15.4, "prop"], ["u_brazier", 49.6, 15.4, "prop"], ["u_banner", 41.0, 18.6, "post"], ["u_banner", 49.0, 18.6, "post"],
		["u_pillar", 38.6, 18.9, "big"], ["u_pillar", 51.4, 18.9, "big"], ["u_lamp", 43.4, 23.0, "post"], ["u_lamp", 47.6, 23.0, "post"],
		["u_lamp", 50.8, 16.4, "post"],
		# Lantern Square
		["u_fountain", 45.5, 44.6, "big"], ["u_statue", 41.0, 39.8, "big"], ["u_board", 50.6, 39.4, "prop"],
		["u_stall_a", 40.6, 48.0, "big"], ["u_stall_b", 50.6, 48.2, "big"], ["u_table", 49.6, 43.2, "prop"], ["u_table", 41.2, 44.0, "prop"],
		["u_bench", 45.5, 40.2, "prop"], ["u_bench", 45.5, 48.6, "prop"], ["u_lamp_b", 38.6, 37.8, "post"], ["u_lamp_b", 52.4, 37.8, "post"],
		["u_lamp_b", 38.6, 49.6, "post"], ["u_lamp_b", 52.4, 49.6, "post"], ["u_flowerbed", 48.6, 37.9, "flat"], ["u_flowerbed", 42.6, 49.4, "flat"],
		["u_tree_gold", 52.0, 45.6, "tree"],
		# Hollow Way
		["u_lamp", 43.4, 26.6, "post"], ["u_lamp", 47.6, 33.6, "post"], ["u_lamp", 43.4, 55.0, "post"], ["u_lamp", 47.6, 62.0, "post"],
		["u_lamp", 43.4, 67.6, "post"], ["u_banner", 47.6, 55.0, "post"], ["u_banner", 43.4, 62.0, "post"], ["u_lamp", 47.4, 76.2, "post"],
		# Crystal Row
		["u_lamp", 9.0, 32.4, "post"], ["u_lamp", 18.0, 32.4, "post"], ["u_lamp", 27.0, 32.4, "post"], ["u_lamp", 36.0, 32.4, "post"],
		["u_lamp", 50.0, 32.4, "post"], ["u_lamp", 61.0, 32.4, "post"], ["u_lamp", 73.5, 32.4, "post"], ["u_lamp", 87.0, 32.4, "post"],
		["u_lamp", 100.6, 32.4, "post"], ["u_crystal_b", 17.6, 29.4, "prop"], ["u_crystal_a", 8.6, 29.2, "prop"], ["u_cart", 18.6, 31.9, "prop"],
		["u_crystal_a", 34.6, 29.5, "prop"], ["u_crystal_c", 27.6, 29.4, "prop"], ["u_crates", 60.6, 29.4, "prop"], ["u_banner", 62.0, 29.2, "post"],
		["u_banner", 72.4, 29.2, "post"], ["u_bench", 74.4, 29.4, "prop"], ["u_flowerbed", 86.6, 29.5, "flat"], ["u_hedge", 88.6, 29.6, "prop"],
		["u_hedge", 99.6, 29.6, "prop"], ["u_tree_pink", 38.6, 28.6, "tree"], ["u_tree_gold", 49.0, 28.4, "tree"], ["u_shroom_b", 40.6, 34.4, "tree"],
		# Lampwick Lane and the lift yard
		["u_lamp_b", 54.0, 19.4, "post"], ["u_lamp_b", 62.4, 19.4, "post"], ["u_lamp_b", 70.8, 19.4, "post"], ["u_lamp_b", 79.0, 19.4, "post"],
		["u_lamp_b", 87.0, 19.4, "post"], ["u_lamp_b", 95.4, 19.4, "post"], ["u_shroom_c", 62.4, 17.2, "prop"], ["u_fern", 70.8, 17.2, "prop"],
		["u_shroom_c", 87.2, 17.2, "prop"], ["u_cart", 98.6, 14.6, "prop"], ["u_cart", 107.0, 17.6, "prop"], ["u_crates", 99.6, 16.4, "prop"],
		["u_crystal_a", 97.0, 11.6, "prop"], ["u_crystal_b", 100.2, 10.4, "prop"], ["u_crystal_a", 106.8, 12.6, "prop"], ["u_crystal_c", 98.6, 12.8, "prop"],
		["u_brazier", 100.6, 15.6, "prop"], ["u_brazier", 105.4, 15.6, "prop"], ["u_crystal_b", 107.0, 24.0, "prop"], ["u_stalag", 99.6, 24.6, "big"],
		["u_rock_b", 52.6, 11.0, "prop"], ["u_crystal_a", 54.4, 14.0, "prop"], ["u_stalag", 95.0, 12.0, "big"],
		# Glowcap Park and the Glasspond
		["u_gazebo", 30.0, 13.4, "arch"], ["u_arch", 37.6, 16.9, "arch"], ["u_bench", 14.0, 14.6, "prop"], ["u_bench", 22.0, 14.6, "prop"],
		["u_bench", 33.6, 17.9, "prop"], ["u_lamp_c", 10.0, 17.6, "prop"], ["u_lamp_c", 18.0, 17.6, "prop"], ["u_lamp_c", 26.0, 17.6, "prop"],
		["u_lamp_c", 34.6, 14.6, "prop"], ["u_flowerbed", 12.6, 18.4, "flat"], ["u_flowerbed", 22.6, 18.6, "flat"], ["u_flowerbed", 30.6, 18.6, "flat"],
		["u_lily", 15.4, 11.0, "sea"], ["u_lily", 20.8, 12.2, "sea"], ["u_hedge", 8.6, 19.8, "prop"], ["u_hedge", 26.2, 19.6, "prop"],
		["u_shroom_a", 26.0, 9.8, "tree"], ["u_shroom_b", 9.4, 10.2, "tree"], ["u_shroom_a", 35.4, 10.6, "tree"], ["u_shroom_b", 35.8, 20.6, "tree"],
		["u_shroom_a", 17.8, 20.6, "tree"], ["u_tree_pink", 8.8, 13.6, "tree"], ["u_tree_teal", 26.4, 13.4, "tree"],
		["u_shroom_c", 12.6, 14.4, "prop"], ["u_shroom_c", 24.4, 9.4, "prop"], ["u_fern", 36.0, 13.8, "prop"], ["u_fern", 20.6, 19.6, "prop"],
		# the Cap Gardens (between Crystal Row and the backs of Lamp Row)
		["u_shroom_a", 10.6, 37.6, "tree"], ["u_shroom_b", 18.0, 36.6, "tree"], ["u_tree_gold", 25.0, 37.2, "tree"], ["u_shroom_a", 31.6, 36.4, "tree"],
		["u_tree_pink", 35.6, 39.6, "tree"], ["u_flowerbed", 14.0, 35.4, "flat"], ["u_flowerbed", 28.0, 35.0, "flat"], ["u_bench", 21.6, 35.2, "prop"],
		["u_table", 13.0, 39.6, "prop"], ["u_shroom_c", 23.0, 39.6, "prop"], ["u_fern", 30.0, 39.4, "prop"], ["u_hedge", 17.4, 39.8, "prop"],
		# Lamp Row
		["u_lamp_b", 9.0, 53.4, "post"], ["u_lamp_b", 18.4, 53.4, "post"], ["u_lamp_b", 28.6, 53.4, "post"], ["u_lamp_b", 40.4, 53.4, "post"],
		["u_table", 17.6, 50.6, "prop"], ["u_crates", 28.6, 50.6, "prop"], ["u_cart", 30.0, 52.6, "prop"], ["u_shroom_c", 8.4, 50.4, "prop"],
		# the Mirrormere: the island, the shores, the boats
		["u_tree_glow_b", 71.2, 43.4, "tree"], ["u_tree_glow_b", 81.0, 43.6, "tree"], ["u_lamp", 73.0, 47.6, "post"], ["u_lamp", 79.0, 47.6, "post"],
		["u_flowerbed", 72.0, 46.4, "flat"], ["u_brazier", 74.0, 46.6, "prop"], ["u_brazier", 78.0, 46.6, "prop"], ["u_shroom_c", 81.0, 46.2, "prop"],
		["u_lily", 60.0, 40.0, "sea"], ["u_lily", 66.0, 49.4, "sea"], ["u_lily", 86.0, 40.6, "sea"], ["u_lily", 88.4, 49.0, "sea"], ["u_lily", 70.0, 37.4, "sea"],
		["u_lily", 81.0, 52.0, "sea"], ["u_boat", 62.0, 46.6, "sea"], ["u_boat", 84.0, 51.6, "sea"], ["u_boat", 88.0, 43.0, "sea"], ["u_boat", 69.0, 52.6, "sea"],
		["u_lamp", 54.4, 43.4, "post"], ["u_lamp", 54.4, 46.6, "post"], ["u_lamp", 61.6, 43.4, "post"], ["u_lamp", 61.6, 46.6, "post"],
		["u_lamp", 74.4, 52.4, "post"], ["u_lamp", 77.6, 52.4, "post"],
		["u_tree_glow", 58.0, 33.4, "tree"], ["u_tree_glow", 65.0, 33.0, "tree"], ["u_tree_glow", 76.0, 33.0, "tree"], ["u_tree_glow", 86.4, 33.4, "tree"],
		["u_bench", 70.6, 33.2, "prop"], ["u_bench", 81.6, 33.2, "prop"], ["u_tree_glow", 96.6, 37.0, "tree"], ["u_tree_glow_b", 101.4, 43.4, "tree"],
		["u_tree_glow", 97.0, 49.0, "tree"], ["u_tree_pink", 101.0, 36.0, "tree"], ["u_tree_gold", 100.6, 53.0, "tree"], ["u_bench", 98.2, 47.2, "prop"], ["u_fountain_b", 99.2, 45.0, "big"],
		["u_flowerbed", 100.0, 39.6, "flat"], ["u_fern", 96.4, 53.6, "prop"], ["u_shroom_c", 101.4, 47.6, "prop"], ["u_lamp", 102.4, 41.0, "post"],
		["u_lamp", 102.4, 50.0, "post"], ["u_tree_glow", 107.0, 40.0, "tree"], ["u_shroom_a", 107.0, 52.0, "tree"], ["u_tree_pink", 107.2, 62.0, "tree"],
		# the Shore Walk
		["u_table", 58.0, 57.6, "prop"], ["u_table", 70.4, 57.6, "prop"], ["u_lamp_b", 56.0, 60.4, "post"], ["u_lamp_b", 72.6, 60.4, "post"],
		["u_lamp_b", 80.0, 60.4, "post"], ["u_lamp_b", 94.0, 60.4, "post"], ["u_crates", 88.6, 57.7, "prop"], ["u_boat", 81.4, 56.6, "sea"],
		["u_bench", 50.0, 57.6, "prop"], ["u_bench", 95.6, 57.6, "prop"], ["u_shroom_b", 49.0, 62.6, "tree"], ["u_fern", 59.0, 62.4, "prop"],
		["u_crystal_c", 73.6, 62.6, "prop"], ["u_tree_gold", 87.6, 64.4, "tree"], ["u_shroom_c", 94.0, 63.6, "prop"],
		# Low Street and the riverside
		["u_lamp", 50.0, 75.4, "post"], ["u_lamp", 59.0, 75.4, "post"], ["u_lamp", 66.0, 75.4, "post"], ["u_lamp", 73.0, 75.4, "post"],
		["u_lamp", 88.0, 75.4, "post"], ["u_lamp", 94.0, 75.4, "post"], ["u_lamp", 102.0, 75.4, "post"], ["u_banner", 75.0, 72.4, "post"],
		["u_banner", 85.0, 72.4, "post"], ["u_brazier", 77.2, 72.8, "prop"], ["u_brazier", 82.8, 72.8, "prop"], ["u_lamp", 84.8, 75.4, "post"],
		["u_hitch", 92.8, 72.5, "prop"], ["u_hitch", 103.4, 72.6, "prop"], ["u_crates", 58.9, 72.5, "prop"], ["u_table", 49.2, 72.6, "prop"],
		["u_crates", 49.0, 76.4, "prop"], ["u_crates", 41.6, 76.4, "prop"], ["u_cart", 51.6, 76.0, "prop"], ["u_barge", 52.0, 82.0, "sea"],
		["u_boat", 38.0, 81.0, "sea"], ["u_boat", 63.0, 81.6, "sea"], ["u_lamp", 46.6, 80.6, "post"], ["u_stalag", 70.0, 76.6, "big"],
		["u_crystal_a", 60.0, 76.6, "prop"], ["u_rock", 80.0, 76.6, "prop"], ["u_crystal_b", 97.0, 76.6, "prop"], ["u_stalag", 105.0, 76.4, "big"],
		# the Glimmerwood: the cottage's garden (the wood itself is planted in _scenery)
		["u_lamp_b", 15.4, 63.8, "post"], ["u_flowerbed", 22.4, 63.4, "flat"], ["u_bench", 16.0, 66.8, "prop"], ["u_hedge", 13.6, 63.4, "prop"],
		["u_lamp_c", 28.6, 57.0, "prop"], ["u_lamp_c", 33.0, 66.8, "prop"], ["u_lamp_c", 11.6, 68.0, "prop"], ["u_lamp_c", 26.0, 73.8, "prop"],
		["u_lamp_c", 38.0, 73.8, "prop"], ["u_arch_b", 41.4, 65.9, "arch"],
	]
	var row := [[8, 30], [104, 30]]
	var way := [[45, 20], [45, 75]]
	var shore := [[48, 58.5], [103.5, 58.5]]
	var low := [[48, 73], [104, 73]]
	var ring := [[39.4, 37.8], [52.4, 37.8], [52.4, 49.2], [39.4, 49.2]]
	var park := [[8, 15.5], [36, 15.5]]
	var wood := [[26.5, 54], [26.5, 64.6], [42, 64.6], [26, 64.6], [9.6, 64.6], [9.6, 73], [9.6, 64.6], [26.5, 64.6]]
	var east := [[104, 33], [104, 70]]
	PEOPLE = [
		# the people you can name
		["noll", "ferryman", "c", 44.4, 76.4, "npc:noll", "Talk to Ferryman Noll", 0.0, 0.0, false],
		["moth", "deepchild", "c", 47.6, 41.6, "npc:moth", "Talk to Moth", 3.5, 58.0, false],
		["fern", "shroomer", "c", 24.0, 16.6, "npc:fern", "Talk to Warden Fern", 3.0, 18.0, false],
		["wick", "lakefisher", "c", 57.4, 44.6, "npc:wick", "Talk to Old Wick", 0.0, 0.0, false],
		["garrow", "liftman", "c", 101.0, 16.6, "npc:garrow", "Talk to Garrow Brasshand", 0.8, 16.0, false],
		["dagna", "miner", "c", 98.6, 15.8, "npc:dagna", "Talk to Foreman Dagna", 1.5, 20.0, false],
		["dunmore", "tenant", "c", 37.0, 53.4, "npc:dunmore", "Talk to Dunmore the tinker", 2.5, 22.0, false],
		# the Deepwatch: pairs on the Row, the Way, the Shore and Low Street, round the Square; scouts in the parks
		["", "deepwatch", "c", 8.0, 30.0, "lum:watch", "Talk to the Deepwatch", 0.0, 30.0, false, row],
		["", "deepwatch", "c", 8.6, 30.5, "lum:watch", "Talk to the Deepwatch", 0.0, 30.0, false, null, "pair"],
		["", "deepwatch", "c", 45.0, 75.0, "lum:watch", "Talk to the Deepwatch", 0.0, 30.0, false, [way[1], way[0]]],
		["", "deepwatch", "c", 45.6, 75.5, "lum:watch", "Talk to the Deepwatch", 0.0, 30.0, false, null, "pair"],
		["", "deepwatch", "c", 103.5, 58.5, "lum:watch", "Talk to the Deepwatch", 0.0, 30.0, false, [shore[1], shore[0]]],
		["", "deepwatch", "c", 103.0, 59.0, "lum:watch", "Talk to the Deepwatch", 0.0, 30.0, false, null, "pair"],
		["", "deepwatch", "c", 48.0, 73.0, "lum:watch", "Talk to the Deepwatch", 0.0, 30.0, false, low],
		["", "deepwatch", "c", 48.6, 73.5, "lum:watch", "Talk to the Deepwatch", 0.0, 30.0, false, null, "pair"],
		["", "deepwatch", "c", 39.4, 37.8, "lum:watch", "Talk to the Deepwatch", 0.0, 28.0, false, ring],
		["", "deepwatch", "c", 40.0, 38.3, "lum:watch", "Talk to the Deepwatch", 0.0, 28.0, false, null, "pair"],
		["", "deepscout", "c", 8.0, 15.5, "lum:scout", "Talk to the scout", 0.0, 34.0, false, park],
		["", "deepscout", "c", 26.5, 54.0, "lum:scout", "Talk to the scout", 0.0, 34.0, false, wood],
		["", "deepscout", "c", 104.0, 33.0, "lum:scout", "Talk to the scout", 0.0, 34.0, false, east],
		# and the ones who stand: the Lamphall's doors, the Keep's, the Lift, the dock
		["", "deepwatch", "c", 42.4, 15.6, "lum:watch", "Talk to the Lamphall guard", 0.0, 0.0, false],
		["", "deepwatch", "c", 47.6, 15.6, "lum:watch", "Talk to the Lamphall guard", 0.0, 0.0, false],
		["", "deepwatch", "c", 78.4, 73.2, "lum:watch", "Talk to the Keep's sentry", 0.0, 0.0, false],
		["", "deepwatch", "c", 81.6, 73.2, "lum:watch", "Talk to the Keep's sentry", 0.0, 0.0, false],
		["", "deepwatch", "c", 105.0, 16.2, "lum:watch", "Talk to the Lift's sentry", 0.0, 0.0, false],
		["", "deepwatch", "c", 47.6, 77.4, "lum:watch", "Talk to the dock's sentry", 0.0, 0.0, false],
		["", "deepwatch", "c", 53.4, 46.0, "lum:watch", "Talk to the causeway's sentry", 0.0, 0.0, false],
		# the townsfolk
		["", "miner", "c", 103.4, 22.0, "lum:miner", "Talk to the miner", 3.0, 24.0, false],
		["", "miner", "c", 60.0, 73.4, "lum:miner", "Talk to the miner", 5.0, 26.0, false],
		["", "miner", "c", 70.0, 18.0, "lum:miner", "Talk to the miner", 5.0, 24.0, true],
		["", "gemcutter", "c", 16.0, 30.6, "talk", "Talk", 4.0, 22.0, true],
		["", "shroomer", "c", 20.0, 35.6, "lum:gardener", "Talk to the gardener", 4.0, 18.0, false],
		["", "lakefisher", "c", 93.6, 56.8, "lum:fisher", "Talk to the fisher", 0.0, 0.0, false],
		["", "teahost", "c", 40.0, 47.0, "lum:stallkeeper", "Talk to the stall-keeper", 0.0, 0.0, false],
		["", "bather", "c", 78.0, 30.8, "talk", "Talk", 3.0, 20.0, true],
		["", "deepchild", "c", 31.0, 16.4, "lum:child", "Talk to the child", 3.5, 56.0, true],
		["", "merchant", "s", 49.0, 46.6, "talk", "Talk", 3.0, 24.0, false],
		["", "lady", "s", 43.0, 41.6, "talk", "Talk", 3.0, 22.0, false],
		["", "noble", "s", 92.0, 31.0, "talk", "Talk", 5.0, 22.0, false],
		["", "scholar", "s", 34.0, 30.6, "talk", "Talk", 4.0, 22.0, false],
		["", "bard", "s", 66.0, 30.8, "talk", "Talk", 2.0, 20.0, false],
		["", "farmer", "s", 26.0, 51.6, "talk", "Talk", 5.0, 24.0, false],
		["", "herbalist", "s", 14.0, 16.6, "talk", "Talk", 4.0, 22.0, true],
		["", "hunter", "s", 32.0, 64.8, "talk", "Talk", 5.0, 26.0, true],
		["", "merchant", "s", 68.0, 58.6, "talk", "Talk", 5.0, 24.0, false],
		["", "lady", "s", 62.0, 18.0, "talk", "Talk", 5.0, 22.0, true],
		["", "noble", "s", 45.6, 17.4, "talk", "Talk", 2.5, 20.0, false],
		["", "farmer", "s", 96.0, 73.6, "talk", "Talk", 4.0, 24.0, false],
		["", "lady", "s", 77.0, 49.8, "talk", "Talk", 1.2, 18.0, false],
		# the glow-moths
		["", "p_moth", "c", 21.0, 9.6, "lum:moths", "Watch the glow-moths", 2.5, 26.0, false],
		["", "p_moth", "c", 28.6, 60.6, "lum:moths", "Watch the glow-moths", 3.0, 26.0, false],
		["", "p_moth", "c", 99.0, 44.6, "lum:moths", "Watch the glow-moths", 2.5, 26.0, false],
	]
	POINTS = [
		[45.5, 46.0, "lum:font", "Drink from the Lumen Font"], [41.0, 40.8, "lum:statue", "Read the statue's plaque"],
		[50.6, 40.2, "lum:board", "Read the notice board"], [40.6, 49.0, "lum:skewers", "The mushroom stall"], [50.6, 49.2, "stall", "The crystal stall"],
		[45.5, 80.4, "lum:barge", "The barge: take ship"], [103.0, 15.8, "lum:lift", "The Great Lift"], [30.0, 13.6, "lum:gazebo", "Rest in the gazebo"],
		[18.0, 13.9, "lum:pond", "Look into the Glasspond"], [64.0, 59.4, "lum:menu", "Read the Mirrormere Table's menu"],
		[85.5, 58.4, "lum:boats", "The boathouse"], [76.0, 57.4, "lum:lake", "Look out over the Mirrormere"],
	]
	SPOTS = {"cap1": Vector2(24.6, 13.6), "cap2": Vector2(10.4, 74.0), "cap3": Vector2(80.4, 46.8), "track1": Vector2(34.4, 66.6),
		"track2": Vector2(100.4, 41.6), "stag": Vector2(11.4, 13.6), "ledger": Vector2(88.6, 59.6), "shard": Vector2(47.6, 45.6),
		"lantern1": Vector2(50.8, 17.4), "lantern2": Vector2(46.6, 79.6), "lantern3": Vector2(84.8, 76.2)}
	LINES = {
		"lum:statue": ["\"THE FIRST MINER. She came down out of the ash with a lamp and forty families, and struck light from the rock. The lamp is on the island. It has not gone out.\""],
		"lum:board": ["NOTICE: Houses for sale - Mosslight Cottage, Violet Cap Cottage, the Slate House, the Stalagmite House, Mirrormere Manor. Apply to Reeve Pell, the Counting House.",
			"NOTICE: The Great Lift is CLOSED until further cog. - G. Brasshand", "NOTICE: Echo Hall, nightly: Lyra Glass and the eleven notes. Dancing by S. Windglass.",
			"NOTICE: Lost - one tuning crystal, blue, sings. Reward. Ask at Echo Hall.", "NOTICE: The Deepwatch pays for cleared dungeons and slain horrors. See Captain Varn, the Keep.",
			"NOTICE: Do NOT pick the glowcaps in the park. They know. - Warden Mossback"],
		"lum:pond": ["The Glasspond: so still it holds the whole glowing park upside down. Something pale moves under the lilies and is gone.",
			"Your own face, lit teal from below, and behind it the roof of the world."],
		"lum:menu": ["TONIGHT: Pale lake pike in brown butter. Fire-broth with cave pepper. Glowcap tart. The Lantern Feast (for the brave). - Chef T. Ruo. NO SUBSTITUTIONS."],
		"lum:boats": ["Oars, nets, coiled rope, and a row of little lanterns waiting to be lit. The boats go out at dusk for the pale pike.",
			"Somebody has carved a fish into the doorpost. The fish is winking."],
		"lum:lake": ["The Mirrormere, lit from below: the island with its one steady lamp, the boats' lanterns, the willows trailing light in the water.",
			"Under the surface, slow pale shapes turn in the glow. The whole city is there too, upside down, and slightly better."],
		"lum:miner": ["\"Crystal's good this year. Rock sings when you hit it right.\"", "\"Lift's stuck, so it's the barge for every crate. My back knows about it.\"",
			"\"Don't go below the Low Gates. Not for crystal, not for anything.\"", "\"Foreman Dagna's up at the Lift yard, shouting at a cog.\""],
		"lum:gardener": ["\"Everything you see by, somebody grew. That's the Mosswardens' whole creed.\"", "\"The pink trees came up on their own the year the ash fell. We took it kindly.\""],
		"lum:fisher": ["\"Shhh. He's down there. Old Wick says he winks. I say fish don't wink. ...He winked at me Tuesday.\"", "\"Lake fish for the Table, river fish for the Eel. Everybody eats.\""],
		"lum:stallkeeper": ["\"Roast caps! Hot off the coals! One bite and you'll never miss the sun!\"", "\"Skewers on the left, stew on the right, napkins are your sleeve.\""],
		"lum:child": ["\"Moth says she's counted all the lanterns. She HASN'T. I counted more.\"", "\"If you see the stag you have to stand really still. I stood still for a whole hour. I saw a beetle.\""],
		"lum:moths": ["The glow-moths drift up in a slow spiral, like sparks that have decided not to go out.", "One lands on your lantern, considers it a relative, and stays a while."],
		"talk": ["\"First time below? Mind your eyes - give them a minute and the whole city comes up out of the dark.\"", "\"The Capstool for a bed, the Mirrormere Table for a dinner you'll tell your grandchildren about.\"",
			"\"Buy a house here and let it. The Reeve brings you the rent every dawn, regular as the lamps.\"", "\"The Deepwatch walk in pairs. The scouts walk alone. Nobody asks the scouts why.\"",
			"\"They say there's a star you can see from the Spire. One. We're very proud of it.\"", "\"Solmere has its sun. We made our own light, and we made it prettier.\"",
			"\"Jessa at the Glowstable breeds beasts for the dark. A strider will walk on a wall if you ask it nicely.\"", "\"Three powers down here: the Watch, the Glasswrights and the Mosswardens. Help them and the Lampmother hears of it.\""],
	}
	_keep_out = [Rect2(13, 54, 11, 11), Rect2(43, 53, 5, 24), Rect2(6, 71, 8, 6), Rect2(32, 65, 5, 3)]


func _town(m):
	return m.lumen


func _sheet(m) -> Array:
	return [m._under_atlas, m._under_rects]


func label() -> String:
	return "Lumenhollow, the City Below"


# ------------------------------------------------------------------------------------------------ the ground
func _oval(c: Vector2, r: Vector2, letter: String, wobble := 0.0) -> void:
	for y in range(int(c.y - r.y) - 2, int(c.y + r.y) + 3):
		for x in range(int(c.x - r.x) - 2, int(c.x + r.x) + 3):
			var d := Vector2((x + 0.5 - c.x) / r.x, (y + 0.5 - c.y) / r.y)
			var edge := 1.0 + wobble * (sin(x * 0.9 + y * 0.35) * 0.5 + sin(y * 1.3 - x * 0.2) * 0.5)
			if d.length() <= edge and x >= 0 and y >= 0 and x < W and y < H:
				_g[y * W + x] = letter.unicode_at(0)


func _wall_n(x: int) -> int:
	return clampi(5 + int(round(1.6 * sin(x * 0.35) + 1.2 * sin(x * 0.13 + 1.7))), 3, 7)


func _wall_w(y: int) -> int:
	return clampi(3 + int(round(1.1 * sin(y * 0.4) + 0.8 * sin(y * 0.17 + 2.0))), 2, 4)


func _wall_e(y: int) -> int:
	return clampi(3 + int(round(1.1 * sin(y * 0.33 + 4.0) + 0.8 * sin(y * 0.21))), 2, 4)


func _plan() -> void:
	_g = PackedByteArray()
	_g.resize(W * H)
	_fill(0, 0, W - 1, H - 1, "r")
	# the green: Glowcap Park, the Cap Gardens, the Willow Shore, and the Glimmerwood's darker floor
	_fill(4, 6, 37, 22, "m")
	_fill(4, 33, 37, 39, "m")
	_fill(53, 32, 102, 34, "m")
	_fill(95, 32, 108, 57, "m")
	_fill(4, 54, 42, 76, "f")
	_oval(Vector2(19.5, 63.4), Vector2(7.0, 4.2), "m", 0.08)          # the cottage's clearing
	# the Mirrormere, its shore and its island; the Glasspond
	_oval(LAKE, LAKE_R + Vector2(2.0, 1.8), "s", 0.05)
	_oval(LAKE, LAKE_R, "w", 0.05)
	_oval(ISLE, ISLE_R, "s", 0.06)
	_oval(ISLE, ISLE_R - Vector2(1.2, 1.0), "m", 0.06)
	_oval(POND, POND_R + Vector2(1.0, 0.9), "s", 0.05)
	_oval(POND, POND_R, "w", 0.05)
	# the stream out of the lake, and the black river along the south
	_fill(89, 55, 92, 77, "s")
	_fill(90, 52, 91, 77, "w")
	_fill(0, 77, W - 1, H - 1, "w")
	# streets
	_fill(44, 14, 46, 76, "p")                        # Hollow Way
	_fill(6, 29, 105, 31, "p")                        # Crystal Row
	_fill(6, 50, 43, 52, "p")                         # Lamp Row
	_fill(53, 17, 104, 18, "p")                       # Lampwick Lane
	_fill(102, 16, 104, 28, "p")                      # the Lift road
	_fill(47, 72, 105, 74, "p")                       # Low Street
	_fill(47, 58, 105, 59, "p")                       # the Shore Walk
	_fill(103, 32, 105, 71, "p")                      # the east road
	_fill(6, 15, 7, 49, "p")                          # the west lane
	_fill(8, 15, 43, 16, "p")                         # the park walk
	_fill(26, 53, 27, 64, "p")                        # into the Glimmerwood
	_fill(9, 64, 43, 65, "p")
	_fill(9, 66, 10, 72, "p")                         # down to the Old Glade
	_oval(Vector2(9.8, 73.6), Vector2(3.4, 2.2), "m", 0.08)
	_fill(38, 37, 53, 49, "z")                        # Lantern Square
	_fill(38, 14, 52, 18, "z")                        # the Lamphall's court
	_fill(98, 13, 107, 18, "z")                       # the Lift yard
	_fill(40, 75, 52, 76, "z")                        # the dock's quay
	_fill(72, 45, 80, 47, "z")                        # the shrine's step
	# planks: the causeway and the footbridge to the island, the bridges over the stream, the dock
	_fill(54, 44, 69, 45, "d")
	_fill(75, 49, 76, 57, "d")
	_fill(89, 58, 92, 59, "d")
	_fill(89, 72, 92, 74, "d")
	_fill(44, 77, 47, 80, "d")
	# the cavern's walls, rough all the way round, and the river's far bank
	for x in W:
		_fill(x, 0, x, _wall_n(x) - 1, "x")
		_fill(x, H - 2 - (1 if sin(x * 0.45) + sin(x * 0.17 + 1.0) > 0.7 else 0), x, H - 1, "x")
	for y in H - 2:
		_fill(0, y, _wall_w(y) - 1, y, "x")
		_fill(W - _wall_e(y), y, W - 1, y, "x")
	for c in [Vector2(0, 0), Vector2(W, 0)]:          # rounded shoulders
		for y in 12:
			for x in 12:
				var px := int(c.x) + (x if c.x == 0 else -x - 1)
				if Vector2(x, y).length() < 9.5 + sin(x * 1.3 + y) * 0.8:
					_g[y * W + px] = "x".unicode_at(0)


func _ground() -> Dictionary:
	var moss := _gtex("g_u_moss", Color(0.20, 0.52, 0.44))
	var rock := _gtex("g_u_rock", Color(0.27, 0.29, 0.38))
	var wood: Image = moss.duplicate()
	wood.adjust_bcs(0.74, 1.0, 0.9)
	var wall: Image = rock.duplicate()
	wall.adjust_bcs(0.42, 1.05, 0.8)
	var face: Image = rock.duplicate()
	face.adjust_bcs(0.78, 1.1, 0.9)
	return {"r": rock, "m": moss, "f": wood, "p": _gtex("g_u_slate", Color(0.24, 0.30, 0.44)), "z": _gtex("g_u_plaza", Color(0.30, 0.36, 0.46)),
		"s": _gtex("g_u_shore", Color(0.66, 0.68, 0.64)), "x": wall, "X": face, "w": _water()}


## the lake's water, made here: slow bright ripples on deep teal, a tile that repeats
func _water() -> Image:
	var n := 128
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var pal := [Color(0.05, 0.30, 0.46), Color(0.07, 0.40, 0.55), Color(0.10, 0.52, 0.64), Color(0.22, 0.72, 0.78), Color(0.62, 0.96, 0.94)]
	for y in n:
		for x in n:
			var u := x * TAU / n
			var v := y * TAU / n
			var h := sin(u + 3.0 * v + 1.2 * sin(2.0 * u)) + 0.7 * sin(2.0 * u + 5.0 * v + 2.0) + 0.5 * sin(3.0 * u + 8.0 * v + 1.4 * sin(u) + 4.0) \
				+ 0.3 * sin(u + 13.0 * v + 0.7)
			var t := clampf((h + 2.5) / 5.0, 0.0, 1.0)
			var k := 4 if t > 0.93 else clampi(int(t * 4.2), 0, 3)
			im.set_pixel(x, y, pal[k])
	return im


func _open_ground(c: String) -> bool:
	return c in ["r", "m", "f", "s"]


func _tile(im: Image, dst: Vector2i, x: int, y: int, c: String, tex: Dictionary) -> void:
	var ti := int(T)
	var cell := Rect2i(dst, Vector2i(ti, ti))
	if c == "d":                              # planks, with a rail where they run over water
		im.fill_rect(cell, Color(0.40, 0.30, 0.26))
		var along := gat(x - 1, y) in ["d", "s", "z", "p"] or gat(x + 1, y) in ["d", "s", "z", "p"]
		for k in 4:
			if along:
				im.fill_rect(Rect2i(dst + Vector2i(k * 8, 0), Vector2i(1, ti)), Color(0.26, 0.19, 0.18))
			else:
				im.fill_rect(Rect2i(dst + Vector2i(0, k * 8), Vector2i(ti, 1)), Color(0.26, 0.19, 0.18))
		im.fill_rect(Rect2i(dst + Vector2i((x * 13 + y * 7) % 22 + 4, (x * 5 + y * 11) % 22 + 4), Vector2i(3, 2)), Color(0.50, 0.40, 0.33))
		var rail := Color(0.20, 0.52, 0.56)
		if gat(x, y - 1) == "w":
			im.fill_rect(Rect2i(dst, Vector2i(ti, 3)), rail)
		if gat(x, y + 1) == "w":
			im.fill_rect(Rect2i(dst + Vector2i(0, ti - 4), Vector2i(ti, 4)), Color(0.15, 0.36, 0.42))
		if gat(x - 1, y) == "w":
			im.fill_rect(Rect2i(dst, Vector2i(3, ti)), rail)
		if gat(x + 1, y) == "w":
			im.fill_rect(Rect2i(dst + Vector2i(ti - 3, 0), Vector2i(3, ti)), rail)
		return
	var key := c
	if c == "x" and ((gat(x, y + 1) != "x" and y < H - 3) or gat(x, y - 1) == "w"):
		key = "X"                             # the wall's lit foot, where it meets the cavern floor (and the river's far bank)
	var src: Image = tex[key]
	im.blit_rect(src, Rect2i((x * ti) % src.get_width(), (y * ti) % src.get_height(), ti, ti), dst)
	if c == "x":
		if key == "X":
			im.fill_rect(Rect2i(dst, Vector2i(ti, 2)), Color(0.10, 0.11, 0.17))
			im.fill_rect(Rect2i(dst + Vector2i(0, ti - 5), Vector2i(ti, 5)), Color(0.07, 0.08, 0.13))
			im.fill_rect(Rect2i(dst + Vector2i((x * 11) % 20 + 5, 6), Vector2i(2, ti - 14)), Color(0.16, 0.18, 0.27))
			if (x * 7 + y * 3) % 4 == 0:      # a seam of crystal in the rock
				im.fill_rect(Rect2i(dst + Vector2i((x * 5) % 18 + 6, 10), Vector2i(3, 9)), Color(0.35, 0.85, 0.9))
				im.fill_rect(Rect2i(dst + Vector2i((x * 5) % 18 + 7, 8), Vector2i(1, 13)), Color(0.75, 1.0, 1.0))
		elif (x * 31 + y * 17) % 23 == 0:
			im.fill_rect(Rect2i(dst + Vector2i((x * 3) % 20 + 5, (y * 7) % 20 + 5), Vector2i(2, 4)), Color(0.30, 0.42, 0.62))
		return
	if c == "w":                              # bright shallows along every shore
		var sh := Color(0.50, 0.93, 0.90)
		var sh2 := Color(0.20, 0.68, 0.74)
		if not gat(x, y - 1) in ["w", "d"]:
			im.fill_rect(Rect2i(dst, Vector2i(ti, 7)), Color(0.04, 0.20, 0.32))       # the bank's shadow
			im.fill_rect(Rect2i(dst + Vector2i(0, 7), Vector2i(ti, 2)), sh2)
		if not gat(x, y + 1) in ["w", "d", "x"]:
			im.fill_rect(Rect2i(dst + Vector2i(0, ti - 6), Vector2i(ti, 3)), sh2)
			im.fill_rect(Rect2i(dst + Vector2i(0, ti - 3), Vector2i(ti, 3)), sh)
		if not gat(x - 1, y) in ["w", "d", "x"]:
			im.fill_rect(Rect2i(dst + Vector2i(3, 0), Vector2i(3, ti)), sh2)
			im.fill_rect(Rect2i(dst, Vector2i(3, ti)), sh)
		if not gat(x + 1, y) in ["w", "d", "x"]:
			im.fill_rect(Rect2i(dst + Vector2i(ti - 6, 0), Vector2i(3, ti)), sh2)
			im.fill_rect(Rect2i(dst + Vector2i(ti - 3, 0), Vector2i(3, ti)), sh)
		return
	if c in ["p", "z"]:                       # kerbs: a dark stone edge to the open ground, a pale quay edge to the water
		for dd in [[0, -1], [0, 1], [-1, 0], [1, 0]]:
			var n := gat(x + int(dd[0]), y + int(dd[1]))
			var edge := Color(0.13, 0.16, 0.25)
			var wd := 3
			if n == "w":
				edge = Color(0.46, 0.56, 0.66)
				wd = 6
			elif c == "z" and n == "p" or c == "p" and n == "z":
				edge = Color(0.20, 0.42, 0.46)
				wd = 1
			elif not _open_ground(n):
				continue
			if dd[1] == -1:
				im.fill_rect(Rect2i(dst, Vector2i(ti, wd)), edge)
			elif dd[1] == 1:
				im.fill_rect(Rect2i(dst + Vector2i(0, ti - wd), Vector2i(ti, wd)), edge)
			elif dd[0] == -1:
				im.fill_rect(Rect2i(dst, Vector2i(wd, ti)), edge)
			else:
				im.fill_rect(Rect2i(dst + Vector2i(ti - wd, 0), Vector2i(wd, ti)), edge)
	elif c in ["m", "f", "s"]:                # moss creeps a little over the rock, the shore over the moss
		for dd in [[0, -1], [0, 1], [-1, 0], [1, 0]]:
			var n2 := gat(x + int(dd[0]), y + int(dd[1]))
			if (c == "s" and n2 in ["m", "f", "r"]) or (c != "s" and n2 == "r"):
				var e2 := Color(0.44, 0.47, 0.46) if c == "s" else Color(0.10, 0.30, 0.27)
				for k in 4:
					var o := (x * 7 + y * 13 + k * 9) % 26
					if dd[1] == -1:
						im.fill_rect(Rect2i(dst + Vector2i(o, 0), Vector2i(5, 2)), e2)
					elif dd[1] == 1:
						im.fill_rect(Rect2i(dst + Vector2i(o, ti - 2), Vector2i(5, 2)), e2)
					elif dd[0] == -1:
						im.fill_rect(Rect2i(dst + Vector2i(0, o), Vector2i(2, 5)), e2)
					else:
						im.fill_rect(Rect2i(dst + Vector2i(ti - 2, o), Vector2i(2, 5)), e2)


## water and rock stop the party: one box for every run of them along a row
func _edges() -> void:
	for y in H:
		var x := 0
		while x < W:
			if _g[y * W + x] == 119 or _g[y * W + x] == 120:      # "w", "x"
				var x0 := x
				while x < W and (_g[y * W + x] == 119 or _g[y * W + x] == 120):
					x += 1
				_box(Rect2(x0 * T, y * T, (x - x0) * T, T), false)
			else:
				x += 1


# ------------------------------------------------------------------------------------------------ buildings and things
func _building(b: Array) -> void:
	var n_signs := _signs.size()
	var n_doors := doors.size()
	super._building(b)
	var house := str(b[3])
	if solmere != null and solmere.estate_of(house) != "" and doors.size() > n_doors:
		_estate[house] = {"tag": (_signs[-1][0] as Node2D).get_child(0) if _signs.size() > n_signs else null, "door": doors[-1], "name": str(b[4])}


func _building_more(name: String, feet: Vector2, w: float, h: float) -> bool:
	match name:
		"u_court":
			_glow(feet + Vector2(0, -h * 0.78), 420.0, TEAL, 0.75)
			_glow(feet + Vector2(0, -h * 0.4), 300.0, ICE, 0.35)
		"u_lift":
			_glow(feet + Vector2(0, -h * 0.6), 260.0, AMBER, 0.6)
			_box(Rect2(feet.x - w * 0.4, feet.y - 70.0, w * 0.8, 62.0))
			_sign("The Great Lift", feet + Vector2(0, -92.0))
			return true
		"u_boathouse":
			_glow(feet + Vector2(0, -h * 0.4), 170.0, AMBER, 0.55)
			_box(Rect2(feet.x - w * 0.44, feet.y - h * 0.42, w * 0.88, h * 0.42 - 2.0))
			_sign("The Boathouse", feet + Vector2(0, -minf(h - 14.0, 96.0)))
			return true
		"u_shrine":
			_glow(feet + Vector2(0, -h * 0.72), 420.0, ICE, 0.55)
			_glow(feet + Vector2(0, -h * 0.86), 130.0, Color(1, 1, 1), 0.4)
		"u_spire":
			_glow(feet + Vector2(0, -h + 30.0), 360.0, ICE, 0.85)
			_glow(feet + Vector2(0, -h * 0.5), 220.0, TEAL, 0.5)
		"u_inn":
			_glow(feet + Vector2(0, -h * 0.72), 330.0, TEAL, 0.6)
		"u_house_b":
			_glow(feet + Vector2(0, -h * 0.7), 220.0, VIOLET, 0.6)
		"u_gemshop":
			_glow(feet + Vector2(0, -h * 0.8), 240.0, VIOLET, 0.75)
		"u_market":
			_glow(feet + Vector2(0, -h * 0.7), 300.0, GREEN, 0.5)
		"u_rest_a":
			_glow(feet + Vector2(0, -h * 0.5), 300.0, AMBER, 0.6)
			_glow(feet + Vector2(-w * 0.4, -h * 0.3), 120.0, AMBER, 0.6)
			_glow(feet + Vector2(w * 0.4, -h * 0.3), 120.0, AMBER, 0.6)
		"u_rest_b":
			_glow(feet + Vector2(0, -h * 0.55), 260.0, Color(1.0, 0.45, 0.35), 0.6)
		"u_baths":
			_glow(feet + Vector2(0, -h * 0.7), 280.0, Color(0.5, 0.95, 0.9), 0.55)
			_steam(feet + Vector2(0, -h * 0.9), 18)
		"u_theatre":
			_glow(feet + Vector2(0, -h * 0.5), 280.0, Color(0.9, 0.5, 1.0), 0.55)
		"u_manor":
			_glow(feet + Vector2(0, -h * 0.75), 320.0, ICE, 0.6)
		"u_keep":
			_glow(feet + Vector2(-w * 0.36, -h * 0.6), 180.0, ICE, 0.7)
			_glow(feet + Vector2(w * 0.36, -h * 0.6), 180.0, ICE, 0.7)
		"u_bank":
			_glow(feet + Vector2(0, -h * 0.45), 220.0, GOLD, 0.55)
		"u_house_a", "u_house_f":
			_glow(feet + Vector2(0, -h * 0.8), 200.0, AMBER, 0.45)
		"u_house_e":
			_glow(feet + Vector2(0, -h * 0.7), 220.0, GOLD, 0.5)
		"u_house_c":
			_glow(feet + Vector2(0, -h * 0.6), 190.0, TEAL, 0.5)
		"u_house_d":
			_glow(feet + Vector2(0, -h * 0.6), 190.0, AMBER, 0.45)
	return false


func _prop_more(name: String, feet: Vector2, w: float, h: float) -> void:
	match name:
		"u_lamp":
			_glow(feet + Vector2(0, -h + 14.0), 200.0, ICE, 0.95)
		"u_lamp_c":
			_glow(feet + Vector2(0, -h * 0.55), 160.0, ICE, 0.9)
		"u_lamp_b":
			_glow(feet + Vector2(0, -h * 0.62), 170.0, AMBER, 0.9)
		"u_shroom_a":
			_glow(feet + Vector2(0, -h * 0.72), 210.0, TEAL, 0.7)
		"u_shroom_b":
			_glow(feet + Vector2(0, -h * 0.72), 200.0, VIOLET, 0.7)
		"u_shroom_c":
			_glow(feet + Vector2(0, -h * 0.5), 70.0, Color(1.0, 0.6, 0.3), 0.6)
		"u_tree_glow", "u_tree_glow_b", "u_tree_teal":
			_glow(feet + Vector2(0, -h * 0.6), 220.0, ICE, 0.6)
		"u_tree_pink":
			_glow(feet + Vector2(0, -h * 0.66), 200.0, PINK, 0.6)
		"u_tree_gold", "u_tree_gold_b":
			_glow(feet + Vector2(0, -h * 0.66), 200.0, GOLD, 0.6)
		"u_fern":
			_glow(feet + Vector2(0, -h * 0.5), 80.0, GREEN, 0.45)
		"u_crystal_a":
			_glow(feet + Vector2(0, -h * 0.55), 130.0, TEAL, 0.8)
		"u_crystal_b":
			_glow(feet + Vector2(0, -h * 0.55), 130.0, VIOLET, 0.8)
		"u_crystal_c":
			_glow(feet + Vector2(0, -h * 0.5), 70.0, AMBER, 0.7)
		"u_cart":
			_glow(feet + Vector2(0, -h * 0.7), 80.0, ICE, 0.6)
		"u_flowerbed":
			_glow(feet + Vector2(0, -h * 0.5), 90.0, PINK, 0.4)
		"u_lily":
			_glow(feet + Vector2(0, -h * 0.5), 80.0, PINK, 0.45)
		"u_hedge":
			_glow(feet + Vector2(0, -h * 0.5), 80.0, GREEN, 0.3)
		"u_boat":
			_glow(feet + Vector2(w * 0.3, -h * 0.6), 110.0, AMBER, 0.75)
		"u_barge":
			_glow(feet + Vector2(-w * 0.3, -h * 0.6), 130.0, AMBER, 0.75)
			_glow(feet + Vector2(w * 0.3, -h * 0.6), 130.0, AMBER, 0.75)
		"u_table", "u_board", "u_stall_a", "u_stall_b":
			_glow(feet + Vector2(0, -h * 0.6), 100.0 if name in ["u_table", "u_board"] else 150.0, TEAL if name == "u_stall_a" else AMBER, 0.6)
		"u_arch", "u_arch_b":
			_glow(feet + Vector2(0, -h * 0.7), 120.0, GREEN, 0.5)
		"u_gazebo":
			_glow(feet + Vector2(0, -h * 0.7), 220.0, TEAL, 0.6)
		"u_pillar":
			_glow(feet + Vector2(0, -h * 0.5), 110.0, ICE, 0.6)
		"u_statue":
			_glow(feet + Vector2(0, -h + 14.0), 150.0, GOLD, 0.8)
		"u_brazier":
			_glow(feet + Vector2(0, -h + 6.0), 150.0, Color(0.45, 0.7, 1.0), 0.9)
			var f := CPUParticles2D.new()             # blue flames
			f.amount = 14
			f.lifetime = 0.6
			f.position = feet + Vector2(0, -h + 8.0)
			f.direction = Vector2(0, -1)
			f.spread = 18.0
			f.initial_velocity_min = 16.0
			f.initial_velocity_max = 34.0
			f.gravity = Vector2(0, -30.0)
			f.scale_amount_min = 1.5
			f.scale_amount_max = 3.0
			f.color = Color(0.55, 0.8, 1.0, 0.85)
			f.z_index = 42
			add_child(f)
		"u_fountain_b":
			_glow(feet + Vector2(0, -h * 0.5), 150.0, TEAL, 0.75)
		"u_fountain":
			_glow(feet + Vector2(0, -h * 0.55), 240.0, TEAL, 0.8)
			var p := CPUParticles2D.new()
			p.amount = 28
			p.lifetime = 1.0
			p.position = feet + Vector2(0, -h * 0.8)
			p.direction = Vector2(0, -1)
			p.spread = 36.0
			p.initial_velocity_min = 30.0
			p.initial_velocity_max = 58.0
			p.gravity = Vector2(0, 140.0)
			p.scale_amount_min = 1.5
			p.scale_amount_max = 2.5
			p.color = Color(0.6, 1.0, 0.96, 0.9)
			p.z_index = 42
			add_child(p)


func _steam(at: Vector2, n: int) -> void:
	var p := CPUParticles2D.new()
	p.amount = n
	p.lifetime = 2.6
	p.position = at
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 26.0
	p.direction = Vector2(0, -1)
	p.spread = 22.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 22.0
	p.gravity = Vector2(0, -8.0)
	p.scale_amount_min = 5.0
	p.scale_amount_max = 10.0
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 1.0, 1.0, 0.0))
	g.set_color(1, Color(0.85, 1.0, 1.0, 0.0))
	g.add_point(0.3, Color(0.85, 1.0, 1.0, 0.28))
	p.color_ramp = g
	p.z_index = 39
	add_child(p)


func _motes(at: Vector2, half: Vector2, n: int, col: Color, rise: float, size: float, z: int) -> void:
	var p := CPUParticles2D.new()
	p.amount = n
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.position = at
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = half
	p.gravity = Vector2.ZERO
	p.direction = Vector2(0.3, -1.0)
	p.spread = 40.0
	p.initial_velocity_min = rise * 0.4
	p.initial_velocity_max = rise
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size
	var g := Gradient.new()
	g.set_color(0, Color(col.r, col.g, col.b, 0.0))
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	g.add_point(0.5, col)
	p.color_ramp = g
	var mm := CanvasItemMaterial.new()
	mm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mm
	p.z_index = z
	add_child(p)


## the light in the water, the drifting spores, the woods, the walls' teeth, the boards by the houses for sale
func _scenery() -> void:
	# the Mirrormere glows from below; so, more softly, do the pond, the stream and the river
	for q in [Vector2(-12, 0), Vector2(-4, 5), Vector2(9, 4), Vector2(11, -4), Vector2(-3, -6)]:
		_glow((LAKE + q) * T, 460.0, Color(0.25, 0.85, 0.9), 0.36)
	_glow(ISLE * T, 380.0, ICE, 0.15)
	_glow(POND * T, 300.0, Color(0.3, 0.9, 0.8), 0.4)
	for i in 7:
		_glow(Vector2(10.0 + i * 15.5, 80.0) * T, 420.0, Color(0.2, 0.55, 0.85), 0.26)
	for i in 4:
		_glow(Vector2(90.5, 56.0 + i * 6.0) * T, 150.0, Color(0.25, 0.85, 0.9), 0.4)
	_motes(LAKE * T, LAKE_R * T * 0.8, 90, Color(0.8, 1.0, 1.0, 0.9), 5.0, 2.6, -2)                 # glitter on the lake
	_motes(Vector2(W * 0.5, 80.4) * T, Vector2(W * 0.48, 2.4) * T, 60, Color(0.6, 0.85, 1.0, 0.7), 5.0, 2.4, -2)
	_motes(POND * T, POND_R * T * 0.7, 14, Color(0.8, 1.0, 0.95, 0.9), 4.0, 2.4, -2)
	_motes(Vector2(W, H) * T * 0.5, Vector2(W, H) * T * 0.5, 260, Color(0.55, 1.0, 0.85, 0.55), 9.0, 2.6, 42)    # spores, everywhere
	_motes(Vector2(23.0, 65.0) * T, Vector2(19.0, 11.0) * T, 70, Color(1.0, 0.9, 0.5, 0.6), 7.0, 2.4, 42)       # fireflies in the wood
	_motes(Vector2(21.0, 14.0) * T, Vector2(16.0, 8.0) * T, 40, Color(0.6, 1.0, 0.9, 0.6), 7.0, 2.4, 42)
	# the Glimmerwood, and the rougher corners of the parks
	_scatter(Rect2i(4, 54, 39, 23), ["f", "m"], 3, [["u_tree_glow", "tree", 3], ["u_tree_glow_b", "tree", 3], ["u_tree_gold", "tree", 2], ["u_tree_gold_b", "tree", 2],
		["u_tree_pink", "tree", 2], ["u_tree_teal", "tree", 3], ["u_shroom_a", "tree", 2], ["u_shroom_b", "tree", 2], ["u_fern", "prop", 3], ["u_shroom_c", "prop", 2]], 11)
	_scatter(Rect2i(8, 6, 30, 9), ["m"], 5, [["u_shroom_a", "tree", 3], ["u_shroom_b", "tree", 3], ["u_fern", "prop", 2], ["u_shroom_c", "prop", 2]], 23)
	_scatter(Rect2i(48, 19, 54, 3), ["r"], 5, [["u_crystal_c", "prop", 3], ["u_shroom_c", "prop", 2], ["u_fern", "prop", 2], ["u_rock", "prop", 2]], 37)
	_scatter(Rect2i(47, 60, 56, 3), ["r"], 5, [["u_shroom_c", "prop", 2], ["u_crystal_c", "prop", 2], ["u_fern", "prop", 2], ["u_rock", "prop", 1]], 41)
	_scatter(Rect2i(53, 75, 52, 2), ["r"], 6, [["u_crystal_c", "prop", 2], ["u_rock", "prop", 2], ["u_shroom_c", "prop", 1]], 43)
	# the party's own lantern, so there is always light where you stand
	_glow(ARRIVE * T, 210.0, Color(1.0, 0.86, 0.6), 0.7)
	_lantern = _glows[-1][0]
	# the boards by the houses for sale
	for house in BOARDS:
		if not _estate.has(house):
			continue
		var at: Vector2 = BOARDS[house] * T
		var s := _sprite("u_sign", at)
		_estate[house]["board"] = s
		var t := [at + Vector2(0, 8.0), "lum:deed:" + str(house), "Read the board"]
		_talk.append(t)
		_estate[house]["talk"] = t
	_estates()


## things strewn by rule over a stretch of ground: [picture, kind, weight]; never on a path, a shore or a doorstep
func _scatter(area: Rect2i, on: Array, pitch: int, picks: Array, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var total := 0
	for p in picks:
		total += int(p[2])
	for gy in range(area.position.y, area.end.y, pitch):
		for gx in range(area.position.x, area.end.x, pitch):
			var x := gx + rng.randi_range(0, pitch - 1)
			var y := gy + rng.randi_range(0, pitch - 1)
			var roll := rng.randi_range(0, total - 1)
			var jx := rng.randf_range(0.2, 0.8)
			var jy := rng.randf_range(0.3, 0.9)
			if rng.randf() < 0.18:
				continue
			var clear := true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if not gat(x + dx, y + dy) in on:
						clear = false
			for r in _keep_out:
				if (r as Rect2).has_point(Vector2(x, y)):
					clear = false
			if not clear or _blocked[y * W + x] == 1:
				continue
			var under_way := false                       # a tall thing here would stand over a path behind it
			for k in range(2, 4):
				for dx in range(-1, 2):
					if gat(x + dx, y - k) in ["p", "z", "d"]:
						under_way = true
			for p in picks:
				roll -= int(p[2])
				if roll < 0:
					if not (under_way and str(p[1]) in ["tree", "big"]):
						_prop(str(p[0]), Vector2(x + jx, y + jy) * T, str(p[1]))
					break


# ------------------------------------------------------------------------------------------------ the light, every frame
func _light(sky: Array) -> float:
	var night: float = sky[1]
	_dusk.modulate = Color(0.60, 0.66, 0.86).lerp(Color(0.44, 0.50, 0.76), night)      # never day, never quite dark
	return 0.40 + 0.12 * night


func step(delta: float) -> String:
	if _lantern != null:
		_lantern.position = main.hero.global_position - global_position + Vector2(0, -22.0)
	_est_t -= delta
	if _est_t <= 0.0:
		_est_t = 1.0
		_estates()
	return super.step(delta)


func shown(on: bool) -> void:
	super.shown(on)
	if on:
		_estates()


## the houses you can own: their signs, their doors' words and the boards beside them follow the Reeve's ledger
func _estates() -> void:
	if solmere == null:
		return
	for house in _estate:
		var e: Dictionary = _estate[house]
		var id: String = solmere.estate_of(house)
		var mine: bool = solmere.own.has(id)
		if e.get("tag") != null:
			(e["tag"] as Label).text = solmere.door_sign(house)
			(e["tag"] as Label).add_theme_color_override("font_color", Color(0.6, 1.0, 0.75) if mine else Color(1.0, 0.9, 0.55))
		e["door"][2] = ("your " if mine else "") + str(e["name"])
		if e.has("board") and e["board"] != null:
			(e["board"] as Sprite2D).visible = not mine
		if e.has("talk"):
			e["talk"][2] = "Your house: see to it" if mine else "Read the board: FOR SALE"


func _hidden(w) -> bool:
	return w.id == "dunmore" and solmere != null and solmere._has_tenant("Dunmore the tinker")


func _door_shut(house: String, _dark: bool) -> String:
	return solmere.door_words(house)


# ------------------------------------------------------------------------------------------------ using things
func _use_more(u: String) -> bool:
	if u.begins_with("lum:deed:"):
		var house := u.substr(9)
		var id: String = solmere.estate_of(house)
		if solmere.own.has(id):
			solmere.estate_menu(id)
		else:
			play._say(solmere.door_words(house))
		return true
	match u:
		"lum:barge":
			solmere.sail_menu()
		"lum:lift":
			if solmere.flags.has("lift"):
				play._open("The Great Lift", [["Ride up to the daylight  (back where you took ship)", 0, true, "call", func(): solmere.lift_up()],
					["Stay below", 0, true, "leave", null]])
			else:
				play._say("A cage the size of a barn, four hundred fathoms of chain, and one cog missing a tooth. Garrow is talking to it. It is not listening.")
		"lum:font":
			if _wish_n == main.day_n:
				play._say("Cold and bright, and faintly sweet. The Font's gift is once a day; the rest is only very good water.")
			else:
				_wish_n = main.day_n
				combat.heal(combat.hp_max * 0.5)
				combat.ember = minf(100.0, combat.ember + 50.0)
				combat.bloom(main.hero.global_position + Vector2(0, -24), 80.0, TEAL, 0.8)
				play._say("You drink light. It goes down cold and comes up warm: half your hurts gone, and the Ember awake.")
		"lum:gazebo":
			combat.heal(combat.hp_max * 0.2)
			play._say("You sit a while under the glowing cap. The park hums. Nothing wants you dead for nearly a minute.")
		"lum:skewers":
			var pm: float = main.society.price_mult()
			play._open("The mushroom stall", [["A roast-cap skewer: mends a third of your health", int(round(5 * pm)), true, "call", func(): _skewer()],
				["A bowl of glowcap stew: mends you whole", int(round(16 * pm)), true, "call", func(): _stew()], ["Leave", 0, true, "leave", null]])
		"stall":
			play.market_at(main.outside_at())
		_:
			return false
	return true


func _skewer() -> void:
	combat.heal(combat.hp_max * 0.34)
	play._say("Smoky, salty, and it glows a little on the way down.")


func _stew() -> void:
	combat.heal(combat.hp_max)
	play._say("Thick as a blanket. You can see your own hands by it.")
