extends Node2D
## Claude, 2026-12-10: Solmere, the Sunlit City (Sir: "a beautiful large city ... bright and warm unlike the rest").
## Its own map, built far off the world's (like the rooms and the dungeons) and reached by ship from any port:
##   the harbour and the pier in the south, with the Sun Beacon over the quay;
##   Harbour Street (the Emporium, the Menagerie, the alchemist, the Golden Anvil, the arena);
##   Market Street and the Grand Plaza (fountain, statue, stalls, the Gilded Hearth inn, the Sunguard barracks and
##   its drill yard);
##   High Street (the Wayfarers' Lodge, the Temple of Dawn, the League's Counting House);
##   and the Palace of the Sun in its gardens at the top, under the north wall.
## Pictures: SightForge (assets/city.png + city.json, world/gen_city_art.py). The people, quests, factions and rooms
## are solmere.gd's; this file is the streets: ground, buildings and their doors, street furniture, the people who
## walk about, the drill dummies, things to find, and the light (bright by day, lamps and lit windows by night).

const T := 32.0
## Claude, 2026-12-10: the map's size and everything on it are vars now (they were consts): a second city (deepcity.gd,
## Lumenhollow) stands on this file, sets its own in _data() and draws its own ground, light and scenery.
var W := 112
var H := 84
const Walk = preload("res://walk.gd")
var ARRIVE := Vector2(55.5, 75.5)
var HOME_WORDS := "a Solmere home"
var WINDOW := Color(1.0, 0.75, 0.42)             # lit windows and door lamps
var _win_k := 1.0                                 # Claude, 2026-12-11: _building_more may dim (0: put out) one building's window and door glows
## the buildings: [picture, feet x, feet y (tiles), house in solmere.HOUSES ("" = none), sign]
var BUILDINGS := [
	["c_palace", 56.0, 19.0, "palace", "Palace of the Sun"],
	["c_gate", 20.0, 3.4, "", ""],
	["c_house_a", 9.0, 30.0, "house", ""],
	["c_guildhall", 26.0, 30.0, "guild", "Wayfarers' Lodge"],
	["c_house_b", 38.0, 30.0, "house", ""],
	["c_temple", 78.0, 30.0, "temple", "Temple of Dawn"],
	["c_league", 90.5, 30.0, "league", "The League's Counting House"],
	["c_house_c", 102.0, 30.0, "house", ""],
	["c_house_c", 8.5, 50.0, "house", ""],
	["c_bakery", 24.0, 50.0, "bakery", "Honeycrust Bakery"],
	["c_inn", 35.5, 50.0, "inn", "The Gilded Hearth"],
	["c_barracks", 77.0, 50.0, "barracks", "Sunguard Barracks"],
	["c_shop", 9.0, 66.0, "market", "Sunway Emporium"],
	["c_menagerie", 25.0, 66.0, "menagerie", "The Menagerie"],
	["c_alchemist", 36.5, 66.0, "alchemist", "Embersnap, Alchemist"],
	["c_smithy", 46.5, 66.0, "smith", "The Golden Anvil"],
	["c_house_a", 65.0, 66.0, "house", ""],
	["c_arena", 80.0, 66.0, "", "The Arena"],
	["c_house_b", 100.0, 66.0, "house", ""],
	["c_beacon", 104.5, 75.0, "beacon", "The Sun Beacon"],
	# Garden Row, under the north wall: the white houses
	["c_house_d", 7.0, 14.0, "house", ""], ["c_house_a", 13.2, 14.0, "house", ""], ["c_house_e", 27.5, 14.0, "house", ""],
	["c_house_b", 34.2, 14.0, "house", ""], ["c_house_f", 40.0, 14.0, "house", ""],
	["c_house_a", 72.5, 14.0, "house", ""], ["c_house_d", 79.0, 14.0, "house", ""], ["c_house_c", 85.5, 14.0, "house", ""],
	["c_house_e", 92.5, 14.0, "house", ""], ["c_house_b", 99.2, 14.0, "house", ""], ["c_house_f", 105.2, 14.0, "house", ""],
]
## street furniture: [picture, x, y (tiles, of its feet), kind]   kind: big / prop / tree / post / flat
var PROPS := [
	["c_fountain", 55.5, 48.6, "big"], ["c_statue", 55.5, 40.6, "big"], ["c_board", 64.5, 39.4, "prop"],
	["c_stall_a", 46.5, 54.6, "big"], ["c_stall_b", 64.5, 54.6, "big"], ["c_stall_c", 47.0, 39.6, "big"],
	["c_cafe", 45.5, 45.0, "prop"], ["c_cafe_b", 45.5, 48.4, "prop"], ["c_bench", 51.0, 44.0, "prop"], ["c_bench", 60.0, 44.0, "prop"],
	["c_bench", 51.0, 52.6, "prop"], ["c_bench", 60.0, 52.6, "prop"], ["c_planter", 43.6, 37.9, "prop"], ["c_planter", 67.4, 37.9, "prop"],
	["c_planter", 43.6, 55.9, "prop"], ["c_planter", 67.4, 55.9, "prop"], ["c_tree_blossom", 66.0, 46.0, "tree"], ["c_tree_blossom", 45.0, 42.0, "tree"],
	# the avenue: lamps and banners, the palace court
	["c_lamp", 52.4, 62.0, "post"], ["c_lamp", 58.6, 62.0, "post"], ["c_lamp", 52.4, 35.0, "post"], ["c_lamp", 58.6, 35.0, "post"],
	["c_lamp", 52.4, 70.4, "post"], ["c_lamp", 58.6, 70.4, "post"], ["c_banner", 52.4, 58.0, "post"], ["c_banner", 58.6, 58.0, "post"],
	["c_banner", 50.0, 22.0, "post"], ["c_banner", 62.0, 22.0, "post"], ["c_lamp", 47.0, 28.6, "post"], ["c_lamp", 65.0, 28.6, "post"],
	["c_tree_cypress", 45.5, 21.0, "tree"], ["c_tree_cypress", 66.5, 21.0, "tree"], ["c_planter", 52.6, 26.0, "prop"], ["c_planter", 59.4, 26.0, "prop"],
	# the palace gardens, between Garden Row and the backs of High Street
	["c_hedge", 6.0, 18.6, "prop"], ["c_hedge", 13.0, 18.6, "prop"], ["c_hedge", 33.0, 18.4, "prop"], ["c_hedge", 38.5, 18.4, "prop"],
	["c_flowerbed", 9.5, 17.6, "flat"], ["c_flowerbed", 29.5, 17.4, "flat"], ["c_flowerbed", 36.0, 20.6, "flat"],
	["c_tree_blossom", 15.5, 21.0, "tree"], ["c_tree_orange", 41.5, 22.0, "tree"], ["c_tree_cypress", 24.0, 18.0, "tree"],
	["c_tree_orange", 4.0, 20.0, "tree"], ["c_bench", 33.0, 21.0, "prop"], ["c_lamp", 23.4, 16.2, "post"], ["c_lamp", 16.6, 16.2, "post"],
	["c_lamp", 31.0, 16.2, "post"], ["c_lamp", 9.8, 16.2, "post"], ["c_tree_pot", 3.6, 14.4, "prop"], ["c_tree_pot", 37.2, 14.4, "prop"],
	["c_hedge", 73.5, 18.6, "prop"], ["c_hedge", 85.0, 18.6, "prop"], ["c_hedge", 97.0, 18.6, "prop"], ["c_hedge", 106.5, 19.0, "prop"],
	["c_flowerbed", 84.6, 21.4, "flat"], ["c_flowerbed", 97.0, 21.6, "flat"], ["c_flowerbed", 71.5, 21.4, "flat"],
	["c_tree_blossom", 84.5, 25.5, "tree"], ["c_tree_orange", 96.8, 25.5, "tree"], ["c_tree_cypress", 108.0, 24.0, "tree"],
	["c_tree_blossom", 108.0, 17.5, "tree"], ["c_bench", 91.0, 17.2, "prop"], ["c_lamp", 76.0, 16.2, "post"], ["c_lamp", 89.0, 16.2, "post"],
	["c_lamp", 102.2, 16.2, "post"], ["c_tree_pot", 69.4, 13.6, "prop"], ["c_tree_pot", 95.8, 14.4, "prop"],
	["c_arch", 17.5, 36.4, "arch"], ["c_arch", 94.5, 56.4, "arch"],
	# High Street
	["c_lamp", 15.0, 33.6, "post"], ["c_lamp", 32.0, 33.6, "post"], ["c_lamp", 72.0, 33.6, "post"], ["c_lamp", 85.0, 33.6, "post"],
	["c_lamp", 97.0, 33.6, "post"], ["c_tree_orange", 17.5, 29.6, "tree"], ["c_tree_orange", 44.0, 29.4, "tree"], ["c_tree_orange", 69.0, 29.4, "tree"],
	["c_tree_cypress", 72.0, 29.6, "tree"], ["c_tree_cypress", 84.0, 29.6, "tree"], ["c_tree_pot", 21.0, 30.6, "prop"], ["c_planter", 31.0, 30.6, "prop"],
	["c_bench", 96.5, 30.4, "prop"], ["c_cart", 12.5, 34.2, "prop"],
	# between High Street and Market Street: gardens and a well
	["c_well", 12.0, 41.0, "big"], ["c_tree_orange", 6.0, 38.0, "tree"], ["c_tree_blossom", 19.0, 38.0, "tree"], ["c_tree_orange", 27.0, 37.0, "tree"],
	["c_flowerbed", 14.0, 44.0, "flat"], ["c_bench", 9.0, 43.0, "prop"], ["c_tree_blossom", 39.5, 37.0, "tree"], ["c_tree_orange", 72.0, 38.5, "tree"],
	["c_hedge", 24.0, 41.6, "prop"], ["c_flowerbed", 31.0, 39.0, "flat"],
	# the drill yard
	["c_tent", 102.5, 41.0, "big"], ["c_tent_b", 105.6, 46.0, "big"], ["c_rack", 87.0, 39.4, "prop"], ["c_rack", 99.0, 49.0, "prop"],
	["c_crates", 86.0, 48.6, "prop"], ["c_banner", 85.4, 39.0, "post"],
	# Market Street
	["c_lamp", 20.0, 53.6, "post"], ["c_lamp", 41.0, 53.6, "post"], ["c_lamp", 71.0, 53.6, "post"], ["c_lamp", 88.0, 53.6, "post"],
	["c_lamp", 104.0, 53.6, "post"], ["c_crates", 27.5, 50.6, "prop"], ["c_cart", 15.0, 54.0, "prop"], ["c_planter", 31.0, 50.6, "prop"],
	["c_tree_pot", 40.6, 50.6, "prop"], ["c_tree_orange", 13.5, 49.6, "tree"], ["c_tree_orange", 4.5, 55.5, "tree"], ["c_tree_blossom", 30.0, 57.5, "tree"],
	["c_tree_orange", 41.0, 58.0, "tree"], ["c_tree_orange", 69.5, 58.5, "tree"], ["c_tree_blossom", 90.0, 57.0, "tree"], ["c_tree_orange", 106.0, 58.0, "tree"],
	["c_flowerbed", 60.5, 59.5, "flat"], ["c_flowerbed", 50.0, 59.5, "flat"], ["c_hedge", 16.5, 60.0, "prop"],
	# Harbour Street and the quay
	["c_cage", 29.4, 66.8, "prop"], ["c_tree_pot", 20.4, 66.6, "prop"], ["c_crates", 13.0, 66.8, "prop"], ["c_lamp", 17.0, 69.6, "post"],
	["c_lamp", 32.0, 69.6, "post"], ["c_lamp", 42.0, 69.6, "post"], ["c_lamp", 70.0, 69.6, "post"], ["c_lamp", 90.0, 69.6, "post"],
	["c_banner", 75.0, 66.6, "post"], ["c_banner", 85.0, 66.6, "post"], ["c_palm", 12.0, 76.6, "tree"], ["c_palm", 24.0, 77.0, "tree"],
	["c_palm", 40.0, 76.8, "tree"], ["c_palm", 76.0, 77.0, "tree"], ["c_palm", 92.0, 76.6, "tree"], ["c_crates", 50.0, 76.4, "prop"],
	["c_crates", 62.0, 77.0, "prop"], ["c_cart", 66.0, 74.0, "prop"], ["c_crates", 35.0, 75.0, "prop"], ["c_bench", 84.0, 73.0, "prop"],
	["c_lamp", 53.2, 77.4, "post"], ["c_lamp", 57.8, 77.4, "post"], ["c_ship", 67.5, 83.4, "sea"], ["c_boat", 30.0, 81.5, "sea"], ["c_boat_b", 90.0, 82.0, "sea"],
	["c_boat", 44.0, 80.4, "sea"],
]
## the people in the streets: [id ("" = nobody named), picture, "c"/"s", x, y, use, what the hint says, roam (tiles), speed, by day only]
var PEOPLE := [
	["hale", "sailor", "c", 59.5, 75.0, "npc:hale", "Talk to Captain Hale", 1.5, 22.0, false],
	["fizz", "juggler", "c", 50.0, 46.5, "npc:fizz", "Talk to Fizz the juggler", 1.2, 26.0, true],
	["nettle", "child", "c", 61.0, 51.0, "npc:nettle", "Talk to Nettle", 3.5, 62.0, true],
	["rosa", "gardener", "c", 34.0, 20.5, "npc:rosa", "Talk to Old Rosa", 3.0, 18.0, true],
	["dart", "courier", "c", 55.5, 36.0, "npc:dart", "Talk to Dart the courier", 5.0, 74.0, true],
	["varro", "champion", "c", 80.0, 68.0, "npc:varro", "Talk to Varro the Unbroken", 0.6, 16.0, false],
	["", "sunguard", "c", 53.4, 20.4, "npc:consul_guard", "Talk to the palace guard", 0.0, 0.0, false],
	["", "sunguard", "c", 58.6, 20.4, "npc:consul_guard", "Talk to the palace guard", 0.0, 0.0, false],
	["", "sunguard", "c", 17.8, 5.0, "sol:gate", "Talk to the gate guard", 0.0, 0.0, false],
	["", "sunguard", "c", 22.2, 5.0, "sol:gate", "Talk to the gate guard", 0.0, 0.0, false],
	["", "sunguard", "c", 55.5, 62.0, "sol:soldier", "Talk to the Sunguard", 7.0, 30.0, false],
	["", "sunguard", "c", 38.0, 73.5, "sol:soldier", "Talk to the Sunguard", 9.0, 30.0, false],
	["", "sunguard", "c", 70.0, 32.0, "sol:soldier", "Talk to the Sunguard", 9.0, 30.0, false],
	["", "recruit", "c", 90.0, 46.0, "sol:recruit", "Talk to the recruit", 1.0, 20.0, true],
	["", "recruit", "c", 96.5, 42.0, "sol:recruit", "Talk to the recruit", 1.0, 20.0, true],
	["", "sailor", "c", 47.0, 74.0, "sol:sailor", "Talk to the sailor", 3.0, 24.0, false],
	["", "sailor", "c", 73.0, 75.5, "sol:sailor", "Talk to the sailor", 3.0, 24.0, true],
	["", "merchant", "s", 48.0, 52.0, "talk", "Talk", 4.0, 26.0, true],
	["", "farmer", "s", 30.0, 52.0, "talk", "Talk", 5.0, 26.0, true],
	["", "lady", "s", 62.0, 42.0, "talk", "Talk", 4.0, 24.0, true],
	["", "noble", "s", 57.0, 26.0, "talk", "Talk", 3.0, 22.0, true],
	["", "scholar", "s", 28.0, 32.0, "talk", "Talk", 5.0, 24.0, true],
	["", "bard", "s", 49.0, 41.5, "talk", "Talk", 1.5, 20.0, false],
	["", "herbalist", "s", 70.0, 52.0, "talk", "Talk", 5.0, 26.0, true],
	["", "hunter", "s", 87.0, 68.0, "talk", "Talk", 5.0, 28.0, true],
	["", "merchant", "s", 20.0, 68.0, "talk", "Talk", 5.0, 26.0, false],
	["", "lady", "s", 84.0, 32.0, "talk", "Talk", 5.0, 24.0, true],
	["", "farmer", "s", 66.0, 72.0, "talk", "Talk", 4.0, 26.0, true],
	["", "noble", "s", 40.0, 32.0, "talk", "Talk", 4.0, 22.0, false],
	["", "lady", "s", 30.0, 15.2, "talk", "Talk", 6.0, 22.0, true],
	["", "scholar", "s", 80.0, 15.2, "talk", "Talk", 6.0, 24.0, true],
	["", "farmer", "s", 96.0, 15.0, "talk", "Talk", 6.0, 24.0, true],
	["", "sunguard", "c", 20.0, 15.0, "sol:soldier", "Talk to the Sunguard", 8.0, 30.0, false],
	["", "p_suncat", "c", 57.7, 49.6, "sol:cat", "Pet the sun-cat", 0.0, 0.0, false],
	["", "p_pup", "c", 27.0, 68.2, "sol:pup", "Pet the pup", 2.5, 60.0, true],
	["", "p_songbird", "c", 62.4, 41.4, "", "", 0.0, 0.0, true],
]
## things to use in the street: [x, y, use, what the hint says]
var POINTS := [
	[55.5, 50.0, "fountain", "Toss a coin in the fountain"], [55.5, 41.6, "statue", "Read the statue's plaque"],
	[64.5, 40.2, "sol:board", "Read the Lodge's job board"], [46.5, 55.6, "fruit", "The fruit stall"], [64.5, 55.6, "stall", "The market stall"],
	[47.0, 40.6, "stall", "The trinket stall"], [12.0, 42.0, "well", "Drink from the well"], [55.5, 82.0, "sol:ship", "The gangway: take ship"],
	[80.0, 66.8, "npc:varro", "The arena's gate"], [20.0, 4.6, "sol:gate", "The Sun Gate"],
]
## where the things of the quests lie (solmere.spots())
var SPOTS := {"helm": Vector2(30.5, 76.6), "fox": Vector2(88.6, 19.6), "hide1": Vector2(27.6, 51.6), "hide2": Vector2(104.2, 42.6), "hide3": Vector2(55.5, 83.2)}
var DUMMIES := [Vector2(89.0, 45.0), Vector2(93.0, 42.5), Vector2(97.0, 45.5)]
var LINES := {
	"sol:gate": ["\"The Old Road's shut, traveller. Ash on the wind out there. In here: oranges.\"", "\"Nobody through the Sun Gate without the Commander's seal. Nobody WANTS through, mind.\""],
	"sol:recruit": ["\"Sixty! The Sergeant wants a drill score of SIXTY. Hit the dummies, she says. Twelve seconds.\"", "\"My arms are going to fall off. Have a go yourself - just hit one to start the count.\""],
	"sol:sailor": ["\"Any port with a pier will get you here, and Captain Hale will get you back.\"", "\"You see the Beacon from two days out. First warm light after a long grey sea.\"",
		"\"The League owns the cargo, the Guard owns the wall, the Choir owns the dawn. The sea's nobody's.\""],
	"sol:cat": ["The sun-cat opens one gold eye, decides you are acceptable, and goes back to sleep.", "It purrs like a small forge."],
	"sol:pup": ["The pup sits on your boot and looks extremely proud of it.", "A wet nose, a wagging everything."],
	"talk": ["\"Lovely day. It's always a lovely day. We paid enough for the Beacon.\"", "\"New in Solmere? The Gilded Hearth for a bed, the Lodge for work, the Menagerie for company.\"",
		"\"The Sunguard drills in the yard east of the plaza. You can hear the Sergeant from here.\"", "\"Mind Fizz's hat. It bites. ...No, it's the hat that bites.\"",
		"\"They say the lands over the water never see the sun. Imagine. No wonder you all look like that.\"", "\"Old Rosa's tulips are the Consul's pride. Don't tell the fox.\"",
		"\"Three powers in this city: the Guard, the League and the Choir. Be useful to them and they are generous.\"", "\"The Beacon's open to anyone with legs for the stairs. Go up at night.\""],
}

var main
var play
var combat
var solmere
var ok := false
var atlas: Texture2D
var rects: Dictionary = {}
var actors: Node2D
var doors: Array = []                # [zone, house, sign, door pos (local)]
var use_here: Array = []             # [use, what the hint says]
var _aimg: Image
var _simg: Image
var _g: PackedByteArray              # the ground, by tile
var _blocked: PackedByteArray
var _bodies: StaticBody2D
var _fade: Array = []                # [sprite, rect]: tall things the party can walk behind
var _signs: Array = []               # [holder, pos]
var _walkers: Array = []
var _talk: Array = []                # [pos or node, use, label]
var _marks := {}                     # spot -> node
var _mark_t := 0.0
var _dusk: Sprite2D
var _glows: Array = []               # [sprite, strength]
var _dummies: Array = []
var _drill_t := 0.0
var _drill_harm := 0.0
var _wish_day := -1
var _glow_tex: Texture2D
var _imgs := {}                      # texture -> its image (for the walk frames and the ground)
var BLOCKING := ["w", "x"]           # the ground letters nobody walks on


class Dummy extends Node2D:
	var city
	var dead := false
	var lit := false
	var body_h := 56.0
	var radius := 18.0
	var spr: Sprite2D
	var _wob := 0.0
	var _dir := 1.0

	func hit(dir: Vector2, opts: Dictionary) -> void:
		_wob = 1.0
		_dir = 1.0 if dir.x >= 0.0 else -1.0
		city.drill_hit(self, opts)

	func light(_sec: float) -> void:
		_wob = 1.0

	func _process(delta: float) -> void:
		if _wob > 0.0:
			_wob = maxf(0.0, _wob - delta * 2.2)
			if spr != null:
				spr.rotation = sin(_wob * 14.0) * 0.22 * _wob * _dir


class Walker extends Node2D:
	var city
	var id := ""
	var use := ""
	var label := ""
	var home := Vector2.ZERO
	var roam := 0.0
	var speed := 24.0
	var day_only := false
	var frames: Array = []
	var spr: Sprite2D
	var tag: Label
	var route: Array = []                        # Claude, 2026-12-10: a patrol: the points walked in turn (local px)
	var lead = null                              # Claude, 2026-12-10: the second of a pair walks at the first one's shoulder
	var last_dir := Vector2.RIGHT
	var _ri := 0
	var _goal := Vector2.ZERO
	var _wait := 0.0
	var _t := 0.0

	func tick(delta: float, hero_at: Vector2) -> void:
		_t += delta
		var d := position.distance_to(hero_at)
		if tag != null:
			tag.visible = d < 130.0
		if lead != null and frames.size() >= 5:
			var side := Vector2(-lead.last_dir.y, lead.last_dir.x) * 17.0
			if side.y < 0.0:
				side = -side
			var gap: Vector2 = lead.position + side - lead.last_dir * 6.0 - position
			if gap.length() > 3.0 and d >= 46.0:
				var st := gap.limit_length(speed * 1.2 * delta)
				position += st
				spr.flip_h = st.x < 0.0 if absf(st.x) > 0.05 else lead.spr.flip_h
				spr.texture = frames[int(_t * maxf(4.0, speed * 0.14)) % 4]
			else:
				spr.texture = frames[4]
				spr.flip_h = (hero_at.x < position.x) if d < 46.0 else lead.spr.flip_h
			return
		if (roam <= 0.0 and route.is_empty()) or frames.size() < 5:
			return
		if d < 46.0:                                 # someone to talk to: they stop and turn to you
			spr.texture = frames[4]
			spr.flip_h = hero_at.x < position.x
			return
		if _wait > 0.0:
			_wait -= delta
			spr.texture = frames[4]
			return
		var to := _goal - position
		if to.length() < 4.0 and not route.is_empty():   # a patrol: on to the next point, with a short halt at each
			_ri = (_ri + 1) % route.size()
			_goal = route[_ri]
			_wait = randf_range(0.8, 2.0)
			return
		if to.length() < 4.0:
			_wait = randf_range(0.6, 3.2)
			for i in 6:
				var c: Vector2 = home + Vector2(randf_range(-roam, roam), randf_range(-roam * 0.6, roam * 0.6)) * city.T
				if city.walkable(c) and city.walkable((c + position) * 0.5):
					_goal = c
					break
			return
		var step := to.normalized() * speed * delta
		if route.is_empty() and not city.walkable(position + step * 6.0):
			_goal = position
			return
		position += step
		last_dir = to.normalized()
		spr.flip_h = step.x < 0.0
		spr.texture = frames[int(_t * maxf(4.0, speed * 0.14)) % 4]


func setup(m) -> void:
	main = m
	play = m.play
	combat = m.combat
	_data()
	solmere = _town(m)
	var sh: Array = _sheet(m)
	atlas = sh[0]
	rects = sh[1]
	if atlas == null or rects.is_empty():
		return
	_aimg = _img_of(atlas)
	_simg = _img_of(m._sheet)
	_plan()
	_blocked = PackedByteArray()
	_blocked.resize(W * H)
	for i in W * H:
		_blocked[i] = 1 if char(_g[i]) in BLOCKING else 0
	_bake()
	actors = Node2D.new()
	actors.y_sort_enabled = true
	add_child(actors)
	_bodies = StaticBody2D.new()
	_bodies.collision_layer = 1
	_bodies.collision_mask = 0
	add_child(_bodies)
	_edges()
	_glow_tex = _radial()
	for b in BUILDINGS:
		_building(b)
	for p in PROPS:
		_prop(str(p[0]), Vector2(float(p[1]), float(p[2])) * T, str(p[3]))
	for p in PEOPLE:
		_person(p)
	for p in POINTS:
		_talk.append([Vector2(float(p[0]), float(p[1])) * T, str(p[2]), str(p[3])])
	for d in DUMMIES:
		_dummy(d * T)
	_scenery()
	_dusk = Sprite2D.new()
	var one := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	one.fill(Color.WHITE)
	_dusk.texture = ImageTexture.create_from_image(one)
	_dusk.centered = false
	_dusk.position = Vector2(-20.0 * T, -20.0 * T)
	_dusk.scale = Vector2(W + 40, H + 40) * T
	var mm := CanvasItemMaterial.new()
	mm.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_dusk.material = mm
	_dusk.z_index = 40
	add_child(_dusk)
	ok = true


## --- what a second city changes (deepcity.gd) ---
func _data() -> void:
	pass


func _town(m):
	return m.solmere


func _sheet(m) -> Array:
	return [m._city_atlas, m._city_rects]


func label() -> String:
	return "Solmere, the Sunlit City"


func _scenery() -> void:
	_sparkle_sea()


func _img_of(tex: Texture2D) -> Image:
	if _imgs.has(tex):
		return _imgs[tex]
	var im: Image = tex.get_image()
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	_imgs[tex] = im
	return im


func arrive() -> Vector2:
	return ARRIVE * T


func bounds() -> Rect2:
	return Rect2(global_position, Vector2(W, H) * T)


# ------------------------------------------------------------------------------------------------ the ground
func _fill(x0: int, y0: int, x1: int, y1: int, c: String) -> void:
	var b := c.unicode_at(0)
	for y in range(maxi(0, y0), mini(H, y1 + 1)):
		for x in range(maxi(0, x0), mini(W, x1 + 1)):
			_g[y * W + x] = b


func gat(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= W or y >= H:
		return "x"
	return char(_g[y * W + x])


func _plan() -> void:
	_g = PackedByteArray()
	_g.resize(W * H)
	_fill(0, 0, W - 1, H - 1, "g")
	_fill(0, 78, W - 1, H - 1, "w")                   # the sea
	_fill(2, 70, 109, 77, "b")                        # the quay
	_fill(2, 76, 9, 77, "s")                          # a little beach at its west end
	_fill(54, 78, 57, 83, "d")                        # the pier
	_fill(4, 30, 107, 33, "p")                        # High Street
	_fill(4, 50, 107, 53, "p")                        # Market Street
	_fill(4, 66, 107, 69, "p")                        # Harbour Street
	_fill(16, 34, 18, 65, "b")                        # the west lane
	_fill(93, 54, 95, 65, "b")                        # the east lane
	_fill(53, 20, 58, 69, "p")                        # the avenue
	_fill(43, 37, 68, 56, "z")                        # the Grand Plaza
	_fill(44, 19, 67, 29, "z")                        # the palace court
	_fill(85, 37, 108, 49, "s")                       # the drill yard
	_fill(18, 4, 22, 29, "b")                         # the old road in from the Sun Gate
	_fill(3, 14, 43, 15, "b")                         # Garden Row, west and east of the palace
	_fill(68, 14, 108, 15, "b")
	_fill(41, 14, 43, 21, "b")
	_fill(68, 14, 70, 21, "b")
	_fill(0, 0, W - 1, 2, "x")                        # the north wall, and the walls down either side
	_fill(0, 0, 1, 77, "x")
	_fill(110, 0, 111, 77, "x")


func walkable(p: Vector2) -> bool:
	var x := int(floor(p.x / T))
	var y := int(floor(p.y / T))
	if x < 2 or y < 3 or x >= W - 2 or y >= H:
		return false
	return _blocked[y * W + x] == 0


func _block_rect(r: Rect2) -> void:
	for y in range(int(floor(r.position.y / T)), int(floor((r.end.y - 1.0) / T)) + 1):
		for x in range(int(floor(r.position.x / T)), int(floor((r.end.x - 1.0) / T)) + 1):
			if x >= 0 and y >= 0 and x < W and y < H:
				_blocked[y * W + x] = 1


func _gtex(name: String, fall: Color) -> Image:
	if rects.has(name):
		var r: Array = rects[name]
		return _aimg.get_region(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	im.fill(fall)
	return im


func _bake() -> void:
	var tex := _ground()
	var CH := 16
	var ti := int(T)
	for cy in range(0, H, CH):
		for cx in range(0, W, CH):
			var cw := mini(CH, W - cx)
			var chh := mini(CH, H - cy)
			var im := Image.create(cw * ti, chh * ti, false, Image.FORMAT_RGBA8)
			for ty in chh:
				for tx in cw:
					var x := cx + tx
					var y := cy + ty
					_tile(im, Vector2i(tx * ti, ty * ti), x, y, gat(x, y), tex)
			var s := Sprite2D.new()
			s.texture = ImageTexture.create_from_image(im)
			s.centered = false
			s.position = Vector2(cx, cy) * T
			s.z_index = -3
			add_child(s)


## the pictures the ground is laid from, by its letter
func _ground() -> Dictionary:
	return {"p": _gtex("g_c_paving", Color(0.86, 0.74, 0.56)), "z": _gtex("g_c_plaza", Color(0.93, 0.84, 0.66)),
		"g": _gtex("g_c_grass", Color(0.48, 0.72, 0.34)), "b": _gtex("g_c_brick", Color(0.80, 0.56, 0.42)),
		"s": _gtex("g_c_sand", Color(0.93, 0.83, 0.60)), "w": _gtex("g_c_water", Color(0.25, 0.62, 0.78))}


## one tile of ground painted into a chunk's picture
func _tile(im: Image, dst: Vector2i, x: int, y: int, c: String, tex: Dictionary) -> void:
	var ti := int(T)
	var kerb := Color(0.60, 0.48, 0.38)
	if c == "d":                              # the pier's planks
		im.fill_rect(Rect2i(dst, Vector2i(ti, ti)), Color(0.66, 0.47, 0.30))
		for k in 4:
			im.fill_rect(Rect2i(dst + Vector2i(0, k * 8), Vector2i(ti, 1)), Color(0.46, 0.31, 0.20))
		im.fill_rect(Rect2i(dst + Vector2i((x * 13 + y * 7) % 24 + 4, 0), Vector2i(1, ti)), Color(0.50, 0.34, 0.22))
	elif c == "x":                            # the walls: sandstone blocks
		var face := y == 2 and x > 1 and x < W - 2
		im.fill_rect(Rect2i(dst, Vector2i(ti, ti)), Color(0.80, 0.66, 0.46) if face else Color(0.93, 0.82, 0.62))
		for k in 2:
			im.fill_rect(Rect2i(dst + Vector2i(0, k * 16 + 15), Vector2i(ti, 1)), Color(0.62, 0.50, 0.36))
			im.fill_rect(Rect2i(dst + Vector2i((k * 16 + (y % 2) * 8 + 7) % ti, k * 16), Vector2i(1, 16)), Color(0.66, 0.54, 0.38))
		if y == 0 and x % 2 == 0:              # merlons along the top
			im.fill_rect(Rect2i(dst, Vector2i(ti, 10)), Color(0.72, 0.58, 0.40))
	else:
		var src: Image = tex[c]
		var sw := src.get_width()
		var sh := src.get_height()
		im.blit_rect(src, Rect2i((x * ti) % sw, (y * ti) % sh, ti, ti), dst)
	# kerbs where stone meets grass or sand, the quay's edge over the water
	if c in ["p", "z", "b"]:
		for dd in [[0, -1], [0, 1], [-1, 0], [1, 0]]:
			var n := gat(x + int(dd[0]), y + int(dd[1]))
			var edge := kerb
			var wd := 3
			if n == "w":
				edge = Color(0.90, 0.84, 0.70)
				wd = 7
			elif not (n in ["g", "s"]):
				if c == "z" and n == "p" or c == "p" and n == "z":
					edge = Color(0.70, 0.58, 0.44)
					wd = 1
				else:
					continue
			if dd[1] == -1:
				im.fill_rect(Rect2i(dst, Vector2i(ti, wd)), edge)
			elif dd[1] == 1:
				im.fill_rect(Rect2i(dst + Vector2i(0, ti - wd), Vector2i(ti, wd)), edge)
				if n == "w":
					im.fill_rect(Rect2i(dst + Vector2i(0, ti - 2), Vector2i(ti, 2)), Color(0.55, 0.46, 0.36))
			elif dd[0] == -1:
				im.fill_rect(Rect2i(dst, Vector2i(wd, ti)), edge)
			else:
				im.fill_rect(Rect2i(dst + Vector2i(ti - wd, 0), Vector2i(wd, ti)), edge)
	elif c == "d":
		if gat(x - 1, y) == "w":
			im.fill_rect(Rect2i(dst, Vector2i(3, ti)), Color(0.38, 0.26, 0.17))
		if gat(x + 1, y) == "w":
			im.fill_rect(Rect2i(dst + Vector2i(ti - 3, 0), Vector2i(3, ti)), Color(0.38, 0.26, 0.17))
	elif c == "w" and gat(x, y - 1) != "w" and gat(x, y - 1) != "d":   # the quay's shadow on the water
		im.fill_rect(Rect2i(dst, Vector2i(ti, 5)), Color(0.16, 0.42, 0.58))


func _box(r: Rect2, mark := true) -> void:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	_bodies.add_child(cs)
	if mark:
		_block_rect(r)


func _edges() -> void:
	_box(Rect2(0, 0, W * T, 3.0 * T), false)                              # the north wall
	_box(Rect2(0, 0, 2.0 * T, 78.0 * T), false)
	_box(Rect2(110.0 * T, 0, 2.0 * T, 78.0 * T), false)
	_box(Rect2(0, 78.0 * T - 4.0, 54.0 * T, 7.0 * T), false)              # the sea, either side of the pier
	_box(Rect2(58.0 * T, 78.0 * T - 4.0, 54.0 * T, 7.0 * T), false)
	_box(Rect2(52.0 * T, 84.0 * T - 6.0, 8.0 * T, T), false)              # and the pier's end


# ------------------------------------------------------------------------------------------------ pictures
func pic(name: String, src := "c") -> Array:
	if src == "s":
		if main._meta.has(name):
			var m: Array = main._meta[name]
			return [main._sheet, Rect2(m[0], m[1], m[2], m[3])]
		return []
	if src == "i":
		if main._int_rects.has(name):
			var q: Array = main._int_rects[name]
			return [main._int_atlas, Rect2(q[0], q[1], q[2], q[3])]
		return []
	if rects.has(name):
		var r: Array = rects[name]
		return [atlas, Rect2(r[0], r[1], r[2], r[3])]
	if main._city_rects.has(name) and main._city_atlas != null:   # Claude, 2026-12-10: Lumenhollow borrows from Solmere's sheet
		var r1: Array = main._city_rects[name]
		return [main._city_atlas, Rect2(r1[0], r1[1], r1[2], r1[3])]
	if main._int_rects.has(name):                    # a barrel or a crate from the old world's rooms will do in the street
		var q2: Array = main._int_rects[name]
		return [main._int_atlas, Rect2(q2[0], q2[1], q2[2], q2[3])]
	return []


func _sprite(name: String, feet: Vector2) -> Sprite2D:
	var p := pic(name)
	if p.is_empty():
		return null
	var at := AtlasTexture.new()
	at.atlas = p[0]
	at.region = p[1]
	var s := Sprite2D.new()
	s.texture = at
	s.centered = false
	s.offset = Vector2(-at.region.size.x * 0.5, -at.region.size.y).round()
	s.position = feet.round()
	actors.add_child(s)
	return s


func _radial() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.42))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


func _glow(at: Vector2, radius: float, col: Color, strength: float) -> void:
	var s := Sprite2D.new()
	s.texture = _glow_tex
	s.position = at
	s.scale = Vector2.ONE * radius / 64.0
	var mm := CanvasItemMaterial.new()
	mm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = mm
	s.modulate = Color(col.r, col.g, col.b, 0.0)
	s.z_index = 41
	add_child(s)
	_glows.append([s, strength])


func _sign(text: String, at: Vector2) -> void:
	var tag := Label.new()
	tag.text = text
	tag.add_theme_font_size_override("font_size", 22)
	tag.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	tag.add_theme_color_override("font_outline_color", Color(0.20, 0.10, 0.04))
	tag.add_theme_constant_override("outline_size", 7)
	tag.size = Vector2(520, 30)
	tag.position = Vector2(-260, -15)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var holder := Node2D.new()
	holder.scale = Vector2(0.5, 0.5)
	holder.position = at
	holder.z_index = 45
	holder.add_child(tag)
	holder.visible = false
	add_child(holder)
	_signs.append([holder, at])


func _building(b: Array) -> void:
	var name := str(b[0])
	var feet := Vector2(float(b[1]), float(b[2])) * T
	var s := _sprite(name, feet)
	var w := 6.0 * T
	var h := 6.0 * T
	if s != null:
		w = s.texture.get_size().x
		h = s.texture.get_size().y
	var house := str(b[3])
	_win_k = 1.0
	if _building_more(name, feet, w, h):
		return
	var deep := clampf(h * 0.42, 40.0, 190.0)
	_box(Rect2(feet.x - w * 0.44, feet.y - deep, w * 0.88, deep - 2.0))
	if s != null:
		_fade.append([s, Rect2(feet.x - w * 0.5, feet.y - h, w, h - deep - 4.0)])
	# lit windows after dark, and a lamp over the door
	if _win_k > 0.0:
		_glow(feet + Vector2(0, -22.0), 90.0, WINDOW, 0.75 * _win_k)
		_glow(feet + Vector2(-w * 0.26, -deep * 0.9), 110.0, WINDOW.lightened(0.08), 0.6 * _win_k)
		_glow(feet + Vector2(w * 0.26, -deep * 0.9), 110.0, WINDOW.lightened(0.08), 0.6 * _win_k)
	if str(b[4]) != "":
		_sign(str(b[4]), feet + Vector2(0, -minf(h - 14.0, 96.0)))
	if house != "":
		doors.append([Rect2(feet.x - 22.0, feet.y - 6.0, 44.0, 30.0), house, str(b[4]) if str(b[4]) != "" else HOME_WORDS, feet])


## a building's own lights; true when it is no house at all (the Sun Gate stands in the wall)
func _building_more(name: String, feet: Vector2, _w: float, h: float) -> bool:
	if name == "c_gate":
		_glow(feet + Vector2(0, -h * 0.5), 150.0, Color(1.0, 0.75, 0.4), 0.55)
		return true
	if name == "c_beacon":
		_glow(feet + Vector2(0, -h + 26.0), 420.0, Color(1.0, 0.82, 0.45), 0.95)
	if name == "c_palace":
		_glow(feet + Vector2(0, -h * 0.55), 380.0, Color(1.0, 0.85, 0.55), 0.5)
	return false


func _prop(name: String, feet: Vector2, kind: String) -> void:
	var s := _sprite(name, feet)
	if s == null:
		return
	var w: float = s.texture.get_size().x
	var h: float = s.texture.get_size().y
	match kind:
		"big":
			var deep := clampf(h * 0.45, 18.0, 70.0)
			_box(Rect2(feet.x - w * 0.42, feet.y - deep, w * 0.84, deep - 2.0))
			if h > 90.0:
				_fade.append([s, Rect2(feet.x - w * 0.5, feet.y - h, w, h - deep - 4.0)])
		"prop":
			_box(Rect2(feet.x - w * 0.38, feet.y - 14.0, w * 0.76, 12.0))
		"tree":
			_box(Rect2(feet.x - 8.0, feet.y - 10.0, 16.0, 9.0))
			_fade.append([s, Rect2(feet.x - w * 0.5, feet.y - h, w, h - 16.0)])
		"post":
			_box(Rect2(feet.x - 5.0, feet.y - 7.0, 10.0, 6.0), false)
		"arch":                                      # its two feet stand; the way under it is open
			_box(Rect2(feet.x - w * 0.5, feet.y - 10.0, 14.0, 9.0), false)
			_box(Rect2(feet.x + w * 0.5 - 14.0, feet.y - 10.0, 14.0, 9.0), false)
			_fade.append([s, Rect2(feet.x - w * 0.5, feet.y - h, w, h - 14.0)])
		"flat":
			s.z_index = -1
			s.y_sort_enabled = false
		"sea":
			pass
	_prop_more(name, feet, w, h)


## a thing's own light and life
func _prop_more(name: String, feet: Vector2, w: float, h: float) -> void:
	if name == "c_lamp":
		_glow(feet + Vector2(0, -h + 10.0), 170.0, Color(1.0, 0.78, 0.42), 0.9)
	elif name == "c_fountain":
		_glow(feet + Vector2(0, -h * 0.5), 150.0, Color(0.6, 0.85, 1.0), 0.35)
		var p := CPUParticles2D.new()                 # the water leaps
		p.amount = 26
		p.lifetime = 0.9
		p.position = feet + Vector2(0, -h * 0.78)
		p.direction = Vector2(0, -1)
		p.spread = 38.0
		p.initial_velocity_min = 34.0
		p.initial_velocity_max = 62.0
		p.gravity = Vector2(0, 150.0)
		p.scale_amount_min = 1.5
		p.scale_amount_max = 2.5
		p.color = Color(0.85, 0.96, 1.0, 0.85)
		p.z_index = 3
		add_child(p)
	elif name == "c_ship":
		_glow(feet + Vector2(-w * 0.2, -h * 0.4), 130.0, Color(1.0, 0.8, 0.45), 0.6)
	elif name in ["c_stall_a", "c_stall_b", "c_stall_c", "c_cafe"]:
		_glow(feet + Vector2(0, -h * 0.5), 110.0, Color(1.0, 0.75, 0.4), 0.55)


func _frames(p: Array, src: String) -> Array:
	var rg: Rect2 = p[1]
	var im := _img_of(p[0]).get_region(Rect2i(rg))
	var out: Array = []
	for f in Walk._build(im, "fb"):
		out.append(ImageTexture.create_from_image(f))
	out.append(ImageTexture.create_from_image(im))
	return out


func _person(p: Array) -> void:
	var pc := pic(str(p[1]), str(p[2]))
	if pc.is_empty():
		return
	var w := Walker.new()
	w.city = self
	w.id = str(p[0])
	w.use = str(p[5])
	w.label = str(p[6])
	w.home = Vector2(float(p[3]), float(p[4])) * T
	w.roam = float(p[7])
	w.speed = float(p[8])
	w.day_only = bool(p[9])
	w.position = w.home
	w._goal = w.home
	if p.size() > 10 and p[10] is Array:              # Claude, 2026-12-10: a patrol route, in tiles
		for q in p[10]:
			w.route.append(Vector2(float(q[0]), float(q[1])) * T)
		w._goal = w.route[0]
	if p.size() > 11 and str(p[11]) == "pair" and not _walkers.is_empty():
		w.lead = _walkers[-1]
	w._t = randf() * 9.0
	var rg: Rect2 = pc[1]
	var sh := Polygon2D.new()                        # a soft shadow at the feet
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(Vector2(cos(a) * rg.size.x * 0.34, sin(a) * 4.0 - 1.0))
	sh.polygon = pts
	sh.color = Color(0.25, 0.12, 0.05, 0.3)
	w.add_child(sh)
	w.spr = Sprite2D.new()
	w.spr.centered = false
	w.spr.offset = Vector2(-rg.size.x * 0.5, -rg.size.y + 2.0).round()
	if w.roam > 0.0 or not w.route.is_empty() or w.lead != null:
		w.frames = _frames(pc, str(p[2]))
		w.spr.texture = w.frames[4]
	else:
		var at := AtlasTexture.new()
		at.atlas = pc[0]
		at.region = rg
		w.spr.texture = at
	w.add_child(w.spr)
	if w.id != "" and solmere != null:
		var tag := Label.new()
		tag.text = solmere.npc_name(w.id).get_slice(",", 0)
		tag.add_theme_font_size_override("font_size", 20)
		tag.add_theme_color_override("font_color", Color(1.0, 0.9, 0.62))
		tag.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.03))
		tag.add_theme_constant_override("outline_size", 7)
		tag.size = Vector2(360, 28)
		tag.position = Vector2(-180, (-rg.size.y - 16.0) * 2.0)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var holder := Node2D.new()
		holder.scale = Vector2(0.5, 0.5)
		holder.z_as_relative = false
		holder.z_index = 45
		holder.add_child(tag)
		w.add_child(holder)
		tag.visible = false
		w.tag = tag
	actors.add_child(w)
	_walkers.append(w)


func _dummy(feet: Vector2) -> void:
	var d := Dummy.new()
	d.city = self
	d.position = feet
	var pc := pic("c_dummy")
	if not pc.is_empty():
		var at := AtlasTexture.new()
		at.atlas = pc[0]
		at.region = pc[1]
		d.spr = Sprite2D.new()
		d.spr.texture = at
		d.spr.centered = false
		d.spr.offset = Vector2(-at.region.size.x * 0.5, -at.region.size.y).round()
		d.add_child(d.spr)
		d.body_h = at.region.size.y
	actors.add_child(d)
	_box(Rect2(feet.x - 7.0, feet.y - 8.0, 14.0, 7.0))
	_dummies.append(d)


func _sparkle_sea() -> void:
	var p := CPUParticles2D.new()
	p.amount = 60
	p.lifetime = 1.6
	p.position = Vector2(W * 0.5, 81.2) * T
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(W * 0.5 * T, 2.6 * T)
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 8.0
	p.direction = Vector2(1, 0)
	p.spread = 10.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.5, Color(1.0, 1.0, 0.92, 0.9))
	p.color_ramp = g
	p.z_index = -2
	add_child(p)


# ------------------------------------------------------------------------------------------------ coming in and going out
## the party has just come into the streets (by ship, or out of a door)
func shown(on: bool) -> void:
	visible = on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for d in _dummies:
		if on and not combat.props.has(d):
			combat.props.append(d)
		elif not on:
			combat.props.erase(d)
	if not on and _drill_t > 0.0:
		_drill_t = 0.0
	_mark_t = 0.0


# ------------------------------------------------------------------------------------------------ every frame
## each frame from the game while the party walks the streets; gives back the hint to show
func step(delta: float) -> String:
	var hp: Vector2 = main.hero.global_position - global_position
	var sky: Array = main._sky()
	var night: float = sky[1]
	var ga := _light(sky)
	if main.lamps!=null:
		var restored:bool=main.lamps.lit(main.lamps.PORTS[main._city_id])
		if not restored:
			ga*=.27
			_dusk.modulate=_dusk.modulate.darkened(.14)
		elif main.lamps.ending=="hearths": ga*=1.4
	var now := Time.get_ticks_msec() / 1000.0
	for g in _glows:
		var s: Sprite2D = g[0]
		s.modulate.a = ga * float(g[1]) * (0.94 + 0.06 * sin(now * 3.1 + s.position.x * 0.05))
	var dark: bool = night > 0.6
	for w in _walkers:
		var hide: bool = (w.day_only and dark) or _hidden(w)
		if w.visible == hide:
			w.visible = not hide
		if not hide:
			w.tick(delta, hp)
	for f in _fade:                                  # see the party behind a roof or a tree
		var s: Sprite2D = f[0]
		var r: Rect2 = f[1]
		var want := 0.42 if r.has_point(hp) else 1.0
		if absf(s.modulate.a - want) > 0.01:
			s.modulate.a = move_toward(s.modulate.a, want, delta * 3.0)
	for sg in _signs:
		var hl: Node2D = sg[0]
		var near: bool = hp.distance_to(sg[1] + Vector2(0, 80.0)) < 300.0
		if hl.visible != near:
			hl.visible = near
	_spots(delta, hp)
	if _drill_t > 0.0:
		_drill_t -= delta
		if _drill_t <= 0.0:
			solmere.drill_done(_drill_harm)
		else:
			use_here = []
			return "THE DRILL   %d s   -   hit the dummies!" % int(ceil(_drill_t))
	# doors: walk up into them
	for d in doors:
		var z: Rect2 = d[0]
		if z.has_point(hp):
			if main._push_up and main._door_cool <= 0.0 and not play.menu_open():
				var shut := _door_shut(str(d[1]), dark)
				if shut != "":
					play._say(shut)
					main._door_cool = 2.0
					return ""
				main.city_enter(str(d[1]), d[3] + global_position)
				return ""
			use_here = []
			return "W / Up   enter %s" % str(d[2])
	use_here = []
	var bd := 50.0
	for w in _walkers:
		if w.visible and w.use != "":
			var dd: float = hp.distance_to(w.position)
			if dd < bd:
				bd = dd
				use_here = [w.use, w.label]
	for t in _talk:
		var dp: float = hp.distance_to(t[0])
		if dp < bd - 6.0:
			bd = dp + 6.0
			use_here = [t[1], t[2]]
	return ("E  " + str(use_here[1])) if not use_here.is_empty() else ""


## the light of the hour: tints the streets, and says how bright the lamps and windows are (0..1)
func _light(sky: Array) -> float:
	var night: float = sky[1]
	var sc: Color = sky[0]
	_dusk.modulate = Color.WHITE.lerp(sc, 0.22).lerp(Color(0.56, 0.56, 0.86), night * 0.62)
	return smoothstep(0.12, 0.6, night)


func _hidden(w) -> bool:
	return w.id == "nettle" and _hiding()


## why a door will not open now ("" when it will)
func _door_shut(house: String, dark: bool) -> String:
	return "The palace doors are shut till morning." if house == "palace" and dark else ""


func _hiding() -> bool:
	for k in _marks:
		if str(k).begins_with("hide"):
			return true
	return false


func _spots(delta: float, hp: Vector2) -> void:
	_mark_t -= delta
	if _mark_t <= 0.0:
		_mark_t = 0.5
		var want: Dictionary = solmere.spots()
		for k in _marks.keys():
			if not want.has(k):
				_marks[k].queue_free()
				_marks.erase(k)
		for k in want:
			if not _marks.has(k) and SPOTS.has(k):
				var n := Polygon2D.new()
				n.polygon = PackedVector2Array([Vector2(0, -9), Vector2(3, -3), Vector2(9, 0), Vector2(3, 3), Vector2(0, 9), Vector2(-3, 3), Vector2(-9, 0), Vector2(-3, -3)])
				n.color = Color(1.0, 0.95, 0.6)
				n.position = SPOTS[k] * T + Vector2(0, -14.0)
				n.z_index = 30
				add_child(n)
				_marks[k] = n
	var now := Time.get_ticks_msec() / 1000.0
	for k in _marks.keys():
		var n: Polygon2D = _marks[k]
		n.scale = Vector2.ONE * (0.75 + 0.35 * sin(now * 5.0))
		n.rotation = now * 1.4
		if hp.distance_to(SPOTS[k] * T) < 30.0 and not play.menu_open():
			n.queue_free()
			_marks.erase(k)
			combat.burst(main.hero.global_position + Vector2(0, -30), Color(1.0, 0.9, 0.5), 12, 40.0)
			solmere.found(str(k))
			_mark_t = 0.0
			return


# ------------------------------------------------------------------------------------------------ using things
func use() -> void:
	if use_here.is_empty():
		return
	var u := str(use_here[0])
	if u.begins_with("npc:"):
		solmere.talk(u.substr(4))
		return
	if LINES.has(u):
		var L: Array = LINES[u]
		play._say(L[randi() % L.size()])
		return
	if _use_more(u):
		return
	solmere.room_use(u)


## the things in this city's streets; true when it was one of them
func _use_more(u: String) -> bool:
	match u:
		"fountain":
			if play.gold < 1:
				play._say("Not a coin to your name. The fountain forgives you.")
			elif _wish_day == main.day_n:
				play.gold -= 1
				play._say("Plink. One wish a day comes true in Solmere; the rest are for the fountain.")
			else:
				_wish_day = main.day_n
				play.gold -= 1
				combat.heal(combat.hp_max)
				combat.ember = minf(100.0, combat.ember + 40.0)
				combat.bloom(main.hero.global_position + Vector2(0, -24), 70.0, Color(0.7, 0.9, 1.0), 0.8)
				play._say("Plink. The water flashes gold: you feel whole, and the Ember stirs.")
		"statue":
			play._say("\"THE LAMPLIGHTER. She lit the Beacon the night the sun fell. We never learned her name; we kept her light.\"")
		"well":
			combat.heal(combat.hp_max * 0.25)
			play._say("Cold, sweet water. Somebody has left a tin cup on a chain, and nobody has stolen it.")
		"stall":
			play.market_at(main.outside_at())
		"fruit":
			var pm: float = main.society.price_mult()
			play._open("The fruit stall", [["A Solmere orange: mends a quarter of your health", int(round(4 * pm)), true, "call", func(): _orange()],
				["A basket for the road: mends you whole", int(round(14 * pm)), true, "call", func(): _basket()], ["Leave", 0, true, "leave", null]])
		"sol:ship":
			solmere.sail_menu()
		_:
			return false
	return true


func _orange() -> void:
	combat.heal(combat.hp_max * 0.25)
	play._say("Sweet, and warm from the sun.")


func _basket() -> void:
	combat.heal(combat.hp_max)
	play._say("Oranges, figs and a honey cake. Gone before the next corner.")


# ------------------------------------------------------------------------------------------------ the drill
func drill_hit(d, opts: Dictionary) -> void:
	if opts.get("ally", false) or opts.get("quiet", false):
		return
	if _drill_t <= 0.0:
		_drill_t = float(solmere.DRILL_SEC)
		_drill_harm = 0.0
		play._banner("THE DRILL", "%d seconds - everything you have!" % int(solmere.DRILL_SEC))
	var harm: float = combat.hero_damage() * float(opts.get("mult", 1.0))
	_drill_harm += harm
	var at: Vector2 = d.global_position + Vector2(randf_range(-8, 8), -d.body_h - 6.0)
	combat.number(at, str(int(round(harm))), Color(1.0, 0.92, 0.6), harm > combat.hero_damage() * 1.5)
	combat.sparks(d.global_position + Vector2(0, -d.body_h * 0.5), Vector2.UP, Color(0.95, 0.85, 0.55), 5, 0.6)
