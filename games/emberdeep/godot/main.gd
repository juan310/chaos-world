extends Node2D
## Claude, 2026-12-06: Emberdeep - the Ashen World. The open world Sir asked for ("a huge open world map with
## dungeons, towns, cities, ports and buildable bases ... alive and beautiful, dark at the same time"), made by
## continent.py + build_world.py with SightForge Studio and streamed by SightForge's sf_world.gd.
##   * the world: 2048 x 2048 tiles of 32 px, nine regions round the Maw plus two island chains, every town, city,
##     port, castle, crypt, dungeon mouth, beacon and lair standing at its place
##   * the hero (hero.gd) with Pip and Sister Ione (follower.gd); creatures at the world's spawn spots (critter.gd)
##   * lava that glows and moves, frozen lakes, the Gloam (darkness that thickens toward the Maw), a day and night
##     cycle, lights in every settlement, a lantern for the hero, region banners, place names, the minimap
##   * the air of every region (snow, ash, embers, leaves, fireflies, spores, mist, rain), and trees and buildings
##     that let you see the party through them
##   * fighting (combat.gd): the hero's combo, heavy blow, dash attack and skills; monsters that warn, take turns
##     and fight back; Pip and Ione fighting beside the hero; health, Ember, the Sun meter, levels; a boss bar
## Keys: WASD / arrows walk, Shift runs, Space dashes, left click or J attacks (hold right click or K for a heavy
## blow), Q Cleave, E Charge, R Firebolt, F Flame Wave, C Sunflare, mouse wheel or +/- zooms, M map, L lantern,
## T time, F3 info.
## Pad: left stick walks, RB runs, A dashes, X attacks, hold Y heavy, LB Cleave, LT Charge, B Firebolt, RT Flame Wave,
## right stick click Sunflare; the right stick aims.
## Film (for checks and pictures): godot --path <project> -- film <shots folder> [fight]   prints ED_FILM {json}, quits.

const World = preload("res://sf_world.gd")
const Minimap = preload("res://sf_minimap.gd")
const Hero = preload("res://hero.gd")
const Follower = preload("res://follower.gd")
const Critter = preload("res://critter.gd")
const Boss = preload("res://boss.gd")       # Claude, 2026-12-10: the lords of the lands (boss.gd)
const Combat = preload("res://combat.gd")
const Dragon = preload("res://dragon.gd")
const Interior = preload("res://interior.gd")
const Play = preload("res://play.gd")          # Claude, 2026-12-07: gold, potions, shops, bounties, chests, journal
const INSIDE_AT := Vector2(-90000.0, -90000.0)    # Claude, 2026-12-06: rooms are built out here, far off the map
const Dungeon = preload("res://dungeon.gd")    # Claude, 2026-12-07: the halls under cave mouths and crypt doors
const DUNGEON_AT := Vector2(-90000.0, -60000.0)
const CITY_AT := Vector2(-90000.0, -30000.0)   # Claude, 2026-12-10: Solmere, the Sunlit City, is built out here (city.gd)
const CITY2_AT := Vector2(-90000.0, -16000.0)  # Claude, 2026-12-10: and Lumenhollow, the City Below (deepcity.gd)
const Events = preload("res://events.gd")      # Claude, 2026-12-07: world events (Gloam rifts at night)
const Touch = preload("res://touch.gd")        # Claude, 2026-12-07: phone controls
const Base = preload("res://base.gd")          # Claude, 2026-12-07: your land at the Homestead, and what you build
const Walls = preload("res://walls.gd")        # Claude, 2026-12-07: castle and city walls, drawn whole
const Society = preload("res://society.gd")    # Claude, 2026-12-07: ranks, lords, guilds, companions, inns
const People = preload("res://people.gd")      # Claude, 2026-12-07: townsfolk, soldiers, the underworld
const Story = preload("res://story.gd")        # Claude, 2026-12-07: the main story, "The Eight Rays"
const Scenes3D = preload("res://scenes3d.gd")  # Claude, 2026-12-07: the story's scenes in 3D
const DIR := "res://world/ashen_world/"
const DAY_LEN := 900.0              # Claude, 2026-12-07: a day and a night in 15 minutes (was 10)
const ZOOMS := [0.25, 0.5, 1.0, 2.0, 3.0]
const MAX_CRITTERS := 40
const MAX_LIGHTS := 64

const OVERLAY_SHADER := """shader_type canvas_item;
// Emberdeep's lava and ice over SightForge's ground: soft wandering edges, lava that pulses and creeps
uniform sampler2D lava_mask : filter_linear, repeat_disable;
uniform sampler2D ice_mask : filter_linear, repeat_disable;
uniform sampler2D lava_tex : filter_nearest, repeat_enable;
uniform sampler2D ice_tex : filter_nearest, repeat_enable;
uniform sampler2D wob : filter_linear, repeat_enable;
uniform vec2 size_tiles = vec2(2048.0);
uniform float tile_px = 32.0;
uniform float tex_tiles = 4.0;
void fragment() {
	vec2 p = UV * size_tiles;
	vec2 ps = (floor(p * tile_px) + 0.5) / tile_px;
	vec2 n = texture(wob, ps * 0.11).rg - 0.5;
	vec2 q = (ps + n * 0.9) / size_tiles;
	float lv = texture(lava_mask, q).r;
	float ic = texture(ice_mask, q).r;
	float la = smoothstep(0.32, 0.55, lv);
	float ia = smoothstep(0.32, 0.55, ic);
	vec4 col = vec4(0.0);
	if (ia > 0.0) {
		vec3 c = texture(ice_tex, ps / tex_tiles).rgb;
		c = mix(c, vec3(0.80, 0.90, 1.0), 0.18);
		if (ic < 0.62) c *= 1.18;
		col = vec4(c, ia * 0.94);
	}
	if (la > 0.0) {
		vec2 uv = ps / tex_tiles + vec2(sin(TIME * 0.35 + ps.y * 0.45), cos(TIME * 0.3 + ps.x * 0.45)) * 0.035 + vec2(TIME * 0.006, 0.0);
		vec3 c = texture(lava_tex, uv).rgb;
		float pulse = 0.88 + 0.12 * sin(TIME * 2.1 + ps.x * 0.7 + ps.y * 0.5);
		c = c * pulse * 1.2 + vec3(0.10, 0.03, 0.0);
		c = mix(vec3(0.07, 0.045, 0.04), c, smoothstep(0.34, 0.7, lv));
		col = vec4(c, la);
	}
	COLOR = col;
}
"""

const DARK_SHADER := """shader_type canvas_item;
render_mode blend_mul;
// the light of the world, multiplied over everything: the day's colour, the Gloam's darkness (thickest toward the
// Maw), the glow of lava, and the lights of towns, beacons, lanterns - in bands, like the pixel art it lies on
uniform sampler2D gloam : filter_linear, repeat_disable;
uniform sampler2D glow : filter_linear, repeat_disable;
uniform vec2 size_tiles = vec2(2048.0);
uniform float tile_px = 32.0;
uniform vec3 ambient = vec3(1.0);
uniform float night = 0.0;
uniform float restored = 0.0;
uniform float gleam = 0.0;
uniform bool true_day = false;
uniform int nlights = 0;
uniform vec4 lights[64];
uniform vec4 lcols[64];
void fragment() {
	vec2 p = UV * size_tiles;
	vec2 wp = (floor(p * tile_px) + 0.5);
	float g = texture(gloam, UV).r * (1.0 - restored * (true_day ? .86 : .53));
	vec3 base = ambient * mix(vec3(1.0), vec3(0.40, 0.34, 0.52), g);
	vec3 add = vec3(0.0);
	for (int i = 0; i < nlights; i++) {
		vec4 L = lights[i];
		float d = distance(wp, L.xy);
		float a = 1.0 - smoothstep(L.z * 0.15, L.z, d);
		add += lcols[i].rgb * a * a * L.w;
	}
	float gl = texture(glow, UV).r;
	add += vec3(1.0, 0.42, 0.12) * gl * 1.4;
	float dark = max(night, g);
	vec3 col = base + add * (smoothstep(0.25, 0.85, dark)+gleam);      // lights show only once it is dark
	col = floor(min(col, vec3(true_day ? 1.0 : .94)) * 24.0 + 0.5) / 24.0;    // and never wash the ground out to white
	// the edges of the screen sink into the dark (more at night)
	float vg = smoothstep(0.85, 0.30, distance(SCREEN_UV, vec2(0.5)));
	col *= mix(0.78 - 0.16 * dark, 1.0, vg);
	COLOR = vec4(min(col, vec3(1.0)), 1.0);
}
"""

var world: Node2D
var hero
var combat
var pip
var ione
var cam: Camera2D
var minimap: Control
var ed: Dictionary = {}
var T := 32.0
var size_tiles := Vector2(2048, 2048)
var region_img: Image
var day_t := 0.30
var zoom_i := 3
var _dark_mat: ShaderMaterial
var lamps
var fireside
var wick
var skyfire
var _lights: Array = []           # [pos, radius px, colour, strength, flicker]
var _sheet: Texture2D
var _meta: Dictionary
var _critters := {}               # spawn key -> critter node
var _spawn_t := 0.0
var _light_t := 0.0
var _region := -1
var _region_t := 0.0
var _banner: Label
var _banner_sub: Label
var _hud: Label
var _note: Label
var _note_until := 0.0
var _labels: Control
var _label_nodes := {}
var _big_map := false
var _show_info := false
var _ready_done := false
var _film := false
var _shots_dir := ""
var _film_list: Array = []
var _film_i := -1
var _film_wait := 0
var _film_cast := {}                           # Claude, 2026-12-10: which film casts have begun
var _film_out: Array = []
var _fps_acc: Array = []
var _tall := {}                   # cell -> trees and buildings there (Sprite2D), for seeing the party through them
var _faded := {}                  # Sprite2D -> true while see-through
var _see_t := 0.0
var _sweep_t := 10.0
var _air := {}                    # name -> CPUParticles2D
var _air_t := 0.0
var _gloam_img: Image
var _blights := {}                # cell -> [[pos, radius, colour, strength, flicker, building node]]: lit windows
var _edge: Control                # glows at the screen's edge toward beacons, towns and dungeons out of sight
var _edge_marks: Array = []
var _edge_t := 0.0
var _dead_until := {}             # spawn key -> time its monster may come back (90 s after it died)
var _bars: Control                # health, Ember, Sun, experience, skills, the boss's bar
var _mouse_t := -99.0
var _trig := [false, false]
var _fallen := 0.0
var _lords := {}                     # Claude, 2026-12-10: region -> its lord, while it is out
var _lord_at := {}                   # region -> its lair [name, kind, pos, radius, region]
var _lord_seen := {}
var _running := false                # Claude, 2026-12-09: Shift (or the stick pushed far) is held: the first steps watch it
var _film_pack: Array = []
var _film_t := 0
var _film_phase := 0
var _dragon                       # Hoarwing at Rimecrown Keep, while she is near
var _dragon_done := ""            # "slain" or "spared": she does not come back
var _zoom_hold := false
var _bld: Dictionary = {}         # Claude, 2026-12-06: the buildings one can enter (assets/buildings.json)
var _int_atlas: Texture2D
var _int_rects: Dictionary = {}
var _doors := {}                  # cell -> [[door pos, piece name, mirrored, node]]
var _room = null                  # the room the party is in
var _room_door: Array = []        # the door they came in by
var _room_zoom := 1.0
var _door_cool := 0.0
var _piers: Array = []             # Claude, 2026-12-07: [pier pos, node, port name] - boats to the other ports
var _pier_t := 0.0
var _pier_used := false
var _stalls: Array = []            # Claude, 2026-12-07: [stall pos, node] - every town's market
var _push_up := false             # the player pushes up (into a door)
var _use_here: Array = []         # the use at hand inside: [stand pos, use, label, node]
var _used_at := {}                # once-only uses (chests) and how recently others were used
var _hint: Label
var play                          # Claude, 2026-12-07: the things to do (play.gd)
var _dun = null                   # Claude, 2026-12-07: the dungeon the party is down in (dungeon.gd)
var base                          # Claude, 2026-12-07: your land (base.gd)
var events                        # Claude, 2026-12-07: world events (events.gd)
var roamer                             # Claude, 2026-12-10: the lord that walks the land (roamer.gd)
var hunt                               # Claude, 2026-12-10: hunts by tracks (hunt.gd)
var siege                              # Claude, 2026-12-10: night sieges (siege.gd)
var music                              # Claude, 2026-12-10: the music (music.gd); F5 turns it off and on
var save_slot := 1                     # Claude, 2026-12-10: the page chosen on the title (title.gd): 1, 2 or 3
var walls                         # Claude, 2026-12-07: the castle and city walls (walls.gd)
var society                       # Claude, 2026-12-07: ranks, lords, guilds, companions, inns (society.gd)
var people                        # Claude, 2026-12-07: the towns' people and soldiers (people.gd)
var story                         # Claude, 2026-12-07: the main story (story.gd)
var cut                           # Claude, 2026-12-07: the 3D story scenes (scenes3d.gd)
var day_n := 1                    # Claude, 2026-12-07: the days, counted
var touch                         # Claude, 2026-12-07: phone controls (touch.gd)
var _pit_next := false             # Claude, 2026-12-10: the next way down is the Ember Pit
var _dun_door: Array = []         # the cave mouth or crypt door they went down by
var city = null                   # Claude, 2026-12-10: Solmere's streets (city.gd), built the first time a ship gets there
var solmere                       # its people, quests, factions and rooms (solmere.gd)
var bell
var lumen                         # Claude, 2026-12-10: Lumenhollow's people, quests, factions, rooms and houses (lumen.gd)
var town                          # the city the party is in (solmere or lumen); city is its streets
var _film_try := 0                   # Claude, 2026-12-11: the film's search for a dungeon with a pit: places tried,
var _film_need_at := ""              # the dungeon that has one,
var _film_need_pos := Vector2.ZERO   # and where the party stood outside it
var _ride_sheet: Image
var _film_ride_door: Array = []      # Claude, 2026-12-11: the film's mount shot: the door it rides up to
var _cities := {}                 # "solmere" / "lumen" -> the streets, once built
var _city_id := "solmere"
var pets                          # the pets that walk with you (pets.gd)
var mounts                        # Claude, 2026-12-10: the beasts you ride (mounts.gd)
var _under_atlas: Texture2D       # assets/under.png: SightForge's pictures of Lumenhollow, its people and the mounts
var _under_rects := {}
var _in_city := false
var _city_from: Array = []        # [where the party took ship (world), the port's name]
var _city_atlas: Texture2D        # assets/city.png: SightForge's pictures of the city, its people and the pets
var _city_rects: Dictionary = {}
var _dun_zoom := 1.0
## the light a building gives at night: [radius px, colour, strength, flicker, height share]
const WINDOW := {"h_house": [112.0, Color(1.0, 0.74, 0.42), 0.8, 0.08, 0.4], "h_stonehouse": [112.0, Color(1.0, 0.74, 0.42), 0.8, 0.08, 0.4],
	"h_stilt": [104.0, Color(1.0, 0.76, 0.45), 0.75, 0.1, 0.45], "h_tent": [88.0, Color(1.0, 0.62, 0.3), 0.75, 0.15, 0.3],
	"h_tavern": [184.0, Color(1.0, 0.72, 0.38), 1.0, 0.1, 0.35], "h_smithy": [168.0, Color(1.0, 0.48, 0.18), 1.0, 0.2, 0.3],
	"h_chapel": [152.0, Color(1.0, 0.9, 0.66), 0.85, 0.04, 0.45], "h_keep": [224.0, Color(1.0, 0.7, 0.45), 0.9, 0.06, 0.3],
	"h_tower": [112.0, Color(1.0, 0.7, 0.45), 0.8, 0.08, 0.6], "h_stall": [88.0, Color(1.0, 0.8, 0.5), 0.7, 0.1, 0.3],
	"h_ship": [128.0, Color(1.0, 0.8, 0.5), 0.8, 0.12, 0.5], "h_dock": [88.0, Color(1.0, 0.78, 0.48), 0.7, 0.12, 0.6],
	"h_beacon": [240.0, Color(1.0, 0.55, 0.22), 1.0, 0.15, 0.6], "h_crypt": [136.0, Color(0.55, 1.0, 0.7), 0.8, 0.08, 0.3],
	"h_cave": [128.0, Color(0.72, 0.4, 1.0), 0.8, 0.08, 0.3], "h_lighthouse": [144.0, Color(1.0, 0.92, 0.7), 1.0, 0.05, 0.85],
	"h_townhouse": [120.0, Color(1.0, 0.74, 0.42), 0.8, 0.08, 0.45], "h_shop": [128.0, Color(1.0, 0.78, 0.46), 0.85, 0.06, 0.35],
	"h_barn": [96.0, Color(1.0, 0.7, 0.4), 0.6, 0.12, 0.35], "p_lamp": [120.0, Color(1.0, 0.8, 0.5), 0.9, 0.08, 0.85]}
## what glows at the screen's edge, and in what colour
const EDGE := {"beacon": Color(1.0, 0.55, 0.2), "city": Color(1.0, 0.84, 0.5), "town": Color(1.0, 0.84, 0.5),
	"port": Color(0.75, 0.9, 1.0), "castle": Color(0.95, 0.9, 1.0), "dungeon": Color(0.72, 0.45, 1.0),
	"crypt": Color(0.55, 1.0, 0.7), "lighthouse": Color(1.0, 0.95, 0.75), "shrine": Color(0.45, 1.0, 0.95)}
const SEE_CELL := 256.0
## the air of each region: [Cinderfall Vale, Mirewood, Saltgrave Coast, Hollowpeak, Ashen Waste, Thornreach,
## Hollow Capital, the Maw, Skyrift Isles, Sunken Isles]
const AIR := {1: ["leaves", "fireflies"], 2: ["spores", "mist", "fireflies_green"], 3: ["drizzle", "mist_sea"], 4: ["snow"],
	5: ["ash", "embers"], 6: ["leaves", "spores", "fireflies"], 7: ["dust", "ash_light"], 8: ["ash", "embers_rise"],
	9: ["snow_wind"], 10: ["rain", "mist_sea"]}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() >= 1 and a[0] == "film":
		_film = true
		_shots_dir = a[1] if a.size() > 1 else OS.get_user_data_dir()
	# Claude, 2026-12-10: the title and its three pages come first; the world is built once a page is chosen (title.gd)
	if _film and a.size() > 2 and a[2] == "title":
		var tf = load("res://title.gd").new()
		add_child(tf)
		tf.film(_shots_dir)
		return
	music = preload("res://score.gd").new()
	add_child(music)
	if not _film or (a.size() > 2 and a[2] == "boot"):  # ("film boot": the title picks page I by itself, then the world is built as ever)
		var ti = load("res://title.gd").new()
		add_child(ti)
		if not _film and ti._pages[ti.sel].get("score",true): music.title()
		if _film:
			ti.film_pick(_shots_dir)
		save_slot = await ti.chosen
	ed = JSON.parse_string(FileAccess.get_file_as_string(DIR + "emberdeep_world.json"))
	_sheet = load("res://assets/sprites.png")
	_meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	_load_interiors()
	world = World.new()
	world.world_file = DIR + "ashen_world.sfworld.json"
	world.piece_made.connect(_on_piece)
	add_child(world)
	if world.info.is_empty():
		push_error("Emberdeep: the world did not load")
		return
	T = float(world.info["tile"])
	size_tiles = Vector2(world.info["sizePx"][0], world.info["sizePx"][1]) / T
	region_img = _img("region.png")
	_gloam_img = _img("gloam.png")
	if _gloam_img != null:
		_gloam_img.convert(Image.FORMAT_L8)
	_overlay()
	_darkness()
	_make_lights()
	_spawn_party()
	walls = Walls.new()                              # Claude, 2026-12-07: one closed ring of brick round each castle
	add_child(walls)
	walls.setup(self, ed.get("walls", []))
	_make_hud()
	base = Base.new()                                # (before the game loads: the save holds your land)
	add_child(base)
	base.setup(self)
	play = Play.new()
	add_child(play)
	if not _film:                                    # Claude, 2026-12-10: the page chosen on the title (films keep their own file)
		play._save_path = load("res://title.gd").path(save_slot)
	play.setup(self)
	hero.aim_now = _aim_now                          # Claude, 2026-12-10: a held skill turns with the aim
	society = Society.new()                          # Claude, 2026-12-07: after the save is read
	add_child(society)
	society.setup(self)
	society.ready_up(play.soc_data)
	solmere = load("res://solmere.gd").new()        # Claude, 2026-12-10: the Sunlit City's people, and the pets
	add_child(solmere)
	solmere.setup(self)
	solmere.load_state(play.sol_data)
	town = solmere
	lumen = load("res://lumen.gd").new()            # Claude, 2026-12-10: the City Below
	add_child(lumen)
	lumen.setup(self)
	lumen.load_state(play.lum_data)
	bell = load("res://bellwater.gd").new()
	add_child(bell)
	bell.setup(self)
	bell.load_state(play.bell_data)
	pets = load("res://pets.gd").new()
	add_child(pets)
	pets.atlas = _city_atlas
	pets.rects = _city_rects
	pets.setup(self)
	pets.load_state(play.pets_data)
	mounts = load("res://mounts.gd").new()          # Claude, 2026-12-10
	add_child(mounts)
	mounts.atlas = _under_atlas
	mounts.rects = _under_rects
	mounts.setup(self)
	mounts.load_state(play.mounts_data)
	society.apply_perks()
	people = People.new()                            # Claude, 2026-12-07: townsfolk, guards, the underworld
	add_child(people)
	people.setup(self)
	cut = Scenes3D.new()                             # Claude, 2026-12-07: the story and its 3D scenes
	add_child(cut)
	cut.setup(self)
	story = Story.new()
	add_child(story)
	story.setup(self)
	story.ready_up(play.story_data)
	lamps=preload("res://lamplighter.gd").new()
	add_child(lamps)
	lamps.setup(self)
	wick=preload("res://wickwatch.gd").new()
	wick.setup(self)
	skyfire=preload("res://ember_sky.gd").new()
	add_child(skyfire)
	skyfire.setup(self)
	events = Events.new()
	add_child(events)
	events.setup(self)
	roamer = load("res://roamer.gd").new()          # Claude, 2026-12-10: a lord walks the land
	add_child(roamer)
	roamer.setup(self)
	hunt = load("res://hunt.gd").new()              # Claude, 2026-12-10: hunts by tracks
	add_child(hunt)
	hunt.setup(self)
	siege = load("res://siege.gd").new()            # Claude, 2026-12-10: night sieges
	add_child(siege)
	siege.setup(self)
	music.setup(self)
	touch = Touch.new()
	add_child(touch)
	touch.setup(self)
	fireside=preload("res://fireside.gd").new()
	add_child(fireside)
	fireside.setup(self)
	_ready_done = true
	if not _film and play.city_data is Array and play.city_data.size() >= 3:   # Claude, 2026-12-10: the game was kept in a city
		enter_city(str(play.city_data[2]), true, str(play.city_data[3]) if play.city_data.size() > 3 else "solmere")
	if _film:
		_film_setup()
	elif touch.active:
		_say("Left thumb: walk (push far to run)   Right thumb: Attack (hold for heavy), Dash, skills")
	else:
		_say("WASD walk   Shift run   Space dash   J / click attack   H potion   I bag   P hero   M map   F1 help")


## Claude, 2026-12-07: closing the window keeps the game too
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and play != null:
		play.save_game()


func _img(name: String) -> Image:
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(DIR + name)) != OK:
		var raw := FileAccess.get_file_as_bytes(DIR + name)
		if raw.is_empty() or img.load_png_from_buffer(raw) != OK:
			push_error("Emberdeep: missing " + name)
			return null
	return img


func _tex(name: String, mip := false) -> Texture2D:
	var img := _img(name)
	if img == null:
		img = Image.create(1, 1, false, Image.FORMAT_L8)
	if mip:
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _world_sprite(mat: ShaderMaterial, z: int) -> Sprite2D:
	var one := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	one.fill(Color.WHITE)
	var spr := Sprite2D.new()
	spr.texture = ImageTexture.create_from_image(one)
	spr.centered = false
	spr.scale = size_tiles * T
	spr.material = mat
	spr.z_index = z
	return spr


func _shader(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _overlay() -> void:
	var m := _shader(OVERLAY_SHADER)
	m.set_shader_parameter("lava_mask", _tex("lava.png"))
	m.set_shader_parameter("ice_mask", _tex("ice.png"))
	m.set_shader_parameter("lava_tex", _tex("tex_lava.png"))
	m.set_shader_parameter("ice_tex", _tex("tex_ice.png"))
	m.set_shader_parameter("wob", _tex("wobble.png"))
	m.set_shader_parameter("size_tiles", size_tiles)
	m.set_shader_parameter("tile_px", T)
	m.set_shader_parameter("tex_tiles", 4.0)
	world.add_child(_world_sprite(m, -9))


func _darkness() -> void:
	_dark_mat = _shader(DARK_SHADER)
	_dark_mat.set_shader_parameter("gloam", _tex("gloam.png"))
	_dark_mat.set_shader_parameter("glow", _tex("lava_glow.png"))
	_dark_mat.set_shader_parameter("size_tiles", size_tiles)
	_dark_mat.set_shader_parameter("tile_px", T)
	add_child(_world_sprite(_dark_mat, 40))


## every settlement, beacon and lighthouse lights its ground; dungeons and crypts glow in their own colours
func _make_lights() -> void:
	var warm := Color(1.0, 0.78, 0.48)
	for p in ed.get("places", []):
		var pos := Vector2(float(p["x"]), float(p["y"])) * T
		var r := float(p.get("radius", 4)) * T
		match str(p["kind"]):
			"city", "town", "port":
				_lights.append([pos, r * 1.25, warm, 1.0, 0.04])
			"village", "homestead":
				_lights.append([pos, maxf(r, 6.0 * T), warm, 0.9, 0.06])
			"castle":
				_lights.append([pos, 7.0 * T, Color(1.0, 0.7, 0.45), 0.9, 0.05])
			"beacon":
				_lights.append([pos, 6.0 * T, Color(1.0, 0.55, 0.22), 1.0, 0.12])
			"lighthouse":
				_lights.append([pos, 11.0 * T, Color(1.0, 0.92, 0.7), 1.0, -1.0])
			"dungeon", "crypt":                      # Claude, 2026-12-07: a dread one glows blood-red
				if Dungeon.DREAD.has(str(p["name"])):
					_lights.append([pos, 5.0 * T, Color(1.0, 0.22, 0.18), 0.95, 0.12])
				elif str(p["kind"]) == "dungeon":
					_lights.append([pos, 4.0 * T, Color(0.72, 0.4, 1.0), 0.85, 0.08])
				else:
					_lights.append([pos, 4.0 * T, Color(0.55, 1.0, 0.7), 0.8, 0.08])
			"shrine":
				_lights.append([pos, 3.5 * T, Color(0.45, 1.0, 0.95), 0.9, 0.05])
			"lair":
				_lights.append([pos, 3.0 * T, Color(1.0, 0.25, 0.2), 0.7, 0.1])
			"landmark":
				_lights.append([pos, 3.5 * T, Color(0.9, 0.85, 1.0), 0.6, 0.03])


func _spawn_party() -> void:
	var start: Dictionary = world.place("start")
	var pos := Vector2(start["x"], start["y"]) if not start.is_empty() else size_tiles * T * 0.5
	var ft: Vector2i = world._free_tile(Vector2i(int(pos.x / T), int(pos.y / T)))
	if ft.x >= 0:
		pos = (Vector2(ft) + Vector2(0.5, 0.5)) * T
	hero = Hero.new()
	hero.world = world
	hero.tile = T
	hero.ice_img = _img("ice.png")
	if hero.ice_img != null:
		hero.ice_img.convert(Image.FORMAT_L8)
	hero.collision_layer = 2
	hero.collision_mask = 1
	hero.position = pos
	world._entities.add_child(hero)
	for k in [["pip", -1.0], ["ione", 1.0]]:
		var f = Follower.new()
		f.sprite_name = k[0]
		f.side = k[1]
		f.hero = hero
		f.world = world
		f.collision_layer = 4
		f.collision_mask = 1
		f.position = pos + Vector2(k[1] * 30.0, 30.0)
		world._entities.add_child(f)
		if k[0] == "pip":
			pip = f
		else:
			ione = f
	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
	cam.position = pos
	add_child(cam)
	cam.make_current()
	combat = Combat.new()
	combat.hero = hero
	combat.cam = cam
	add_child(combat)
	combat.hero_fell.connect(_on_fell)
	combat.leveled.connect(func(l): _say("Level %d - fully mended, %d stat points to spend (%s)" % [l, combat.points,
		"Stats" if touch != null and touch.active else "P"]))
	hero.combat = combat
	pip.combat = combat
	ione.combat = combat


func _make_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_labels = Control.new()
	_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_labels.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_labels)
	_edge = Control.new()
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.draw.connect(_draw_edge)
	layer.add_child(_edge)
	minimap = Minimap.new()
	minimap.size = Vector2(230, 230)
	layer.add_child(minimap)
	minimap.setup(world, hero)
	minimap.place_found.connect(func(p): _say("Found: " + str(p["name"])))
	_bars = Control.new()
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.draw.connect(_draw_bars)
	layer.add_child(_bars)
	_hud = _label(16, Color(0.95, 0.9, 0.8))
	_hud.position = Vector2(16, 12)
	layer.add_child(_hud)
	_note = _label(20, Color(1.0, 0.92, 0.75))
	layer.add_child(_note)
	_hint = _label(20, Color(1.0, 0.86, 0.55))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_hint)
	_banner = _label(44, Color(0.96, 0.86, 0.66))
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	layer.add_child(_banner)
	_banner_sub = _label(18, Color(0.85, 0.82, 0.78))
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.modulate.a = 0.0
	layer.add_child(_banner_sub)


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03))
	l.add_theme_constant_override("outline_size", maxi(4, size / 4))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _say(t: String) -> void:
	_note.text = t
	_note_until = Time.get_ticks_msec() / 1000.0 + 5.0


# ------------------------------------------------------------------------------------------------ every frame
func _unhandled_input(e: InputEvent) -> void:
	if not _ready_done or _film:
		return
	if _fallen > 0.0:
		return
	var virtual_mouse:bool=(e is InputEventMouseButton or e is InputEventMouseMotion) and e.device == InputEvent.DEVICE_ID_EMULATION
	# A menu owns its controls. On the claimed plot B / Back reaches the builder before the bag.
	if not virtual_mouse and base!=null and play!=null and not indoors() and not play.menu_open() and not play.fish.active:
		if (base.builder.active or base.builder.can_build_here()) and base.builder.handle_input(e):
			return
	if play!=null and play.handle_input(e):
		return
	if virtual_mouse: return
	if _in_city and _city_id == "bell" and _room == null:
		if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_X and city_use():
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and city_use():
			return
		if e is InputEventKey and e.pressed and _big_map and e.keycode == KEY_ESCAPE:
			_big_map = false
			return
	if e is InputEventMouseMotion:
		_mouse_t = _now()
	elif e is InputEventMouseButton:
		_mouse_t = _now()
		if e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			if _room != null:
				_use()
			else:
				hero.want_attack(_mouse_aim())
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			if e.pressed:
				hero.heavy_down(_mouse_aim())
			else:
				hero.heavy_up(_mouse_aim())
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(-1)
	elif e is InputEventKey and e.keycode == KEY_K and not e.echo:
		if e.pressed:
			hero.heavy_down(_key_aim())
		else:
			hero.heavy_up(_key_aim())
	elif e is InputEventKey and e.pressed and not e.echo and _room != null and e.keycode in [KEY_E, KEY_J, KEY_ENTER, KEY_Q, KEY_R, KEY_F, KEY_C]:
		if e.keycode in [KEY_E, KEY_J, KEY_ENTER]:      # indoors: E (or attack) uses what is at hand; no fighting
			_use()
	elif e is InputEventJoypadButton and e.pressed and _room != null and e.button_index in [JOY_BUTTON_X, JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_STICK]:
		if e.button_index == JOY_BUTTON_X:
			_use()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE:
				hero.want_dash()
			KEY_J:
				hero.want_attack(_key_aim())
			KEY_Q:                                 # Claude, 2026-12-10: the calling's bar - Q E R F and the ultimate on C
				_slot(0, _key_aim())
			KEY_E:                                 # Claude, 2026-12-07: E talks to someone close by, else the skill there
				if city_use():                         # Claude, 2026-12-10: Solmere's people and things in the street
					pass
				elif people == null or not people.talk_near():
					_slot(1, _key_aim())
			KEY_R:
				_slot(2, _key_aim())
			KEY_F:
				_slot(3, _key_aim())
			KEY_C:
				_slot(4, _key_aim())
			KEY_G:                                 # Claude, 2026-12-10: guard; at the last moment it is a parry
				hero.want_guard(_key_aim())
			KEY_X:                                 # Claude, 2026-12-10: into the saddle, or down from it
				if mounts != null:
					mounts.toggle()
			KEY_EQUAL, KEY_KP_ADD:
				_zoom(1)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_zoom(-1)
			KEY_M:
				_big_map = not _big_map
			KEY_L:
				lamps.use_lantern()
			KEY_F4:                                # Claude, 2026-12-07: T is travel now (play.gd)
				pass_time_to(fposmod(day_t + 0.125, 1.0))
			KEY_F3:
				_show_info = not _show_info
			KEY_ESCAPE:
				play.save_game()
				get_tree().quit()
	elif e is InputEventJoypadButton:
		if e.button_index == JOY_BUTTON_Y:
			if e.pressed:
				hero.heavy_down(_pad_aim())
			else:
				hero.heavy_up(_pad_aim())
		elif e.pressed:
			match e.button_index:
				JOY_BUTTON_A:
					hero.want_dash()
				JOY_BUTTON_X:
					hero.want_attack(_pad_aim())
				JOY_BUTTON_B:
					_slot(2, _pad_aim())
				JOY_BUTTON_LEFT_SHOULDER:
					_slot(0, _pad_aim())
				JOY_BUTTON_LEFT_STICK:                 # Claude, 2026-12-10: guard / parry (RB is run)
					hero.want_guard(_pad_aim())
				JOY_BUTTON_RIGHT_STICK:
					_slot(4, _pad_aim())
	elif e is InputEventJoypadMotion and (e.axis == JOY_AXIS_TRIGGER_LEFT or e.axis == JOY_AXIS_TRIGGER_RIGHT):
		var i := 0 if e.axis == JOY_AXIS_TRIGGER_LEFT else 1
		var down: bool = e.axis_value > 0.5
		if down and not _trig[i] and i==0 and Input.is_joy_button_pressed(e.device,JOY_BUTTON_RIGHT_SHOULDER):
			_trig[i]=true
			lamps.toggle()
			return
		if down and not _trig[i] and _room == null:
			if i==0 and not combat.in_fight() and lamps.kindling():
				_trig[i]=true
				return
			_slot(1 if i == 0 else 3, _pad_aim())
		_trig[i] = down


## Claude, 2026-12-10: the skill on place i of the bar (0..3 = Q E R F, 4 = the ultimate on C)
func _slot(i: int, aim: Vector2) -> void:
	hero.want_skill(str(play.calling.bar()[i]), aim)


## where the player aims this frame, for a skill that is held and turned (a beam, a barrage)
func _aim_now() -> Vector2:
	if touch != null and touch.active:
		return touch._aim()
	if _now() - _mouse_t < 2.5:
		return _mouse_aim()
	return Vector2.ZERO


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## aim toward the mouse from the hero's chest
func _mouse_aim() -> Vector2:
	return (get_global_mouse_position() - hero.global_position - Vector2(0, -24)).normalized()


## keys aim at the mouse while it is in use, otherwise where the hero faces (with the pull toward a foe)
func _key_aim() -> Vector2:
	return _mouse_aim() if _now() - _mouse_t < 2.5 else Vector2.ZERO


func _pad_aim() -> Vector2:
	var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	return rs.normalized() if rs.length() > 0.35 else Vector2.ZERO


func _zoom(d: int) -> void:
	zoom_i = clampi(zoom_i + d, 0, ZOOMS.size() - 1)
	cam.zoom = Vector2.ONE * ZOOMS[zoom_i]


func _physics_process(_delta: float) -> void:
	if not _ready_done or _film:
		return
	var v := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_physical_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		v.y += 1.0
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if stick.length() > 0.18:                       # a round dead zone, then the push rescaled from there
		v += stick.normalized() * inverse_lerp(0.18, 1.0, minf(stick.length(), 1.0))
	var run := Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)
	if touch != null:                               # Claude, 2026-12-07: the phone's stick
		v += touch.move_vec
		run = run or touch.run
	if _fallen > 0.0 or (play != null and play.menu_open()):
		v = Vector2.ZERO
	_push_up = v.y < -0.5
	_running = run and v.length() > 0.2
	hero.set_move_input(v.limit_length(1.0), run)


func _process(delta: float) -> void:
	if not _ready_done:
		return
	if _film:
		_film_step(delta)
	if cut != null and cut.playing:                 # Claude, 2026-12-07: a story scene is on: the world waits
		return
	if fireside.check(): return
	if story != null:
		story.update(delta)
		if cut.playing: return
	lamps.tick(delta)
	wick.tick(delta)
	skyfire.tick(delta)
	var t0 := day_t
	day_t = fposmod(day_t + delta / DAY_LEN, 1.0)
	if day_t < t0:                                  # Claude, 2026-12-07: midnight, a new day
		day_n += 1
	if _room != null:                               # Claude, 2026-12-06: inside a building, the world waits
		_inside_step(delta)
		_update_hud()
		return
	if _dun != null:                                # Claude, 2026-12-07: down in a dungeon, the world waits too
		_dungeon_step(delta)
		_update_hud()
		return
	if _in_city:                                    # Claude, 2026-12-10: in Solmere's streets
		_city_step(delta)
		_update_hud()
		return
	if not _film and _cross_rift(): return
	cam.position = hero.global_position + hero.velocity * 0.12
	cam.position = _boss_frame(cam.position)
	if not _film:
		_boss_camera(delta)
	if _fallen > 0.0:
		_fallen -= delta
		if _fallen <= 0.0:
			_rise()
	_update_light(delta)
	_check_doors(delta)
	_update_region(delta)
	_update_critters(delta)
	if people != null:                              # Claude, 2026-12-07: the towns' people and their watch
		people.update(delta)
	_update_see_through(delta)
	_update_air(delta)
	_update_edge(delta)
	_update_labels()
	_update_hud()


func _sky() -> Array:
	# [time, colour, night]
	var keys := [[0.0, Color(0.30, 0.33, 0.52), 1.0], [0.22, Color(0.34, 0.36, 0.55), 0.95], [0.28, Color(0.92, 0.68, 0.62), 0.35],
		[0.36, Color(0.90, 0.88, 0.88), 0.0], [0.64, Color(0.93, 0.88, 0.80), 0.0], [0.72, Color(0.98, 0.62, 0.48), 0.35],
		[0.80, Color(0.42, 0.40, 0.62), 0.85], [1.0, Color(0.30, 0.33, 0.52), 1.0]]
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if day_t >= a[0] and day_t <= b[0]:
			var u: float = (day_t - a[0]) / maxf(0.0001, b[0] - a[0])
			var col:Color=a[1].lerp(b[1],u)
			var night:=lerpf(a[2],b[2],u)
			return [skyfire.tint(col,night) if skyfire!=null else col,night]
	return [Color.WHITE, 0.0]


func _update_light(delta: float) -> void:
	var sky := _sky()
	var amb: Color = sky[0]
	amb=amb.darkened(.22*lamps.dim)
	_dark_mat.set_shader_parameter("ambient", Vector3(amb.r, amb.g, amb.b))
	_dark_mat.set_shader_parameter("night", sky[1])
	_light_t -= delta
	if _light_t > 0.0:
		return
	_light_t = 0.1
	var c: Vector2 = cam.global_position
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var reach := view.length() * 0.75 + 12.0 * T
	var near: Array = []
	for L in _lights:
		var d: float = c.distance_to(L[0])
		if d < reach + L[1]:
			near.append([d, L])
	if lamps.current!="" and lamps.lit(lamps.current):
		for torch in lamps.torches.get(lamps.current,[]):
			var fp:Vector2=torch.global_position-Vector2(0,38)
			near.append([c.distance_to(fp),[fp,172.,Color("ffad51"),1.4,.12,null,lamps.current]])
	if sky[1] > 0.05 or _gloam_here() > 0.3:      # lit windows near the camera, only once it is dark
		var c0 := Vector2i(floori(c.x / SEE_CELL), floori(c.y / SEE_CELL))
		var rc := int(ceil(reach / SEE_CELL))
		for dy in range(-rc, rc + 1):
			for dx in range(-rc, rc + 1):
				var bl = _blights.get(c0 + Vector2i(dx, dy))
				if bl == null:
					continue
				for L in bl:
					if is_instance_valid(L[5]):
						var d: float = c.distance_to(L[0])
						if d < reach:
							near.append([d, L])
	near.sort_custom(func(x, y): return x[0] < y[0])
	var pos := PackedColorArray()                 # vec4 uniform arrays take colours: x, y, radius, strength
	var cols := PackedColorArray()
	var now := Time.get_ticks_msec() / 1000.0
	if hero.lantern:
		var hp: Vector2 = hero.global_position + Vector2(0, -20)
		pos.append(Color(hp.x, hp.y, 190.0 + lamps.count*9.0 + (40.0 if lumen != null and lumen.flags.has("glowjar") else 0.0) + 6.0 * sin(now * 5.3), 0.95))   # Claude, 2026-12-11: the Mosswardens' glow-jar
		cols.append(Color(1.0, 0.83, 0.56, 1.0))
	if pets != null:                               # Claude, 2026-12-10: Glim the lantern moth lights the way
		var pg: Array = pets.glow()
		if not pg.is_empty():
			pos.append(Color(pg[0].x, pg[0].y, pg[1], pg[3]))
			cols.append(pg[2])
	if mounts != null:                             # Claude, 2026-12-10: the shell beetle's glow
		var mg: Array = mounts.glow()
		if not mg.is_empty():
			pos.append(Color(mg[0].x, mg[0].y, mg[1], mg[3]))
			cols.append(mg[2])
	if _dragon != null and is_instance_valid(_dragon) and not _dragon.dead:   # Claude, 2026-12-06: her own cold
		var dp: Vector2 = _dragon.position - Vector2(0, _dragon.body_h * 0.5)  # glow, so she reads at night
		pos.append(Color(dp.x, dp.y, 230.0 + 10.0 * sin(now * 1.7), 0.75))
		cols.append(Color(0.55, 0.8, 1.0, 1.0))
	for item in near:
		if pos.size() >= MAX_LIGHTS:
			break
		var L: Array = item[1]
		if L.size()<7:
			var owner:String=lamps.district(L[0])
			if L.size()==5: L.append(null)
			L.append(owner)
		var s:float=L[3]*lamps.warmth(L[6],L[0])
		if lamps.ending=="hearths" and L[6]!="": s*=1.35
		var fl: float = L[4]
		if fl > 0.0:
			s *= 1.0 - fl + fl * sin(now * 7.0 + L[0].x * 0.013 + L[0].y * 0.007) * 0.5 + fl * 0.5
		elif fl < 0.0:
			s *= 0.75 + 0.25 * sin(now * 1.6)             # a lighthouse's slow sweep
		var col: Color = L[2]
		pos.append(Color(L[0].x, L[0].y, L[1]*(1.26 if lamps.ending=="hearths" and L[6]!="" else 1.), s))
		cols.append(col)
	_dark_mat.set_shader_parameter("nlights", pos.size())
	_dark_mat.set_shader_parameter("lights", pos)
	_dark_mat.set_shader_parameter("lcols", cols)


func _region_at(p: Vector2) -> int:
	if region_img == null:
		return -1
	var x := clampi(int(p.x / T), 0, region_img.get_width() - 1)
	var y := clampi(int(p.y / T), 0, region_img.get_height() - 1)
	return int(round(region_img.get_pixel(x, y).r * 255.0))


func _update_region(delta: float) -> void:
	_region_t -= delta
	var a := _banner.modulate.a
	if _region_t > 4.5:
		a = minf(1.0, a + delta * 1.5)
	elif _region_t > 0.0:
		a = maxf(0.0, a - delta * 0.6)
	else:
		a = 0.0
	_banner.modulate.a = a
	_banner_sub.modulate.a = a
	var vp := get_viewport().get_visible_rect().size
	_banner.position = Vector2(0, vp.y * 0.16)
	_banner.size = Vector2(vp.x, 60)
	_banner_sub.position = Vector2(0, vp.y * 0.16 + 58)
	_banner_sub.size = Vector2(vp.x, 30)
	var r := _region_at(hero.global_position)
	if r != _region and r > 0:
		_region = r
		for reg in ed.get("regions", []):
			if int(reg["id"]) == r:
				_banner.text = str(reg["name"]).to_upper()
				var lv: Array = reg["levels"]
				_banner_sub.text = "Levels %d - %d   ·   %s" % [int(lv[0]), int(lv[1]), str(reg["about"])]
				if int(lv[0])>1 and combat.level<int(lv[0])-1:
					_banner_sub.text="Danger   ·   Level %d recommended   ·   Train with bounties or clear nearby lairs"%int(lv[0])
				_region_t = 7.0


## Claude, 2026-12-07: which monster lives at a spawn spot - by region, and by night the night's kin come out
## (vampires, werewolves, ghouls, zombies, banshees); werewolves and liches are rare (one spot in four / six)
func _kind_for(region: int, pick: int, night := false) -> String:
	var table := {1: ["rat", "wolf", "bat"], 2: ["spider", "ghoul", "shade"], 3: ["skel", "rat", "gargoyle"], 4: ["wolf", "knight", "gargoyle"],
		5: ["cultist", "skel", "spider"], 6: ["wolf", "spider", "ratking"], 7: ["knight", "skel", "gargoyle"], 8: ["cultist", "shade", "warden"],
		9: ["bat", "gargoyle", "knight"], 10: ["skel", "shade", "bat"]}
	var nights := {1: ["wolf", "zombie", "bat"], 2: ["ghoul", "banshee", "zombie"], 3: ["skel", "banshee", "ghoul"], 4: ["werewolf", "wolf", "gargoyle"],
		5: ["cultist", "ghoul", "zombie"], 6: ["werewolf", "wolf", "spider"], 7: ["vampire", "zombie", "banshee"], 8: ["cultist", "shade", "lich"],
		9: ["banshee", "gargoyle", "vampire"], 10: ["banshee", "ghoul", "zombie"]}
	var row: Array = (nights if night else table).get(region, ["rat"])
	if region == 8 and pick % 50 != 0:
		row = ["cultist", "shade"] if not night or pick % 7 != 0 else ["lich"]
	var k: String = row[pick % row.size()]
	var rare := (pick / 3) % 6
	if pick >= 6 and (pick / 2) % (10 if region == 1 else 5) == 3:   # Claude, 2026-12-10: one spot in five holds a foe with a job
		return special_for(region, pick / 10)
	if k == "werewolf" and rare % 4 != 0:
		k = "wolf"
	if k == "lich" and rare != 0:
		k = "zombie"
	return k


## Claude, 2026-12-10: the foes with a job of their own (critter.gd), by land: shieldbearers and archers among the
## dead, sappers and menders among the cults, dire wolves and broodmothers in the wilds
const SPECIALS := {1: ["bowman", "charger"], 2: ["brood", "mender", "sapper"], 3: ["bowman", "bulwark"], 4: ["charger", "bulwark", "bowman"],
	5: ["sapper", "mender", "bulwark"], 6: ["charger", "brood", "bowman"], 7: ["bulwark", "bowman", "sapper"], 8: ["caller", "mender", "sapper"],
	9: ["charger", "bowman", "bulwark"], 10: ["caller", "bulwark", "bowman"]}
const MARKS := ["Swift", "Hulking", "Vampiric", "Frenzied", "Ironclad", "Splitting"]


func special_for(region: int, n: int) -> String:
	var row: Array = SPECIALS.get(region, ["bowman"])
	return row[absi(n) % row.size()]


## a marked foe outdoors: an elite of its kind, with an affix (two in the far lands), a name and better spoils
func mark_elite(cr, n: int) -> void:
	if cr == null or cr.boss or cr.elite:
		return
	cr.elite = true
	cr.hp_max = roundf(cr.hp_max * 2.6)
	cr.hp = cr.hp_max
	cr.dmg *= 1.2
	var got := PackedStringArray()
	var pool: Array = MARKS.duplicate()
	for k in (2 if cr.level >= 20 else 1):
		var a: String = pool[absi(n + k * 3) % pool.size()]
		pool.erase(a)
		cr.add_affix(a)
		got.append(a)
	cr.display_name = " ".join(got) + " " + cr.display_name
	cr.set_meta("marked", true)


func is_night() -> bool:
	var h := day_t * 24.0
	return h >= 20.5 or h < 5.5


func is_elite_kind(k: String) -> bool:
	return str(Critter.KINDS.get(k, {}).get("rank", "")) != ""


## Claude, 2026-12-07: for critter.gd outdoors (a lich, a Summoner or a Splitting elite): the dead answer its call
func summon(at: Vector2, n: int, lv: int, kind_s := "") -> Array:
	var out: Array = []
	for k in n:
		var a := TAU * float(k) / float(maxi(1, n)) + randf()
		var p := at + Vector2(cos(a), sin(a) * 0.7) * (56.0 if kind_s == "" else 26.0)
		if world.is_blocked(p):
			p = at
		var cr = _spawn_enemy(kind_s if kind_s != "" else ("zombie" if k % 2 == 0 else "skel"), p, lv)   # Claude, 2026-12-10: or a brood's young
		cr.engage()
		combat.bloom(cr.global_position + Vector2(0, -20), 40.0, Color(0.8, 0.3, 1.0), 0.4)
		_critters["s%d" % cr.get_instance_id()] = cr
		out.append(cr)
	return out


const FRONTIER := {
	2:["lanternmoth","saltspine"],3:["saltspine","lanternmoth"],
	4:["kilnhorn","saltspine"],5:["kilnhorn","crownwraith"],
	6:["lanternmoth","kilnhorn"],7:["crownwraith","kilnhorn"],
	8:["crownwraith","kilnhorn"],9:["lanternmoth","crownwraith"],
	10:["saltspine","crownwraith"]}

func frontier_kind(region:int, night:bool)->String:
	return FRONTIER[region][int(night)] if FRONTIER.has(region) else ""

func train_foe(cr,region:int):
	if cr.boss or not FRONTIER.has(region): return
	cr.frontier_level=play._region_level(region)
	# Strength comes from the local threat, never the hero's current stats.
	# Outside Cinderfall, veterans face stronger packs with shorter recovery.
	var rank:=clampf((float(cr.level)-8.)/42.,0.,1.)
	cr.hp_max=ceilf(cr.hp_max*(1.+.72*rank))
	cr.hp=cr.hp_max
	cr.dmg*=1.+1.25*rank
	if cr.K.has("cd"):
		cr.K=cr.K.duplicate()
		cr.K.cd*=1.-.16*rank

func _update_critters(delta: float) -> void:
	_spawn_t -= delta
	if _spawn_t > 0.0:
		return
	_spawn_t = 0.5
	_update_dragon()
	_update_lords()
	var c: Vector2 = cam.global_position
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var keep := Rect2(c - view, view * 2.0)
	for key in _critters.keys():
		var n = _critters[key]
		if not is_instance_valid(n):                  # it died: its spot stays empty for a while
			_critters.erase(key)
			_dead_until[key] = _now() + 90.0
			continue
		if n.dead:
			continue
		if not keep.has_point(n.position) and n.state in ["wander", "return"]:
			n.queue_free()
			_critters.erase(key)
		elif n.state == "wander" and bool(n.get_meta("night", false)) != is_night() and not n.has_meta("pack_of") \
				and not Rect2(c - view * 0.55, view * 1.1).has_point(n.position):
			n.queue_free()                            # Claude, 2026-12-07: dusk or dawn: the spot's dweller changes
			_critters.erase(key)
	if cam.zoom.x < 0.9:
		return
	var area := Rect2(c - view * 0.8, view * 1.6)
	for sp in world.spawns_in(area):
		if _critters.size() >= MAX_CRITTERS:
			break
		var key := "%d,%d" % [int(sp[0]), int(sp[1])]
		if _critters.has(key) or float(_dead_until.get(key, 0.0)) > _now():
			continue
		var pos := Vector2(sp[0], sp[1])
		if pos.distance_to(hero.global_position) < 200.0 or world.is_blocked(pos):
			continue
		var nt := is_night()
		var reg:=_region_at(pos)
		var kk := _kind_for(reg, int(sp[4]) if sp.size() > 4 else 0, nt)
		# Key to the actual spot, even on maps that only use three pick values.
		var roll:=posmod(hash(Vector2i(pos)),12)
		var local_kind:=frontier_kind(reg,nt)
		var ordinary:bool=not is_elite_kind(kk) and not Critter.KINDS[kk].has("look")
		if ordinary and local_kind!="" and roll<3: kk=local_kind
		var lv0 := int(sp[2]) if sp.size() > 2 else 1
		if local_kind!="": lv0=maxi(lv0,play._region_level(reg))
		var hunt:=Abyss.hunt(pos,day_n,int(combat.level)) if ordinary and reg>1 and lv0>=8 else -1
		if hunt>=0:
			kk=Abyss.Mark.HOST[hunt]
			lv0=maxi(lv0,int(combat.level))+3
		_critters[key] = _spawn_enemy(kk, pos, lv0)
		train_foe(_critters[key],reg)
		# Occasional mixed patrols. Keep both members on land and out of immediate striking range.
		if ordinary and roll==3 and not _critters.has(key+"#scout") and local_kind!="" and not Critter.KINDS[kk].get("pack",false) and _critters.size()<MAX_CRITTERS:
			var flank:=pos+Vector2(64,-48)
			if flank.distance_to(hero.global_position)>200 and _region_at(flank)==reg and not world.is_blocked(flank) and world.water_at(flank)==0 and world.level_at(pos)==world.level_at(flank):
				var scout=_spawn_enemy(local_kind,flank,lv0)
				scout.set_meta("night",nt)
				scout.set_meta("pack_of",key)
				train_foe(scout,reg)
				_critters[key+"#scout"]=scout
		_critters[key].set_meta("night", nt)
		var pk := int(sp[4]) if sp.size() > 4 else 0
		if hunt>=0:
			Abyss.Mark.mark(_critters[key],hunt,true)
		elif pk >= 6 and (pk / 4 + day_n) % (29 if _region_at(pos) == 1 else 13) == 5:
			mark_elite(_critters[key], pk + day_n)       # Claude, 2026-12-10: a marked one; they move with the days
		if Critter.KINDS.get(kk, {}).get("pack", false):   # Claude, 2026-12-07: wolves run in threes
			for j in 2:
				var pp := pos + Vector2(randf_range(-50, 50), randf_range(-36, 36))
				if not world.is_blocked(pp):
					var w = _spawn_enemy(kk, pp, lv0)
					w.set_meta("night", nt)
					w.set_meta("pack_of", key)
					train_foe(w,reg)
					_critters[key + "#%d" % j] = w


# ------------------------------------------------------------------------------------------------ the dragons
## Hoarwing sleeps on her nest in front of Rimecrown Keep; she is there whenever the hero comes within 45 tiles
func _update_dragon() -> void:
	if _dragon != null and not is_instance_valid(_dragon):
		_dragon = null
		if _dragon_done == "":
			_dragon_done = "slain"
	if _dragon_done != "" or _film:
		return
	var p: Dictionary = world.place("Rimecrown Keep")
	if p.is_empty():
		return
	var at := Vector2(p["x"], p["y"])
	var near: bool = hero.global_position.distance_to(at) < 45.0 * T
	if near and _dragon == null:
		_dragon = _spawn_dragon(_nest_at(at))
	elif not near and _dragon != null and _dragon.state in ["sleep", "return"]:
		_dragon.queue_free()
		_dragon = null


func _nest_at(keep: Vector2) -> Vector2:
	# The gate is walkable under its arch, but would hide the dragon.
	# Look for an open apron beyond the towers with room to circle her.
	var gate := Vector2i(keep / T)
	var best := gate + Vector2i(0, 17)
	var score := -1000
	for y in range(15, 22):
		# The big tree immediately west of the road can cover her left wing.
		for x in [2, 3, 1, 0, 4, -2, 6]:
			var tile := gate + Vector2i(x, y)
			if world._free_tile(tile) != tile: continue
			var clear := 0
			for dy in range(-3, 5):
				for dx in range(-4, 5):
					if not world._solid(tile.x + dx, tile.y + dy): clear += 1
			var weight := clear - absi(x - 2)*4 - (y - 15)*3
			if weight > score:
				best = tile
				score = weight
			if score == 72: break
		if score == 72: break
	return (Vector2(best) + Vector2(0.5, 0.5)) * T


func _spawn_dragon(at: Vector2):
	var d = Dragon.new()
	d.world = world
	d.hero = hero
	d.combat = combat
	d.level = 22
	d.nest = at
	d.position = at
	world._entities.add_child(d)
	d.setup()
	d.yielded.connect(func(_x):
		_dragon_done = "spared"
		_say("Hoarwing yields. A Dragon Egg is yours - hatch it at the Homestead."))
	return d


## Claude, 2026-12-06: near a dragon the view is framed between the hero and her body, so both stay on screen
func _boss_frame(at: Vector2) -> Vector2:
	if _dragon == null or not is_instance_valid(_dragon) or _dragon.dead:
		return at
	var mid: Vector2 = _dragon.position - Vector2(0, _dragon.body_h * 0.55)
	var d: float = hero.global_position.distance_to(_dragon.position)
	var w: float = clampf((18.0 * T - d) / (6.0 * T), 0.0, 1.0) * 0.45
	return at.lerp(mid, w)


## the boss camera: a dragon fight pulls the view out to 1.4 (never past it), and lets go after
func _boss_camera(delta: float) -> void:
	var fight: bool = _dragon != null and is_instance_valid(_dragon) and not _dragon.dead \
		and not (_dragon.state in ["sleep", "return"])
	if fight and not _big_map:
		_zoom_hold = true
		var tz: float = minf(ZOOMS[zoom_i], 1.4)
		cam.zoom = cam.zoom.lerp(Vector2.ONE * tz, minf(1.0, delta * 2.5))
	elif _zoom_hold:
		cam.zoom = cam.zoom.lerp(Vector2.ONE * ZOOMS[zoom_i], minf(1.0, delta * 2.5))
		if absf(cam.zoom.x - ZOOMS[zoom_i]) < 0.01:
			cam.zoom = Vector2.ONE * ZOOMS[zoom_i]
			_zoom_hold = false


func _spawn_enemy(kind: String, pos: Vector2, lv: int, skin := "") -> Node2D:
	var cr = Boss.new() if Boss.DUELS.has(skin) or kind=="warden" else Critter.new()
	cr.world = world
	cr.hero = hero
	cr.combat = combat
	cr.kind = kind
	cr.skin = skin                                  # Claude, 2026-12-07: a named foe's own picture
	cr.level = maxi(1, lv)
	cr.home = pos
	cr.position = pos
	cr.host = self                                  # Claude, 2026-12-07: answers its summon() outdoors
	world._entities.add_child(cr)
	cr.setup(_sheet, _meta)
	if cr is Boss:
		# The story sets the duel multipliers just after spawning.
		var base_hp:float=cr.hp_max
		var base_damage:float=cr.dmg
		cr.crown(Boss.DUELS.get(skin,Boss.DEEP.Emberdeep))
		cr.hp_max=base_hp
		cr.hp=base_hp
		cr.dmg=base_damage
	return cr


## Claude, 2026-12-10: each land has a lord, who keeps the last of its lairs. It comes out when you come near, goes back
## in (healed) when you leave, and once slain stays slain (play.gd keeps the list).
func _update_lords(filming := false) -> void:
	if (_film and not filming) or indoors() or play == null:
		return
	if _lord_at.is_empty():
		for p in play._places:
			if p[1] == "lair" and (not _lord_at.has(int(p[4])) or str(p[0]) > str(_lord_at[int(p[4])][0])):
				_lord_at[int(p[4])] = p
	var hp: Vector2 = hero.global_position
	for r in _lord_at:
		if not Boss.LORDS.has(r) or play.lords.has(str(r)):
			continue
		var at: Vector2 = _lord_at[r][2]
		var d := hp.distance_to(at)
		var node = _lords.get(r)
		if node != null and not is_instance_valid(node):
			_lords.erase(r)
			node = null
		if node == null and d < 1000.0:
			var ft: Vector2i = world._free_tile(Vector2i(int(at.x / T), int(at.y / T)))
			node = _spawn_lord(Boss.LORDS[r], (Vector2(ft) + Vector2(0.5, 0.5)) * T if ft.x >= 0 else at,
				maxi(play._region_level(r) + 3, int(combat.level)), r)
			_lords[r] = node
		elif node != null and d > 1900.0 and node.state in ["wander", "return"]:
			node.queue_free()
			_lords.erase(r)
			continue
		if node != null and d < 640.0 and not _lord_seen.has(r):
			_lord_seen[r] = true
			play._banner("DOMAIN OF " + str(node.display_name).to_upper(), "A lord of this land keeps its lair here.   Level %d" % int(node.level))
			if play.tutor != null:
				play.tutor.tip("lord")


func _spawn_lord(d: Dictionary, pos: Vector2, lv: int, region: int) -> Node2D:
	var cr = Boss.new()
	cr.world = world
	cr.hero = hero
	cr.combat = combat
	cr.kind = str(d.get("kind", "knight"))
	cr.level = maxi(1, lv)
	cr.home = pos
	cr.position = pos
	cr.host = self
	world._entities.add_child(cr)
	cr.setup(_sheet, _meta)
	cr.crown(d)
	cr.lord = true
	cr.set_meta("region", region)
	return cr


# ------------------------------------------------------------------------------------------------ falling and rising
func _on_fell() -> void:
	_fallen = 2.6
	_say("You fell. The Ember carries you to the nearest hearth...")
	combat.screen_flash(Color(0.08, 0.0, 0.02, 0.92), 2.6)
	hero.set_move_input(Vector2.ZERO)


func _rise() -> void:
	if _dun != null:                                # Claude, 2026-12-07: the Ember carries you up out of the dark
		_leave_dungeon()
	if _in_city:                                    # Claude, 2026-12-10: carried out of the Pit under the arena
		if _room != null:
			_leave()
		hero.global_position = city.global_position + city.arrive() + Vector2(0, -6.0 * T)
		pip.global_position = hero.global_position + Vector2(-30, 30)
		ione.global_position = hero.global_position + Vector2(30, 30)
		cam.reset_smoothing()
		combat.revive()
		_say("You wake on a bench in Solmere, patched up by the Dawn Choir.")
		return
	var hp: Vector2 = hero.global_position
	var best := Vector2(-1, -1)
	var bd := 1e18
	for p in ed.get("places", []):
		if not (str(p["kind"]) in ["town", "city", "port", "start"]):
			continue
		var wp := Vector2(float(p["x"]), float(p["y"])) * T
		var d := hp.distance_squared_to(wp)
		if d < bd:
			bd = d
			best = wp
	best = play.closer_rise(hp, best)               # Claude, 2026-12-07: or the nearest lit beacon
	best = base.rise_point(hp, best)                # Claude, 2026-12-07: or your Cabin
	if best.x >= 0.0:
		var ft: Vector2i = world._free_tile(Vector2i(int(best.x / T), int(best.y / T)) + Vector2i(0, 3))
		if ft.x >= 0:
			best = (Vector2(ft) + Vector2(0.5, 0.5)) * T
		hero.global_position = best
		pip.global_position = best + Vector2(-30, 30)
		ione.global_position = best + Vector2(30, 30)
		cam.reset_smoothing()
	combat.revive()
	_say("You rise again by the fire.")


# ------------------------------------------------------------------------------------------------ the fighting HUD
func _draw_bars() -> void:
	if combat == null:
		return
	var c := _bars
	var vp := get_viewport().get_visible_rect().size
	var f := ThemeDB.fallback_font
	var x := 18.0
	var y := vp.y - 112.0
	c.draw_string(f, Vector2(x, y - 8.0), "Lv %d" % combat.level, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.88, 0.6))
	c.draw_string(f, Vector2(x + 58.0, y - 8.0), "kills %d" % combat.kills, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.78, 0.8))
	_meter(c, Rect2(x, y, 290, 18), combat.hp / combat.hp_max, Color(0.85, 0.2, 0.2), "%d / %d" % [int(ceilf(combat.hp)), int(combat.hp_max)])
	y += 24.0
	_meter(c, Rect2(x, y, 290, 11), combat.ember / 100.0, Color(1.0, 0.55, 0.16), "Ember %d" % int(combat.ember))
	y += 17.0
	var full: bool = combat.sun >= 100.0
	var glow := 0.75 + 0.25 * sin(_now() * 6.0) if full else 1.0
	_meter(c, Rect2(x, y, 290, 9), combat.sun / 100.0, Color(1.0, 0.85, 0.35) * glow, "Sun - ready (C)" if full else "")
	y += 15.0
	_meter(c, Rect2(x, y, 290, 5), combat.xp_progress(), Color(0.55, 0.75, 1.0), "")
	if lamps!=null:
		var pct:int=lamps.percent()
		var ink:=Color("ff8062") if pct<=20 else Color("ffcf76")
		c.draw_texture_rect(preload("res://wick_art.gd").icon("oil"),Rect2(x,y+13,22,24),false)
		_meter(c,Rect2(x+29,y+20,105,9),lamps.oil/lamps.CAPACITY,ink,"")
		var label:="Out · hunt for oil" if pct==0 else "Oil %d%%"%pct+("" if hero.lantern else "  ·  Off")
		c.draw_string(f,Vector2(x+144,y+31),label,HORIZONTAL_ALIGNMENT_LEFT,-1,17,ink)
	# skills, bottom middle (on a phone the touch buttons show them instead)
	var cl = play.calling                        # Claude, 2026-12-10: the calling's bar
	var bar: Array = cl.bar()
	var n: int = bar.size() if touch == null or not touch.active else 0
	var sz := 58.0
	var gap := 10.0
	var sx := (vp.x - (sz * n + gap * (n - 1))) * 0.5
	var sy := vp.y - sz - 16.0
	for i in n:
		var id: String = bar[i]
		var r := Rect2(sx + i * (sz + gap), sy, sz, sz)
		var ult := i == 4
		var lit: bool = id != "" and combat.can_use(id)
		c.draw_rect(r, Color(0.07, 0.05, 0.07, 0.82))
		cl.icon(c, id, r.get_center(), lit)
		var cd: float = cl.cd_left(id) if id != "" else 0.0
		if cd > 0.0:
			_pie(c, r.get_center(), sz * 0.72, cd / cl.cd_full(id), Color(0, 0, 0, 0.62))
			c.draw_string(f, r.position + Vector2(0, sz * 0.62), "%.1f" % cd if cd < 10.0 else str(int(cd)), HORIZONTAL_ALIGNMENT_CENTER, sz, 16, Color.WHITE)
		elif not lit:
			c.draw_rect(r, Color(0, 0, 0, 0.45))
		var edge := Color(1.0, 0.82, 0.4) if ult else Color(0.75, 0.6, 0.5)
		if lit and ult:
			edge = edge * (0.8 + 0.2 * sin(_now() * 6.0))
		c.draw_rect(r, edge, false, 2.0)
		c.draw_string(f, r.position + Vector2(4, 15), str(cl.KEYS[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.95, 0.85))
		if id == "":
			continue
		if not ult and cl.cost(id) > 0.0:
			c.draw_string(f, r.position + Vector2(0, sz - 4), str(int(cl.cost(id))), HORIZONTAL_ALIGNMENT_RIGHT, sz - 4, 12, Color(1.0, 0.65, 0.3))
		c.draw_string(f, Vector2(r.position.x - 8.0, r.position.y + sz + 13), str(cl.DEF[id]["n"]), HORIZONTAL_ALIGNMENT_CENTER, sz + 16.0, 11, Color(0.85, 0.82, 0.8))
	if n > 0 and cl.sp > 0 and cl.id != "":          # points waiting: say so beside the bar
		c.draw_string(f, Vector2(sx + n * (sz + gap) + 6.0, sy + 24.0), "+%d skill point%s" % [cl.sp, "" if cl.sp == 1 else "s"],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.85, 0.35, 0.7 + 0.3 * sin(_now() * 5.0)))
		c.draw_string(f, Vector2(sx + n * (sz + gap) + 6.0, sy + 42.0), "N - Skills", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.82, 0.8))
	if n > 0 and combat.streak >= 5:                 # a run of blows without being hit
		var su := clampf(combat.streak_t / 3.0, 0.0, 1.0)
		c.draw_string(f, Vector2(sx - 150.0, sy + 34.0), "%d hits" % combat.streak, HORIZONTAL_ALIGNMENT_RIGHT, 140.0,
			22 + mini(10, combat.streak / 5), Color(1.0, 0.8, 0.35, 0.4 + 0.6 * su))
	# a boss in the fight: its name and its bar across the top
	var b = null
	for e in combat.enemies:
		if is_instance_valid(e) and (e.boss or e.has_meta("chief")) and not e.dead and not (e.state in ["wander", "return"]) \
				and e.global_position.distance_to(hero.global_position) < 800.0:
			b = e
	if b != null:
		var w := minf(560.0, vp.x * 0.5)
		var br := Rect2((vp.x - w) * 0.5, 64.0, w, 14.0)
		c.draw_string(f, Vector2(br.position.x, br.position.y - 8.0), "%s   Lv %d" % [b.display_name, b.level], HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.92, 0.82, 1.0))
		_meter(c, br, b.hp / b.hp_max, Color(0.65, 0.3, 0.95) if not b._phase2 else Color(0.9, 0.3, 0.6), "")
		c.draw_line(br.position + Vector2(w * 0.5, -2), br.position + Vector2(w * 0.5, 16), Color(1, 1, 1, 0.5), 1.0)
		if b.has_method("poise_cap") and b.poise_cap() > 0.0:   # Claude, 2026-12-07: its guard; heavy blows break it
			var gr := Rect2(br.position + Vector2(w * 0.15, 20.0), Vector2(w * 0.7, 6.0))
			var gu: float = 1.0 if b.broken_t > 0.0 else b.poise / b.poise_cap()
			_meter(c, gr, gu, Color(1.0, 0.92, 0.5) if b.broken_t <= 0.0 else Color(1.0, 0.55, 0.2), "")
			if b.broken_t > 0.0:
				c.draw_string(f, Vector2(br.position.x, gr.end.y + 18.0), "GUARD BROKEN - strike now!", HORIZONTAL_ALIGNMENT_CENTER, w, 16,
					Color(1.0, 0.85, 0.4))

		if b.get("ordeal")!=null and b.ordeal.live:
			var msg: String=b.ordeal.prompt()
			var width:=minf(vp.x-40.0, f.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+38)
			var slot:=Rect2((vp.x-width)*.5,98,width,30)
			c.draw_rect(slot,Color(.04,.025,.065,.9))
			c.draw_string(f,slot.position+Vector2(0,21),msg,HORIZONTAL_ALIGNMENT_CENTER,width,17,Color("ffeab2"))
			c.draw_line(slot.position+Vector2(0,30),slot.position+Vector2(width*(1-b.ordeal.elapsed/b.ordeal.total),30),Color("68f5d6"),2)

func _meter(c: Control, r: Rect2, u: float, col: Color, text: String) -> void:
	c.draw_rect(r.grow(2.0), Color(0.03, 0.02, 0.03, 0.85))
	c.draw_rect(r, Color(0.16, 0.11, 0.13, 0.9))
	var fill := Rect2(r.position, Vector2(r.size.x * clampf(u, 0.0, 1.0), r.size.y))
	c.draw_rect(fill, col)
	c.draw_rect(Rect2(fill.position, Vector2(fill.size.x, maxf(1.0, r.size.y * 0.3))), Color(1, 1, 1, 0.18))
	if text != "" and r.size.y >= 9.0:
		c.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, r.size.y - 2.0), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
			int(r.size.y) - 2 if r.size.y < 16.0 else 14, Color(1, 1, 1, 0.92))


func _pie(c: Control, at: Vector2, r: float, u: float, col: Color) -> void:
	if u <= 0.0:
		return
	var pts := PackedVector2Array([at])
	var steps := maxi(3, int(32.0 * u))
	for i in steps + 1:
		var a := -PI * 0.5 + TAU * u * i / steps
		pts.append(at + Vector2(cos(a), sin(a)) * r)
	c.draw_colored_polygon(pts, col)


## a small drawn sign for each skill (SightForge icons come later)
func _skill_icon(c: Control, id: String, at: Vector2, lit: bool) -> void:
	var k := 1.0 if lit else 0.5
	match id:
		"cleave":
			c.draw_arc(at, 15.0, 0.0, TAU * 0.85, 24, Color(1.0, 0.92, 0.75) * k, 4.0)
		"charge":
			for i in 3:
				c.draw_line(at + Vector2(-14 + i * 9, -9), at + Vector2(-5 + i * 9, 0), Color(0.75, 0.9, 1.0) * k, 3.0)
				c.draw_line(at + Vector2(-5 + i * 9, 0), at + Vector2(-14 + i * 9, 9), Color(0.75, 0.9, 1.0) * k, 3.0)
		"firebolt":
			c.draw_circle(at + Vector2(6, -2), 7.0, Color(1.0, 0.55, 0.18) * k)
			c.draw_line(at + Vector2(-14, 6), at + Vector2(2, 0), Color(1.0, 0.75, 0.3) * k, 3.0)
		"wave":
			c.draw_arc(at, 8.0, 0.0, TAU, 20, Color(1.0, 0.55, 0.18) * k, 3.0)
			c.draw_arc(at, 16.0, 0.0, TAU, 28, Color(1.0, 0.7, 0.3) * k, 2.0)
		"sunflare":
			c.draw_circle(at, 8.0, Color(1.0, 0.88, 0.45) * k)
			for i in 8:
				var a := TAU * i / 8.0
				c.draw_line(at + Vector2(cos(a), sin(a)) * 11.0, at + Vector2(cos(a), sin(a)) * 18.0, Color(1.0, 0.85, 0.4) * k, 2.0)


func _update_labels() -> void:
	var xf := get_viewport().get_canvas_transform()
	var vp := get_viewport().get_visible_rect().size
	var hp: Vector2 = hero.global_position
	var seen := {}
	for p in ed.get("places", []):
		var kind := str(p["kind"])
		if kind in ["beacon", "lair", "shrine", "start"]:
			continue
		var wp := Vector2(float(p["x"]), float(p["y"])) * T
		var near := hp.distance_to(wp) < 30.0 * T or cam.zoom.x <= 0.5
		if cam.zoom.x <= 0.25 and not (kind in ["city", "town", "port"]):
			near = false
		if not near:
			continue
		var sp: Vector2 = xf * (wp - Vector2(0, float(p.get("radius", 3)) * T * 0.6))
		if sp.x < -200 or sp.y < -60 or sp.x > vp.x + 200 or sp.y > vp.y + 60:
			continue
		var nm := str(p["name"])
		seen[nm] = true
		var l: Label = _label_nodes.get(nm)
		if l == null:
			var big := kind in ["city", "town", "port", "castle"]
			l = _label(20 if big else 15, Color(1.0, 0.9, 0.62) if big else Color(0.86, 0.84, 0.92))
			l.text = nm
			_labels.add_child(l)
			_label_nodes[nm] = l
		l.position = (sp - Vector2(l.size.x * 0.5, 0)).round()
	for nm in _label_nodes.keys():
		if not seen.has(nm):
			_label_nodes[nm].queue_free()
			_label_nodes.erase(nm)


func _update_hud() -> void:
	var vp := get_viewport().get_visible_rect().size
	var s := 230.0 if not _big_map else minf(vp.x, vp.y) * 0.8
	minimap.size = Vector2(s, s)
	minimap.position = Vector2(vp.x - s - 14, 14) if not _big_map else (vp - Vector2(s, s)) * 0.5
	_note.position = Vector2(18, vp.y - 160)
	_hint.position = Vector2(vp.x * 0.5 - 450.0, vp.y - 200.0)   # Claude, 2026-12-07: above the messages, not on them
	_hint.size = Vector2(900.0, 30.0)
	var lamp_hint:String=lamps.hint()
	if lamp_hint!="" and (_hint.text=="" or lamps.by_hearth()): _hint.text=lamp_hint
	minimap.visible = not indoors()
	_labels.visible = not indoors()                  # Claude, 2026-12-07: the world's place names stay outside
	_bars.queue_redraw()
	if Time.get_ticks_msec() / 1000.0 > _note_until:
		_note.text = ""
	var hours := int(day_t * 24.0)
	var mins := int(fmod(day_t * 24.0 * 60.0, 60.0))
	var zone: Dictionary = world.zone_at(outside_at())
	var reg := ""
	for r in ed.get("regions", []):
		if int(r["id"]) == _region:
			reg = str(r["name"])
	var txt := "%s   ·   Day %d   %02d:%02d  %s   ·   danger %d" % [reg, day_n, hours, mins, day_part(), int(zone.get("level", 0))]
	if play != null and play.get("weather") != null and play.weather.word() != "" and not indoors():   # Claude, 2026-12-10
		txt += "   ·   " + play.weather.word()
	if _in_city:                                     # Claude, 2026-12-10: Solmere is no part of the coast it is reached from
		txt = "%s   ·   Day %d   %02d:%02d  %s   ·   safe streets" % [city.label(), day_n, hours, mins, day_part()]
	if _dun!=null and _dun.domain>=0:
		txt="%s   ·   Demon Domain   ·   Lv %d"%[_dun.place_name,_dun.level]
	if _show_info:
		var st: Dictionary = world.stats()
		txt += "\nFPS %d   zoom %.2f   land %s   %s\n%s" % [Engine.get_frames_per_second(), cam.zoom.x, hero.land, str(hero.global_position.round() / T), JSON.stringify(st)]
	_hud.text = txt


func _gloam_here() -> float:
	if _gloam_img == null:
		return 0.0
	var u: Vector2 = hero.global_position / (size_tiles * T)
	var x := clampi(int(u.x * _gloam_img.get_width()), 0, _gloam_img.get_width() - 1)
	var y := clampi(int(u.y * _gloam_img.get_height()), 0, _gloam_img.get_height() - 1)
	return _gloam_img.get_pixel(x, y).r


## beacons, towns, castles and dungeons out of sight glow at the edge of the screen in their direction, brighter the
## nearer they are (research: with no horizon in a top-down world, light is the way to show where things are)
func _update_edge(delta: float) -> void:
	_edge_t -= delta
	if _edge_t > 0.0:
		return
	_edge_t = 0.1
	_edge_marks.clear()
	var vp := get_viewport().get_visible_rect().size
	var xf := get_viewport().get_canvas_transform()
	var hp: Vector2 = hero.global_position
	var found: Array = []
	for p in ed.get("places", []):
		var kind := str(p["kind"])
		if not EDGE.has(kind):
			continue
		var wp := Vector2(float(p["x"]), float(p["y"])) * T
		var d := hp.distance_to(wp)
		if d > 170.0 * T or d < 8.0 * T:
			continue
		var sp: Vector2 = xf * wp
		if sp.x > 0 and sp.y > 0 and sp.x < vp.x and sp.y < vp.y:
			continue
		found.append([d, wp, EDGE[kind], kind])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var ctr := vp * 0.5
	for f in found.slice(0, 8):
		var dir: Vector2 = (xf * f[1] - ctr).normalized()
		var k := minf((ctr.x - 26.0) / maxf(0.001, absf(dir.x)), (ctr.y - 26.0) / maxf(0.001, absf(dir.y)))
		var a := clampf(1.0 - f[0] / (170.0 * T), 0.15, 1.0)
		var big := 1.0 if f[3] in ["beacon", "city", "lighthouse"] else 0.75
		_edge_marks.append([ctr + dir * k, f[2], a, big])
	_edge.queue_redraw()


func _draw_edge() -> void:
	for m in _edge_marks:
		var c: Color = m[1]
		for i in 4:
			var r: float = (30.0 - i * 7.0) * m[3]
			_edge.draw_circle(m[0], r, Color(c.r, c.g, c.b, m[2] * (0.08 + i * 0.09)))


# ------------------------------------------------------------------------------------------------ seeing through
## trees and buildings standing in front of the hero or a companion turn see-through, so the party is never lost
## behind a forest or a house
func _on_piece(node: Node2D, _id: int, p: Dictionary) -> void:
	if base != null:
		base.note(node, _id, p)
		base.builder.note_res(node, _id, p)          # Claude, 2026-12-07: trees and rocks give wood and stone
	if not node.has_meta("base"):                    # Claude, 2026-12-07: what you build is used from outside
		_door_of(node, p)
	var bname := str(p.get("name", "")).rsplit("_", true, 1)[0]
	if WINDOW.has(bname):
		var w: Array = WINDOW[bname]
		var wp0 := node.position
		var par0 := node.get_parent()
		if par0 is Node2D:
			wp0 += (par0 as Node2D).position
		var lp := wp0 - Vector2(0, float(p["size"][1]) * float(w[4]))
		var cell0 := Vector2i(floori(lp.x / SEE_CELL), floori(lp.y / SEE_CELL))
		if not _blights.has(cell0):
			_blights[cell0] = []
		_blights[cell0].append([lp, w[0], w[1], w[2], w[3], node])
	var k := str(p.get("kind", ""))
	if (k != "tree" and k != "other") or float(p["size"][1]) < 40.0:
		return
	var spr: Sprite2D = node as Sprite2D
	if spr == null:
		for ch in node.get_children():
			if ch is Sprite2D:
				spr = ch
	if spr == null:
		return
	var wp := node.position
	var par := node.get_parent()
	if par is Node2D:
		wp += (par as Node2D).position
	var cell := Vector2i(floori(wp.x / SEE_CELL), floori(wp.y / SEE_CELL))
	if not _tall.has(cell):
		_tall[cell] = []
	_tall[cell].append(spr)


func _update_see_through(delta: float) -> void:
	_sweep_t -= delta
	if _sweep_t <= 0.0:                               # forget what the streamer has let go
		_sweep_t = 10.0
		for cell in _tall.keys():
			var arr: Array = _tall[cell]
			for i in range(arr.size() - 1, -1, -1):
				if not is_instance_valid(arr[i]):
					arr.remove_at(i)
			if arr.is_empty():
				_tall.erase(cell)
		for cell in _doors.keys():
			var dl: Array = _doors[cell]
			for i in range(dl.size() - 1, -1, -1):
				if not is_instance_valid(dl[i][3]):
					dl.remove_at(i)
			if dl.is_empty():
				_doors.erase(cell)
		for cell in _blights.keys():
			var bl: Array = _blights[cell]
			for i in range(bl.size() - 1, -1, -1):
				if not is_instance_valid(bl[i][5]):
					bl.remove_at(i)
			if bl.is_empty():
				_blights.erase(cell)
	_see_t -= delta
	if _see_t > 0.0:
		return
	_see_t = 0.05
	var want := {}
	for a in [hero, pip, ione]:
		if a == null:
			continue
		var ap: Vector2 = a.global_position
		var body := ap + Vector2(0, -22)
		var c := Vector2i(floori(ap.x / SEE_CELL), floori(ap.y / SEE_CELL))
		for dy in range(0, 3):
			for dx in range(-1, 2):
				var arr = _tall.get(c + Vector2i(dx, dy))
				if arr == null:
					continue
				for spr in arr:
					if not is_instance_valid(spr) or not spr.is_inside_tree():
						continue
					var feet: Vector2 = spr.global_position
					if feet.y <= ap.y + 2.0 or feet.y - ap.y > 470.0:
						continue
					var r := Rect2(feet + spr.offset * spr.scale, spr.texture.get_size() * spr.scale).grow(-6.0)
					if r.has_point(body) or r.has_point(ap):
						want[spr] = true
	for spr in want:
		_faded[spr] = true
	for spr in _faded.keys():
		if not is_instance_valid(spr):
			_faded.erase(spr)
			continue
		var to := 0.38 if want.has(spr) else 1.0
		spr.modulate.a = move_toward(spr.modulate.a, to, 0.12)
		if to == 1.0 and spr.modulate.a >= 1.0:
			_faded.erase(spr)


# ------------------------------------------------------------------------------------------------ the air
## snow, ash and embers, leaves, fireflies, spores, mist and rain: particles round the camera that stay where they
## fall; the glowing ones (embers, fireflies) sit above the darkness so they shine at night
func _dot(r: int, soft: bool) -> Texture2D:
	var n := r * 2 + 1
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - r, y - r).length() / maxf(1.0, float(r) + 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a if soft else (1.0 if d <= 1.0 else 0.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _px(w: int, h: int) -> Texture2D:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)


func _make_air(name: String) -> CPUParticles2D:
	# name: [texture, amount, lifetime, direction, spread, speed min, max, gravity, scale min, max, colour, z, spin]
	var specs := {
		"snow": [_px(2, 2), 260, 8.0, Vector2(0.15, 1), 20.0, 22.0, 48.0, Vector2(6, 10), 1.0, 2.0, Color(0.95, 0.97, 1.0, 0.9), 30, false],
		"snow_wind": [_px(2, 2), 320, 6.0, Vector2(1, 0.35), 15.0, 70.0, 120.0, Vector2(30, 8), 1.0, 2.0, Color(0.93, 0.96, 1.0, 0.9), 30, false],
		"ash": [_px(2, 2), 200, 9.0, Vector2(0.3, 1), 30.0, 12.0, 30.0, Vector2(5, 5), 1.0, 2.0, Color(0.55, 0.52, 0.50, 0.8), 30, false],
		"ash_light": [_px(2, 2), 70, 9.0, Vector2(0.3, 1), 30.0, 10.0, 24.0, Vector2(4, 4), 1.0, 1.5, Color(0.6, 0.58, 0.56, 0.5), 30, false],
		"embers": [_dot(1, false), 50, 4.5, Vector2(0.2, -1), 40.0, 14.0, 36.0, Vector2(0, -6), 1.0, 2.0, Color(1.0, 0.55, 0.15, 1.0), 41, false],
		"embers_rise": [_dot(1, false), 110, 5.0, Vector2(0, -1), 30.0, 20.0, 50.0, Vector2(0, -10), 1.0, 2.5, Color(1.0, 0.45, 0.12, 1.0), 41, false],
		"fireflies": [_dot(2, true), 45, 7.0, Vector2(0, -1), 180.0, 4.0, 14.0, Vector2.ZERO, 1.0, 1.6, Color(1.0, 0.92, 0.45, 1.0), 41, false],
		"fireflies_green": [_dot(2, true), 55, 7.0, Vector2(0, -1), 180.0, 4.0, 14.0, Vector2.ZERO, 1.0, 1.6, Color(0.62, 1.0, 0.55, 1.0), 41, false],
		"leaves": [_px(3, 2), 40, 10.0, Vector2(0.6, 1), 25.0, 16.0, 34.0, Vector2(8, 6), 1.0, 1.6, Color(0.70, 0.30, 0.16, 0.95), 30, true],
		"spores": [_dot(1, true), 80, 8.0, Vector2(0, -1), 180.0, 3.0, 10.0, Vector2(0, -2), 1.0, 2.0, Color(0.78, 0.92, 0.58, 0.7), 30, false],
		"dust": [_dot(1, true), 60, 9.0, Vector2(1, 0), 180.0, 3.0, 9.0, Vector2.ZERO, 1.0, 2.0, Color(0.86, 0.80, 0.70, 0.45), 30, false],
		"mist": [_dot(28, true), 16, 16.0, Vector2(1, 0.1), 20.0, 6.0, 14.0, Vector2.ZERO, 3.0, 6.0, Color(0.70, 0.80, 0.72, 0.10), 30, false],
		"mist_sea": [_dot(28, true), 12, 16.0, Vector2(1, 0.1), 20.0, 8.0, 18.0, Vector2.ZERO, 3.0, 6.0, Color(0.80, 0.86, 0.92, 0.08), 30, false],
		"drizzle": [_px(1, 5), 220, 1.3, Vector2(0.2, 1), 4.0, 260.0, 320.0, Vector2.ZERO, 1.0, 1.0, Color(0.75, 0.82, 0.92, 0.45), 30, false],
		"rain": [_px(1, 6), 380, 1.2, Vector2(0.25, 1), 4.0, 300.0, 380.0, Vector2.ZERO, 1.0, 1.0, Color(0.72, 0.80, 0.92, 0.55), 30, false],
	}
	var s: Array = specs[name]
	var p := CPUParticles2D.new()
	p.texture = s[0]
	p.amount = s[1]
	p.lifetime = s[2]
	p.preprocess = s[2]
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = s[3]
	p.spread = s[4]
	p.initial_velocity_min = s[5]
	p.initial_velocity_max = s[6]
	p.gravity = s[7]
	p.scale_amount_min = s[8]
	p.scale_amount_max = s[9]
	p.color = s[10]
	p.z_index = s[11]
	if s[12]:
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -160.0
		p.angular_velocity_max = 160.0
		p.hue_variation_min = -0.04
		p.hue_variation_max = 0.06
	var fade := Gradient.new()                       # every speck fades in and out
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.15, Color.WHITE)
	fade.add_point(0.8, Color.WHITE)
	if name.begins_with("fireflies"):
		fade.add_point(0.45, Color(1, 1, 1, 0.25))       # a firefly blinks
		fade.add_point(0.6, Color.WHITE)
	p.color_ramp = fade
	p.emitting = false
	cam.add_child(p)
	return p


func _update_air(delta: float) -> void:
	_air_t -= delta
	if _air_t > 0.0:
		return
	_air_t = 0.25
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var want: Array = AIR.get(_region, []) if cam.zoom.x >= 0.5 and not indoors() else []   # Claude, 2026-12-10: no ash or rain under a roof, or in Solmere
	var night: float = _sky()[1]
	for n in want:
		if not _air.has(n):
			_air[n] = _make_air(n)
	for n in _air.keys():
		var p: CPUParticles2D = _air[n]
		var on: bool = n in want
		if on and not p.emitting:
			p.restart()
		p.emitting = on
		p.emission_rect_extents = view * 0.6
		if n.begins_with("fireflies"):
			p.modulate.a = smoothstep(0.25, 0.8, night)
		elif n.begins_with("ash") or n=="dust":
			p.modulate.a=1.-.8*skyfire.recovery
		elif n.begins_with("embers"):
			p.modulate.a = 0.55 + 0.45 * smoothstep(0.2, 0.8, maxf(night, 0.5))


# ------------------------------------------------------------------------------------------------ film (checks)
func _film_setup() -> void:
	# [place, zoom, time of day, walk direction, what it shows]
	_film_list = [
		["Start", 2.0, 0.42, Vector2(1, 0), "the start, the Homestead and Wick's End"],
		["Wick's End", 2.0, 0.76, Vector2(0, 1), "a town at dusk"],
		["Lanternmoss", 2.0, 0.86, Vector2(-1, 0), "the Mirewood at night"],
		["Gallowsport", 1.0, 0.55, Vector2(0, 1), "a port on the Saltgrave Coast"],
		["Emberhold", 1.0, 0.45, Vector2(1, 0), "Hollowpeak, the mountain city"],
		["The Cinder Pits", 1.0, 0.92, Vector2(1, 0), "lava in the Ashen Waste at night"],
		["Sun's Core Rim", 1.0, 0.50, Vector2(0, -1), "the Maw"],
		["Last Bell", 1.0, 0.90, Vector2(1, 0), "the Hollow Capital at night"],
		["Thornwall Keep", 2.0, 0.60, Vector2(-1, 0), "a castle"],
		["Briarhome", 2.0, 0.55, Vector2(0, 1), "the Thornreach"],
		["Stormwatch", 1.0, 0.40, Vector2(1, 0), "the Skyrift Isles"],
		["The Ice Caves", 1.0, 0.48, Vector2(0, 1), "frozen north"],
		["Last Bell", 0.25, 0.50, Vector2.ZERO, "zoomed far out"],
	]
	var a := OS.get_cmdline_user_args()
	if a.size() > 2 and a[2] == "fight":
		# fights: a pack round the hero; the autopilot fights, fires the shot's move, and the picture is taken on its blow
		_film_list = [
			["Wick's End", 2.0, 0.42, Vector2.ZERO, "a road fight: the combo, then Cleave", {"pack": ["skel", "skel", "rat", "rat"], "skill": "cleave", "at": 70, "after": 0.03}],
			["Lanternmoss", 2.0, 0.86, Vector2.ZERO, "Flame Wave in the Mirewood at night", {"pack": ["shade", "shade", "rat", "bat", "rat"], "skill": "wave", "at": 70, "after": 0.14}],
			["Thornwall Keep", 2.0, 0.58, Vector2.ZERO, "a knight's warning painted on the ground", {"pack": ["knight", "skel"], "watch": true, "idle": true}],
			["Gallowsport", 2.0, 0.55, Vector2.ZERO, "Firebolt", {"pack": ["cultist", "rat", "skel"], "skill": "firebolt", "at": 60, "after": 0.12}],
			["Briarhome", 2.0, 0.50, Vector2.ZERO, "the fully charged heavy blow", {"pack": ["rat", "rat", "skel", "skel"], "heavy": true, "wait": 280}],
			["The Cinder Pits", 2.0, 0.92, Vector2.ZERO, "Sunflare at night", {"pack": ["cultist", "skel", "skel", "knight", "rat"], "skill": "sunflare", "at": 60, "after": 0.05}],
			["Sun's Core Rim", 2.0, 0.50, Vector2.ZERO, "the Gloam Warden, a boss", {"pack": ["warden"], "watch": true, "idle": true, "wait": 260}],
		]
	if a.size() > 2 and a[2] == "inside":
		# Claude, 2026-12-06: into the buildings: each shot walks into the nearest building of a kind (or stands at its door)
		_film_list = [
			["Wick's End", 2.0, 0.78, Vector2.ZERO, "at the tavern's door, at dusk", {"door": "tavern", "wait": 400}],
			["Wick's End", 2.0, 0.80, Vector2.ZERO, "inside the tavern: its outline, the bar and keeper, the hearth", {"inside": "tavern", "wait": 400}],
			["Wick's End", 2.0, 0.82, Vector2.ZERO, "at the bar: rent a room, hear a rumour", {"inside": "tavern", "use": "inn", "wait": 400}],
			["Wick's End", 2.0, 0.50, Vector2.ZERO, "the smithy by day: forge, anvil, the smith", {"inside": "smithy", "use": "sharpen", "wait": 400}],
			["Wick's End", 2.0, 0.86, Vector2.ZERO, "the chapel at night: altar, pews, candles", {"inside": "chapel", "wait": 400}],
			["Wick's End", 2.0, 0.45, Vector2.ZERO, "a cottage in the morning: bed, hearth, table", {"inside": "house", "use": "rest", "wait": 400}],
			["Wick's End", 2.0, 0.55, Vector2.ZERO, "the mill", {"inside": "windmill", "wait": 400}],
			["Lanternmoss", 2.0, 0.84, Vector2.ZERO, "a stilt hut in the Mirewood", {"inside": "stilt", "wait": 400}],
			["Emberhold", 2.0, 0.60, Vector2.ZERO, "the great hall of the mountain city", {"inside": "keep", "wait": 400}],
			["Emberhold", 2.0, 0.40, Vector2.ZERO, "a stone house in the snow", {"inside": "stonehouse", "wait": 400}],
			["Thornwall Keep", 2.0, 0.50, Vector2.ZERO, "a round tower", {"inside": "tower", "use": "lookout", "wait": 400}],
			["Calder's Lighthouse", 2.0, 0.74, Vector2.ZERO, "the lighthouse", {"inside": "lighthouse", "wait": 400}],
		]
	if a.size() > 2 and a[2] == "play":
		# Claude, 2026-12-07: the things to do: gold, shops, bounties, chests, elites, shrines, the journal
		_film_list = [
			["Wick's End", 2.0, 0.40, Vector2.ZERO, "the first bounty, gold and potions on the HUD", {"play": "hud", "wait": 120}],
			["Wick's End", 2.0, 0.45, Vector2.ZERO, "a foe's gold bursts out and flies to the hero", {"play": "coins", "wait": 300}],
			["Wick's End", 2.0, 0.78, Vector2.ZERO, "the innkeeper's menu", {"inside": "tavern", "use": "inn", "play": "inn", "wait": 400}],
			["Wick's End", 2.0, 0.80, Vector2.ZERO, "bounties on offer", {"inside": "tavern", "use": "inn", "play": "bounties", "wait": 400}],
			["Wick's End", 2.0, 0.50, Vector2.ZERO, "the smith: blade and armour for gold", {"inside": "smithy", "use": "sharpen", "play": "smith", "wait": 400}],
			["Wick's End", 1.0, 0.50, Vector2.ZERO, "two bounties taken: the tracker and the arrow", {"play": "take", "wait": 150}],
			["Wick's End", 2.0, 0.86, Vector2.ZERO, "a treasure chest by a lair at night", {"play": "chest", "wait": 200}],
			["Wick's End", 2.0, 0.55, Vector2.ZERO, "a named elite for a bounty", {"play": "elite", "wait": 260}],
			["Wick's End", 2.0, 0.60, Vector2.ZERO, "a shrine's blessing", {"play": "shrine", "wait": 400}],
			["Wick's End", 2.0, 0.60, Vector2.ZERO, "the journal", {"play": "journal", "wait": 100}],
			["Wick's End", 1.0, 0.50, Vector2.ZERO, "fast travel to lit beacons and towns (T)", {"play": "travel", "wait": 100}],
			["Wick's End", 2.0, 0.50, Vector2.ZERO, "the game saves and loads", {"play": "savetest", "wait": 100}],
		]
	if a.size() > 2 and a[2] == "soc":
		# Claude, 2026-12-07: the people: the inn's rooms and meals, its locals and guild agents, a lord's throne and the
		# ranks, a guild, a companion's terms, the party, the journal's realm lines; the clock at the top throughout
		_film_list = [
			["Wick's End", 2.0, 0.88, Vector2.ZERO, "the inn at night: locals drinking, the lamplighter by the fire", {"inside": "tavern", "wait": 400}],
			["Wick's End", 2.0, 0.78, Vector2.ZERO, "the innkeeper: rooms, food, bounties", {"inside": "tavern", "use": "inn", "soc": "inn", "wait": 400}],
			["Wick's End", 2.0, 0.79, Vector2.ZERO, "rent a room: sleep till morning, midday, evening or midnight", {"inside": "tavern", "use": "inn", "soc": "rooms", "wait": 400}],
			["Wick's End", 2.0, 0.55, Vector2.ZERO, "the kitchen: meals that help for a while", {"inside": "tavern", "use": "inn", "soc": "food", "wait": 400}],
			["Thornwall Keep", 2.0, 0.55, Vector2.ZERO, "the lord on the throne: the ranks of the realm", {"inside": "keep", "use": "lord", "soc": "lord", "wait": 400}],
			["Wick's End", 2.0, 0.50, Vector2.ZERO, "the priest speaks for the Bell Order", {"inside": "chapel", "use": "bless", "soc": "guild", "wait": 400}],
			["Gallowsport", 2.0, 0.84, Vector2.ZERO, "Kestrel at the port inn, and her terms", {"inside": "tavern", "use": "comp:kestrel", "soc": "companion", "wait": 400}],
			["Wick's End", 2.0, 0.60, Vector2.ZERO, "the party: who walks with you", {"inside": "tavern", "soc": "party", "wait": 400}],
			["Wick's End", 2.0, 0.60, Vector2.ZERO, "the journal: your rank, guilds and party", {"inside": "tavern", "soc": "journal", "wait": 400}],
		]
	if a.size() > 2 and a[2] == "folk":
		# Claude, 2026-12-07: the night's kin and the wild's (each caught in its warning), the towns' people, the watch at
		# work, the underworld by night, and the throne room's royal guards and king
		_film_list = [
			["The Catacombs", 2.0, 0.90, Vector2.ZERO, "a vampire steps out of the mist in the crypt fields", {"pack": ["vampire"], "watch": true, "idle": true, "wait": 300}],
			["Briarhome", 2.0, 0.88, Vector2.ZERO, "a werewolf: three bites in a row", {"pack": ["werewolf"], "watch": true, "idle": true, "wait": 300}],
			["Ashford Mill", 2.0, 0.45, Vector2.ZERO, "a wolf pack: one howl wakes them all", {"pack": ["wolf", "wolf", "wolf"], "watch": true, "idle": true}],
			["Lanternmoss", 2.0, 0.86, Vector2.ZERO, "ghouls: the pounce's landing painted first", {"pack": ["ghoul", "ghoul"], "watch": true, "idle": true}],
			["Wick's End", 2.0, 0.88, Vector2.ZERO, "a zombie falls - strike it before it rises", {"pack": ["zombie"], "down": true, "wait": 320}],
			["Lanternmoss", 2.0, 0.90, Vector2.ZERO, "a banshee's wail rings out around her", {"pack": ["banshee"], "watch": true, "idle": true}],
			["Kingsgate Castle", 2.0, 0.55, Vector2.ZERO, "a gargoyle dives from the air", {"pack": ["gargoyle"], "watch": true, "idle": true}],
			["Glasshaven", 2.0, 0.50, Vector2.ZERO, "spiders spit webs that slow you", {"pack": ["spider", "spider"], "watch": true, "idle": true}],
			["Sun's Core Rim", 2.0, 0.92, Vector2.ZERO, "the Bone Lich: a fan of bolts, and the dead answer it", {"pack": ["lich"], "watch": true, "idle": true, "wait": 320}],
			["Gallowsport", 2.0, 0.90, Vector2.ZERO, "cutthroats and a Silent Knife in the dark streets", {"pack": ["cutthroat", "cutthroat", "assassin"], "watch": true, "idle": true}],
			["Wick's End", 1.4, 0.45, Vector2.ZERO, "Wick's End by day: townsfolk and the watch in the streets", {"people": "look", "wait": 260}],
			["Last Bell", 1.0, 0.46, Vector2.ZERO, "Last Bell: guards on their rounds, a lady and her royal guards", {"people": "noble", "wait": 260}],
			["Last Bell", 1.4, 0.47, Vector2.ZERO, "two guards at every gate", {"people": "gate", "wait": 260}],
			["Last Bell", 1.4, 0.87, Vector2.ZERO, "by night monsters wander in - the watch meets them", {"people": "raid", "wait": 330}],
			["Ashford Mill", 2.0, 0.44, Vector2.ZERO, "the farmer: his purpose and his work for you", {"people": "talk", "role": "farmer", "wait": 220}],
			["Wick's End", 2.0, 0.46, Vector2.ZERO, "the crier and the WANTED poster", {"people": "talk", "role": "crier", "wait": 220}],
			["Wick's End", 2.0, 0.47, Vector2.ZERO, "the beggar: a coin for a whisper", {"people": "talk", "role": "beggar", "wait": 220}],
			["Wick's End", 2.0, 0.90, Vector2.ZERO, "by night, where the street ends: a Gloam Hand", {"people": "talk", "role": "thief", "wait": 240}],
			["Gallowsport", 2.0, 0.92, Vector2.ZERO, "a Black Lantern smuggler by the docks", {"people": "talk", "role": "smuggler", "wait": 240}],
			["Last Bell", 2.0, 0.55, Vector2.ZERO, "the throne room: royal guards and King Corvin", {"inside": "keep", "use": "king", "soc": "king", "wait": 400}],
		]
	if a.size() > 2 and a[2] == "story":
		# Claude, 2026-12-07: every shot of every 3D story scene (scenes3d.gd), stopped where its words are typed out
		_film_list = []
		var shots := {"elyndra":8,"sunfall": 5, "lamp": 4, "guttering": 4, "warden": 4, "relit": 4, "bell": 3, "ledger": 3, "forge": 3,
			"furnace": 3, "root": 3, "gates": 4, "king": 4, "regent": 3, "morrow": 3, "fog": 4, "rim": 3, "heart": 4, "dawn": 4,
			"crowned": 3, "hearths": 4}
		for id in Scenes3D.ORDER:
			for k in int(shots.get(id, 3)):
				_film_list.append(["Wick's End", 2.0, 0.5, Vector2.ZERO, "%s, shot %d" % [id, k + 1], {"story": id, "shot": k, "wait": 45}])
		_film_list.append_array([                    # and the story in play: its goal, the journal, the scenes again, a duel
			["Wick's End", 2.0, 0.45, Vector2.ZERO, "the story's goal on screen (Act II) and its arrow", {"storyplay": "hud", "ch": 3, "wait": 120}],
			["Wick's End", 2.0, 0.45, Vector2.ZERO, "the journal: the story's page", {"storyplay": "journal", "ch": 3, "wait": 120}],
			["Wick's End", 2.0, 0.45, Vector2.ZERO, "the journal's V: the scenes seen, to watch again", {"storyplay": "scenes", "ch": 3, "wait": 120}],
			["Kingsgate Castle", 1.4, 0.55, Vector2.ZERO, "Act III: Morrow comes out at Kingsgate Castle", {"storyplay": "duel", "ch": 7, "wait": 700}],
		])
	if a.size() > 2 and a[2] == "towns":
		# Claude, 2026-12-07: the settlements laid out along streets: squares, walls and gates, a castle's bailey, fields
		_film_list = [
			["Wick's End", 1.0, 0.45, Vector2.ZERO, "Wick's End: the square, chapel, tavern and smithy, houses along the streets"],
			["Last Bell", 0.6, 0.48, Vector2.ZERO, "Last Bell: the walled capital, its gates and towers"],
			["Last Bell", 1.0, 0.86, Vector2.ZERO, "Last Bell at night: the fountain square and its lamps"],
			["Emberhold", 0.7, 0.45, Vector2.ZERO, "Emberhold, the mountain city"],
			["Thornwall Keep", 0.8, 0.52, Vector2.ZERO, "Thornwall Keep: the bailey, courtyard, gatehouse and walls"],
			["Kingsgate Castle", 0.8, 0.62, Vector2.ZERO, "Kingsgate Castle: the road round the walls to the gate"],
			["Ashford Mill", 0.8, 0.44, Vector2.ZERO, "Ashford Mill: a village, its green, gardens, fields and windmill"],
			["Gallowsport", 0.8, 0.55, Vector2.ZERO, "Gallowsport: the port's square, streets and docks"],
			["Briarhome", 0.8, 0.40, Vector2.ZERO, "Briarhome in the Thornreach"],
		]
	if a.size() > 2 and a[2] == "base":
		# Claude, 2026-12-07: your land at the Homestead: claimed, a plot's menu, built up, and its buildings in use
		_film_list = [
			["Homestead", 0.8, 0.40, Vector2.ZERO, "the Homestead claimed: open land to build on", {"base": "claim", "wait": 260}],
			["Homestead", 1.0, 0.40, Vector2.ZERO, "build mode: the bar of things to build, the ghost on the grid", {"base": "menu", "wait": 200}],
			["Homestead", 0.7, 0.42, Vector2.ZERO, "a house built: walls, door, windows, roof, fence, garden; the land's buildings round it", {"base": "built", "wait": 260}],
			["Homestead", 1.2, 0.45, Vector2.ZERO, "inside your house: the roof fades away; bed, hearth, chest, table", {"base": "inside", "wait": 200}],
			["Homestead", 1.0, 0.90, Vector2.ZERO, "your house at night: lit windows, the hearth and the lamp", {"base": "night", "wait": 200}],
			["Homestead", 1.2, 0.42, Vector2.ZERO, "striking a tree for wood", {"base": "chop", "wait": 200}],
			["Homestead", 1.0, 0.42, Vector2.ZERO, "the Forge: reforge gear", {"base": "forge", "wait": 200}],
			["Homestead", 1.0, 0.42, Vector2.ZERO, "the Stash Tent", {"base": "stash", "wait": 200}],
			["Homestead", 1.0, 0.42, Vector2.ZERO, "the Windmill's gold", {"base": "mill", "wait": 200}],
			["Homestead", 1.0, 0.42, Vector2.ZERO, "the Chapel: take back stat points", {"base": "chapel", "wait": 200}],
		]
	if a.size() > 2 and a[2] == "deep":
		# Claude, 2026-12-07: the harder dungeons: a dread door, traps, the ambush, the sealed hall and its key, an
		# elite's affixes, the shrine, the boss calling help and going enraged
		_film_list = [
			["The Rat Warrens", 2.0, 0.55, Vector2.ZERO, "a dread dungeon's door: its level against yours", {"dun": "door", "want": "dungeon", "wait": 400}],
			["The Rat Warrens", 1.0, 0.55, Vector2.ZERO, "traps: a flame vent and a spike band", {"dun": "traps", "want": "dungeon", "wait": 500}],
			["The Rat Warrens", 1.0, 0.55, Vector2.ZERO, "a lever thrown: the room's traps slam on the foes standing in them", {"dun": "lever", "want": "dungeon", "wait": 500}],
			["The Rat Warrens", 1.0, 0.55, Vector2.ZERO, "the ambush: the gates slam shut", {"dun": "ambush", "want": "dungeon", "wait": 500}],
			["The Rat Warrens", 1.0, 0.55, Vector2.ZERO, "the boss's hall sealed: the keybearer has the key", {"dun": "gate", "want": "dungeon", "wait": 500}],
			["The Rat Warrens", 1.0, 0.55, Vector2.ZERO, "the keybearer: an elite with affixes", {"dun": "elite", "want": "dungeon", "wait": 500}],
			["The Rat Warrens", 1.0, 0.55, Vector2.ZERO, "the key falls; the gate opens", {"dun": "key", "want": "dungeon", "wait": 500}],
			["The Rat Warrens", 1.0, 0.55, Vector2.ZERO, "the Ember shrine", {"dun": "shrine", "want": "dungeon", "wait": 500}],
			["The Rat Warrens", 1.0, 0.55, Vector2.ZERO, "the boss at a third: help from the deep, enraged", {"dun": "phase", "want": "dungeon", "wait": 500}],
			["The Rat Warrens", 1.0, 0.55, Vector2.ZERO, "the whole dread dungeon from above", {"dun": "map", "want": "dungeon", "wait": 400}],
		]
	if a.size() > 2 and a[2] == "dungeon":
		# Claude, 2026-12-07: down into a dungeon and a crypt: the way in, the halls, a fight, the boss, the hoard
		_film_list = [
			["Emberdeep", 2.0, 0.55, Vector2.ZERO, "Emberdeep's cave mouth: the way down", {"dun": "door", "want": "dungeon", "wait": 400}],
			["Emberdeep", 1.0, 0.55, Vector2.ZERO, "the entrance hall below, torches on the walls", {"dun": "entry", "want": "dungeon", "wait": 400}],
			["Emberdeep", 1.0, 0.55, Vector2.ZERO, "a room of monsters", {"dun": "fight", "want": "dungeon", "wait": 500}],
			["Emberdeep", 1.0, 0.55, Vector2.ZERO, "the chief in the top hall, its name and bar", {"dun": "boss", "want": "dungeon", "wait": 500}],
			["Emberdeep", 1.0, 0.55, Vector2.ZERO, "the chief falls: cleared, the great chest", {"dun": "clear", "want": "dungeon", "wait": 500}],
			["Old Barrow", 2.0, 0.86, Vector2.ZERO, "the Old Barrow's door at night", {"dun": "door", "want": "crypt", "wait": 400}],
			["Old Barrow", 1.0, 0.86, Vector2.ZERO, "inside the crypt: bookcases, candles, banners", {"dun": "room", "want": "crypt", "wait": 400}],
			["Old Barrow", 1.0, 0.86, Vector2.ZERO, "the crypt's warden at its altar", {"dun": "boss", "want": "crypt", "wait": 500}],
			["Old Barrow", 1.0, 0.86, Vector2.ZERO, "the whole crypt from above (zoomed out)", {"dun": "map", "want": "crypt", "wait": 400}],
		]
	if a.size() > 2 and a[2] == "lord":
		# Claude, 2026-12-10: three lords of the lands, each at its lair
		_film_list = [
			["Emberdeep", 1.0, 0.5, Vector2.ZERO, "the lord of the first land steps out of its lair", {"lord": 1, "wait": 460}],
			["Emberdeep", 1.0, 0.5, Vector2.ZERO, "the lord of the fourth land", {"lord": 4, "wait": 460}],
			["Emberdeep", 1.0, 0.5, Vector2.ZERO, "the lord of the sixth land", {"lord": 6, "wait": 460}],
		]
	if a.size() > 2 and a[2] == "rift":
		# Claude, 2026-12-07: a Gloam rift at night: it opens (banner, arrow, clock), its waves, its chief, sealed
		_film_list = [
			["Old Watchfire", 1.0, 0.93, Vector2.ZERO, "a Gloam rift opens: banner, arrow, clock", {"rift": "open", "wait": 200}],
			["Old Watchfire", 1.0, 0.94, Vector2.ZERO, "its first wave", {"rift": "fight", "wait": 400}],
			["Old Watchfire", 1.0, 0.95, Vector2.ZERO, "the last wave and its Gloamspawn chief", {"rift": "chief", "wait": 400}],
			["Old Watchfire", 1.0, 0.96, Vector2.ZERO, "sealed: the hoard spills out", {"rift": "sealed", "wait": 200}],
		]
	if a.size() > 2 and a[2] == "audit" and FileAccess.file_exists("res://audit_spots.json"):
		# Claude, 2026-12-07: the map audit's worst spots (world/audit_world.py), each looked at in the game itself
		_film_list = []
		for sp in JSON.parse_string(FileAccess.get_file_as_string("res://audit_spots.json")):
			_film_list.append(["spot", 1.0, 0.45, Vector2.ZERO, "%s: %s" % [sp["what"], sp["text"]],
				{"at": sp["at"], "look": true, "wait": 70}])
	if a.size() > 2 and a[2] == "sail":
		# Claude, 2026-12-07: boats: the pier's menu, then a passage to the far isles
		_film_list = [
			["Gallowsport", 1.4, 0.45, Vector2.ZERO, "Gallowsport's pier: a boat to every other port", {"sail": "menu", "wait": 170}],
			["Gallowsport", 1.0, 0.45, Vector2.ZERO, "sailing to Stormwatch in the Skyrift Isles", {"sail": "go", "to": "Stormwatch", "wait": 280}],
			["Saltglass Port", 1.0, 0.85, Vector2.ZERO, "at night, sailing to Drowned Harbor in the Sunken Isles", {"sail": "go", "to": "Drowned Harbor", "wait": 280}],
		]
	if a.size() > 2 and a[2] == "stats":
		# Claude, 2026-12-07: stat points, critical hits and guard breaks
		_film_list = [
			["Wick's End", 2.0, 0.45, Vector2.ZERO, "the stats menu: points to spend at level 12", {"statmenu": true, "wait": 120}],
			["Ashford Mill", 1.6, 0.45, Vector2.ZERO, "critical hits (Agility 60 for the film)", {"pack": ["skel", "skel", "rat"], "crit": true, "wait": 260}],
			["Coldbrook", 1.6, 0.50, Vector2.ZERO, "a charged heavy blow breaks a Hollow Knight's guard", {"pack": ["knight"], "heavy": true, "guard": true, "wait": 300}],
		]
	if a.size() > 2 and a[2] == "knightgear":
		_film_list = [["Wick's End",3.0,0.47,Vector2.ZERO,"Knight victories",{"outfit":"knights","wait":7600}]]
		for page in ["wear","hero","orders","relic"]:
			_film_list.append(["Wick's End",1.4,0.45,Vector2.ZERO,"Knights "+page,{"loot":"silk","set":"dawn","page":page,"wait":65}])
	if a.size() > 2 and a[2] == "bossgear":
		_film_list = [["Wick's End",3.4,0.47,Vector2.ZERO,"Six boss sets",{"outfit":"sets","wait":7200}]]
		for page in ["wear","hero","hunts"]:
			_film_list.append(["Wick's End",1.4,0.45,Vector2.ZERO,"Hunts "+page,{"loot":"silk","set":"rime","page":page,"wait":65}])
	if a.size() > 2 and a[2] == "outfit":
		_film_list = [["Wick's End",3.0,0.48,Vector2.ZERO,"Armor in motion",{"outfit":true,"wait":3500}]]
	if a.size() > 2 and a[2] == "widowgear":
		_film_list = []
		for page in ["collect","wear","hero","guide"]:
			_film_list.append(["Wick's End",1.4,0.45,Vector2.ZERO,"Widowweave "+page,{"loot":"silk","page":page,"wait":65}])
	if a.size() > 2 and a[2] == "loot":
		# Claude, 2026-12-07: gear: a drop's beam, the bag, a piece compared, a town's market at its stall
		_film_list = [
			["Ashford Mill", 1.6, 0.50, Vector2.ZERO, "an Epic piece drops: a beam of its colour, its name", {"loot": "drop", "wait": 110}],
			["Wick's End", 1.4, 0.45, Vector2.ZERO, "the bag: worn gear first, rarity colours", {"loot": "bag", "wait": 110}],
			["Wick's End", 1.4, 0.45, Vector2.ZERO, "a piece compared with what is worn", {"loot": "item", "wait": 110}],
			["Last Bell", 1.4, 0.45, Vector2.ZERO, "Last Bell's market at a stall: sell, buy gear", {"loot": "market", "wait": 200}],
		]
	if a.size() > 2 and a[2] == "calling":
		# Claude, 2026-12-10: the five callings: the choice, the Skills page, and each calling at work
		_film_list = [
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "choose your calling", {"ui": "pick", "wait": 100}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the Skills page (N): a Nightwick at level 14", {"ui": "skills", "wait": 100}],
			["Wick's End", 2.0, 0.42, Vector2.ZERO, "Sellsword: Whirlwind", {"pack": ["skel", "skel", "rat", "rat", "wolf"], "calling": "sellsword", "skill": "whirlwind", "at": 80, "frames": 50}],
			["Lanternmoss", 2.0, 0.86, Vector2.ZERO, "Emberkin: Meteor, at night", {"pack": ["shade", "skel", "rat", "bat"], "calling": "emberkin", "skill": "meteor", "at": 110, "frames": 80}],
			["Thornwall Keep", 2.0, 0.58, Vector2.ZERO, "Lampwright: Dawnbreak", {"pack": ["knight", "skel", "shade"], "calling": "lampwright", "skill": "dawnbreak", "at": 80, "frames": 40}],
			["Gallowsport", 2.0, 0.9, Vector2.ZERO, "Nightwick: Flurry of knives, at night", {"pack": ["cultist", "rat", "skel"], "calling": "nightwick", "skill": "flurry", "at": 80, "frames": 34}],
			["Briarhome", 2.0, 0.50, Vector2.ZERO, "Ashbow: Barrage, the hound at heel", {"pack": ["rat", "rat", "skel", "skel", "wolf"], "calling": "ashbow", "skill": "barrage", "pre": "hound", "at": 80, "frames": 46}],
		]
	if a.size() > 2 and a[2] == "forage":
		# Claude, 2026-12-10: between fights (forage.gd): herbs and ore, the camp, a treasure map
		_film_list = [
			["Wick's End", 2.0, 0.45, Vector2.ZERO, "herb patches and ore veins: walk over them", {"forage": "patches", "wait": 60}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the camp (Y): brew, hone, cook, ward", {"forage": "camp", "wait": 60}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "a treasure map: the line under the clock, the X on the ground", {"forage": "map", "wait": 60}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the anvil at camp: temper, reforge, break down", {"forage": "anvil", "wait": 60}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "gems at the anvil: set, prise out, fuse", {"forage": "gems", "wait": 60}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the bag: a piece's sockets on its line", {"forage": "bag", "wait": 60}],
		]
	if a.size() > 2 and a[2] == "roamer":
		# Claude, 2026-12-10: the lord that walks the land (roamer.gd): the rumour of it, then the lord itself
		_film_list = [
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "a lord walks the land: the line under the clock", {"roamer": "far", "wait": 110}],
			["Briarhome", 1.6, 0.45, Vector2.ZERO, "the lord in the flesh", {"roamer": "near", "wait": 150}],
			["Briarhome", 1.6, 0.45, Vector2.ZERO, "it fights", {"roamer": "near", "wait": 330}],
		]
	if a.size() > 2 and a[2] == "fish":
		# Claude, 2026-12-10: fishing (fish.gd): the line out, the bite, a catch landed, the camp's lines for it
		_film_list = [
			["Gallowsport", 1.6, 0.45, Vector2.ZERO, "the line is out", {"fish": "wait", "wait": 110}],
			["Gallowsport", 1.6, 0.45, Vector2.ZERO, "the bite: strike now", {"fish": "bite", "wait": 110}],
			["Gallowsport", 1.6, 0.45, Vector2.ZERO, "a catch landed", {"fish": "catch", "wait": 110}],
			["Gallowsport", 1.6, 0.45, Vector2.ZERO, "the camp by water", {"fish": "camp", "wait": 110}],
		]
	if a.size() > 2 and a[2] == "hunt":
		# Claude, 2026-12-10: hunts by tracks (hunt.gd): the first sign, the trail, the beast asleep, the ambush
		_film_list = [
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "tracks: the sign and the line under the clock", {"hunt": "sign", "wait": 110}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the trail of prints to the next sign", {"hunt": "trail", "wait": 110}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the beast asleep at the trail's end", {"hunt": "beast", "wait": 70}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the ambush", {"hunt": "ambush", "wait": 200}],
		]
	if a.size() > 2 and a[2] == "joint":
		# Claude, 2026-12-10: joint moves (joint.gd): the two who walk with you make each kind in turn
		_film_list = [
			["Briarhome", 2.0, 0.50, Vector2.ZERO, "Boost (a slam that stuns) and Lit blade", {"joint": ["melee", "healer"], "wait": 80}],
			["Briarhome", 2.0, 0.50, Vector2.ZERO, "Volley and Hex", {"joint": ["archer", "hex"], "wait": 84}],
			["Briarhome", 2.0, 0.50, Vector2.ZERO, "Shield wall and Twin strike", {"joint": ["tank", "fast"], "wait": 80}],
		]
	if a.size() > 2 and a[2] == "boot":
		# Claude, 2026-12-10: the start by way of the title (title.gd): one look at the world that is built after it
		_film_list = [["Wick's End", 1.6, 0.45, Vector2.ZERO, "the world, built after the title let go", {"music": "town", "wait": 120}]]
	if a.size() > 2 and a[2] == "music":
		# Claude, 2026-12-10: the music (music.gd): each loop where it belongs; its name and loudness are written top left
		_film_list = [
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "in a town: the town loop", {"music": "town", "wait": 240}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "out on the land by day: the day loop", {"music": "day", "away": 70, "wait": 240}],
			["Wick's End", 1.6, 0.95, Vector2.ZERO, "the same land by night: the night loop", {"music": "night", "away": 70, "wait": 240}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "three foes on you: the battle loop", {"music": "battle", "away": 70, "foes": 3, "wait": 240}],
		]
	if a.size() > 2 and a[2] == "siege":
		# Claude, 2026-12-10: night sieges (siege.gd): the bells, a wave, the captain
		_film_list = [
			["Briarhome", 1.6, 0.45, Vector2.ZERO, "the bells ring", {"siege": "bells", "wait": 110}],
			["Briarhome", 1.6, 0.45, Vector2.ZERO, "a wave in the streets", {"siege": "wave", "wait": 260}],
			["Briarhome", 1.6, 0.45, Vector2.ZERO, "the last wave and its captain", {"siege": "captain", "wait": 260}],
		]
	if a.size() > 2 and a[2] == "weather":
		# Claude, 2026-12-10: the sky (weather.gd): rain, ashfall, fog, a storm and its lightning
		_film_list = [
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "rain", {"weather": "rain", "wait": 90}],
			["Briarhome", 1.6, 0.45, Vector2.ZERO, "ashfall", {"weather": "ash", "wait": 90}],
			["Gallowsport", 1.6, 0.45, Vector2.ZERO, "fog", {"weather": "fog", "wait": 90}],
			["Thornwall Keep", 1.6, 0.6, Vector2.ZERO, "a storm", {"weather": "storm", "wait": 100}],
			["Thornwall Keep", 1.6, 0.6, Vector2.ZERO, "the circle, then the bolt (in the wild they fall by themselves)", {"weather": "bolt", "wait": 66}],
		]
	if a.size() > 2 and a[2] == "pit":
		# Claude, 2026-12-10: the Ember Pit (dungeon.gd): the travel menu's first line, a wave, the breath after it
		_film_list = [
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the travel menu (T): the Ember Pit is always there", {"play": "travel", "wait": 100}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "before the steps down: a rank, and a wager", {"play": "pitmenu", "wait": 100}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the Ember Pit: wave 1", {"pit": "wave", "wait": 500}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the Ember Pit: a wave beaten, a breath before the next", {"pit": "beaten", "wait": 700}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the Ember Pit: wave 5, an elite leads", {"pit": "five", "wait": 700}],
		]
	if a.size()>2 and a[2]=="myths":
		_film_list=preload("res://myth_film.gd").shots()
	if a.size()>2 and a[2]=="abyss":
		_film_list=preload("res://abyss_film.gd").shots()
	if a.size()>2 and a[2]=="wicktalk":
		_film_list=preload("res://wick_film.gd").shots()
	if a.size()>2 and a[2]=="depths":
		_film_list=preload("res://depth_film.gd").shots()
	if a.size()>2 and a[2]=="lamps":
		_film_list=preload("res://lantern_film.gd").shots()
	if a.size()>2 and a[2] in ["dawncheck","dawnfilm"]:
		_film_list=load("res://dawn_film.gd").shots(a[2]=="dawnfilm")
		music.film_on=true
	if a.size()>2 and a[2]=="wild":
		_film_list=load("res://wild_film.gd").shots()
	if a.size()>2 and a[2]=="homestead":
		_film_list=load("res://homestead_film.gd").shots()
	if a.size()>2 and a[2]=="rays":
		_film_list=load("res://rays_film.gd").shots()
		music.film_on=true
	if a.size() > 2 and a[2] == "bellwater":
		_film_list = load("res://bell_film.gd").shots()
	if a.size() > 2 and a[2] == "city":
		# Claude, 2026-12-10: Solmere, the Sunlit City: the ship there, its streets by day and night, its rooms, people and pets
		_film_list = [
			["Gallowsport", 1.4, 0.45, Vector2.ZERO, "a pier's menu: the first line is the ship to Solmere", {"city": "sailmenu", "wait": 170}],
			["Gallowsport", 2.0, 0.45, Vector2.ZERO, "the ship comes in: Solmere's quay", {"city": "arrive", "wait": 170}],
			["Gallowsport", 1.0, 0.50, Vector2.ZERO, "the Grand Plaza from further up", {"city": "at", "to": [56.0, 52.4], "wait": 110}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the plaza: the fountain, the Lamplighter, the stalls", {"city": "at", "to": [58.0, 45.0], "wait": 110}],
			["Gallowsport", 2.0, 0.90, Vector2.ZERO, "the plaza at night, lamps lit", {"city": "at", "to": [58.0, 45.0], "wait": 110}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Garden Row and the Sun Gate road", {"city": "at", "to": [22.0, 16.6], "wait": 110}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the palace court", {"city": "at", "to": [56.0, 24.0], "wait": 110}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the drill yard: hit a dummy, the count begins", {"city": "at", "to": [89.0, 46.2], "do": "drill", "wait": 150}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Gilded Hearth: the common room", {"city": "room", "room": ["inn", "hall"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "upstairs: the guest rooms", {"city": "room", "room": ["inn", "rooms"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the top floor: the Sun Suite", {"city": "room", "room": ["inn", "suite"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Marigold, the hostess: rooms, meals, a quest", {"city": "room", "room": ["inn", "hall"], "do": "talk:marigold", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Sunguard barracks: the mess hall", {"city": "room", "room": ["barracks", "mess"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the bunk room", {"city": "room", "room": ["barracks", "bunks"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Sergeant Maren: the Sunguard's missions and ranks", {"city": "room", "room": ["barracks", "mess"], "do": "talk:maren", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Wayfarers' Lodge", {"city": "room", "room": ["guild", "hall"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Lodge's job board", {"city": "room", "room": ["guild", "hall"], "do": "use:sol:board", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Menagerie: pets for sale", {"city": "room", "room": ["menagerie", "shop"], "do": "talk:pia", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "a pet at your heel in the street", {"city": "at", "to": [30.0, 68.4], "do": "pet", "walk": Vector2(1, 0), "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the pets' page", {"city": "at", "to": [30.0, 68.4], "do": "petmenu", "wait": 110}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Temple of Dawn", {"city": "room", "room": ["temple", "nave"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Palace of the Sun", {"city": "room", "room": ["palace", "hall"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Captain Hale: the ship home", {"city": "at", "to": [57.0, 76.0], "do": "use:sol:ship", "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the journal in Solmere", {"city": "at", "to": [57.0, 76.0], "do": "journal", "wait": 110}],
			["Gallowsport", 1.4, 0.45, Vector2.ZERO, "and home again: set ashore at Gallowsport", {"city": "leave", "wait": 150}],
		]
	if a.size() > 2 and a[2] == "lumen":
		# Claude, 2026-12-11: Lumenhollow, the City Below: the barge there, its streets, lake and parks, its rooms, people and houses
		var lu := {"which": "lumen"}
		_film_list = [
			["Gallowsport", 1.4, 0.45, Vector2.ZERO, "a pier's menu: the barge to Lumenhollow", {"city": "sailmenu", "wait": 170}],
			["Gallowsport", 2.0, 0.45, Vector2.ZERO, "the barge comes in: Lumenhollow's dock", {"city": "arrive", "which": "lumen", "wait": 170}],
			["Gallowsport", 1.0, 0.50, Vector2.ZERO, "Hollow Way, up to Lantern Square", {"city": "at", "to": [45.5, 58.0], "wait": 110}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Lantern Square: the font, the statue, the stalls", {"city": "at", "to": [45.5, 46.6], "wait": 110}],
			["Gallowsport", 2.0, 0.92, Vector2.ZERO, "Lantern Square at night", {"city": "at", "to": [45.5, 46.6], "wait": 110}],
			["Gallowsport", 1.0, 0.50, Vector2.ZERO, "the Mirrormere from the causeway", {"city": "at", "to": [62.0, 45.0], "wait": 110}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Shrine of the First Lamp on its island", {"city": "at", "to": [76.0, 47.6], "wait": 110}],
			["Gallowsport", 1.4, 0.50, Vector2.ZERO, "Crystal Row", {"city": "at", "to": [60.0, 30.4], "wait": 110}],
			["Gallowsport", 1.4, 0.50, Vector2.ZERO, "the Lamphall and its court", {"city": "at", "to": [45.5, 17.0], "wait": 110}],
			["Gallowsport", 1.4, 0.50, Vector2.ZERO, "Glowcap Park: the pond, the gazebo", {"city": "at", "to": [20.0, 15.6], "wait": 110}],
			["Gallowsport", 1.4, 0.50, Vector2.ZERO, "the Glimmerwood", {"city": "at", "to": [26.6, 60.0], "wait": 110}],
			["Gallowsport", 1.4, 0.50, Vector2.ZERO, "Low Street: the Deepwatch Keep, a patrol", {"city": "at", "to": [80.0, 73.4], "wait": 110}],
			["Gallowsport", 1.4, 0.50, Vector2.ZERO, "the Great Lift's yard and Lampwick Lane", {"city": "at", "to": [100.0, 17.4], "wait": 110}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "a house for sale: the board by its door", {"city": "at", "to": [25.7, 30.6], "wait": 110}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Counting House: Reeve Pell", {"city": "room", "which": "lumen", "room": ["bank", "floor"], "do": "talk:reeve", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Reeve's ledger: every house and its price", {"city": "room", "which": "lumen", "room": ["bank", "floor"], "do": "call:estates_menu", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "a house bought, furnished and let: its page", {"city": "room", "which": "lumen", "room": ["bank", "floor"], "do": "estate:slate:let:2", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Slate House now: its sign", {"city": "at", "to": [25.7, 30.6], "wait": 110}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "inside a house that is your home, well furnished", {"city": "room", "which": "lumen", "room": ["home_moss", "room"], "pre": "estate:moss:home:2", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Mirrormere Manor, richly furnished: the hall", {"city": "room", "which": "lumen", "room": ["home_manor", "hall"], "pre": "estate:manor:empty:3", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Capstool Inn", {"city": "room", "which": "lumen", "room": ["inn", "hall"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Madam Sorrel: tea, beds, a quest", {"city": "room", "which": "lumen", "room": ["inn", "hall"], "do": "talk:sorrel", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Mirrormere Table", {"city": "room", "which": "lumen", "room": ["table", "hall"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Chef Tibalt's bill of fare", {"city": "room", "which": "lumen", "room": ["table", "hall"], "do": "talk:tibalt", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Slurping Eel: Brannoch on the end stool", {"city": "room", "which": "lumen", "room": ["eel", "room"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Brannoch Deepdelve: a companion to win", {"city": "room", "which": "lumen", "room": ["eel", "room"], "do": "talk:brannoch", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Echo Hall: Sela the dancer", {"city": "room", "which": "lumen", "room": ["theatre", "hall"], "do": "talk:sela", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Deepwatch Keep", {"city": "room", "which": "lumen", "room": ["keep", "hall"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Captain Ysolde: the Deepwatch's missions", {"city": "room", "which": "lumen", "room": ["keep", "hall"], "do": "talk:ysolde", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Steamwell Baths", {"city": "room", "which": "lumen", "room": ["baths", "pool"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the glasswrights' shop", {"city": "room", "which": "lumen", "room": ["gem", "shop"], "do": "talk:orla", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Glowstable: beasts for sale", {"city": "room", "which": "lumen", "room": ["stable", "stalls"], "do": "talk:jessa", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Lamphall: Lampmother Enna", {"city": "room", "which": "lumen", "room": ["court", "hall"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Shrine of the First Lamp", {"city": "room", "which": "lumen", "room": ["shrine", "nave"], "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Ferryman Noll: the barge home", {"city": "at", "which": "lumen", "to": [45.5, 79.6], "do": "use:lum:barge", "wait": 120}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the journal in Lumenhollow", {"city": "at", "which": "lumen", "to": [45.5, 76.0], "do": "journal", "wait": 110}],
			["Gallowsport", 1.4, 0.45, Vector2.ZERO, "and up again: set ashore at Gallowsport", {"city": "leave", "wait": 150}],
		]
		for row in _film_list:
			if str(row[5].get("city", "")) == "at":
				row[5].merge(lu)
	if a.size() > 2 and a[2] == "lumcheck":
		# Claude, 2026-12-11: the things not yet tried: houses and rent, every quest to its end, the companions, save and load,
		# riding in a city, every door walked to with the real hero, the Great Lift. Results are the "LC ..." lines in the log.
		var lw := {"city": "arrive", "which": "lumen", "wait": 60}
		_film_list = [
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "arrived in Lumenhollow", lw],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "houses: buy, let, rent, collect", {"lc": "houses", "wait": 400}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "all twelve quests to their end", {"lc": "quests", "wait": 9000}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the companions", {"lc": "companions", "wait": 400}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "save and load", {"lc": "save", "wait": 400}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "riding in the streets", {"lc": "ride", "wait": 1200}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "every door, walked to", {"lc": "doors", "wait": 14000}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the shrine's door, outside, by day", {"city": "at", "which": "lumen", "to": [75.5, 49.0], "wait": 110}],
			["Gallowsport", 2.0, 0.92, Vector2.ZERO, "the shrine's door, outside, at night", {"city": "at", "which": "lumen", "to": [75.5, 49.0], "wait": 110}],
			["Gallowsport", 3.0, 0.92, Vector2.ZERO, "the shell beetle by night: its glow", {"city": "at", "which": "lumen", "to": [45.5, 46.6], "do": "mount:beetle", "wait": 130}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "the Great Lift", {"lc": "lift", "wait": 400}],
		]
	if a.size() > 2 and a[2] == "lumclear":                # Claude, 2026-12-11: just the clear-a-place errand, to look at it alone
		_film_list = [
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "arrived in Lumenhollow", {"city": "arrive", "which": "lumen", "wait": 60}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "an errand to clear a place: down, the keeper falls", {"lc": "errand", "kind": "clear_dungeon", "real": true, "wait": 20000}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "a second errand to clear a place (the first one's place skipped)", {"lc": "errand", "kind": "clear_dungeon", "real": true, "skip": ["Saltgrave Sea Caves"], "wait": 20000}],
		]
	if a.size() > 2 and a[2] == "lumkill":
		# Claude, 2026-12-11: what lumcheck could not do: the errands finished by really killing (the hero's own blade), the Star Well
		# reached on foot, Corvin walking in the party, every part of the save reloaded, the phone's Mount button tapped.
		var lk := {"city": "arrive", "which": "lumen", "wait": 60}
		_film_list = [
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "arrived in Lumenhollow", lk],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "every quest again, the errands by real kills, the Star Well on foot", {"lc": "quests", "real": true, "wait": 60000}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "an errand to hunt: the foes come, the blade fells them", {"lc": "errand", "kind": "hunt_many", "real": true, "wait": 20000}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "an errand to clear a place: down, the keeper falls", {"lc": "errand", "kind": "clear_dungeon", "real": true, "wait": 20000}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "Corvin walks with you", {"lc": "corvin", "wait": 900}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "every part of the save reloaded", {"lc": "save2", "wait": 400}],
			["Gallowsport", 2.0, 0.45, Vector2.ZERO, "the phone's Mount button: no beast, no button", {"lc": "touch0", "wait": 300}],
			["Gallowsport", 2.0, 0.45, Vector2.ZERO, "the phone's Mount button, tapped: in the saddle", {"lc": "touch1", "wait": 300}],
			["Gallowsport", 2.0, 0.45, Vector2.ZERO, "the phone's Mount button, tapped again: down", {"lc": "touch2", "wait": 300}],
		]
	if a.size() > 2 and a[2] == "ride":
		# Claude, 2026-12-11: mounts, in the open: each beast under the saddle, a charge, the beast left waiting, the pages
		_film_list = [["Wick's End", 1.6, 0.45, Vector2.ZERO, "an inn's stable: beasts for sale", {"ride": "", "do": "stable", "where": "world", "wait": 100}]]
		for mid in ["horse", "grey", "ram", "wolf", "lizard", "beetle", "stag"]:
			_film_list.append(["Wick's End", 2.4, 0.45, Vector2.ZERO, "in the saddle: %s" % mid, {"ride": mid, "away": 9, "wait": 120}])
		_film_list.append_array([
			["Wick's End", 2.4, 0.45, Vector2.ZERO, "riding left: the beast turns with you", {"ride": "horse", "away": 9, "dir": Vector2(-1, 0), "wait": 120}],
			["Wick's End", 2.4, 0.45, Vector2.ZERO, "riding up the screen", {"ride": "grey", "away": 9, "dir": Vector2(0, -1), "wait": 110}],
			["Wick's End", 2.0, 0.45, Vector2.ZERO, "the charge: a run-up, then J", {"ride": "ram", "away": 9, "do": "charge", "wait": 240}],
			["Wick's End", 2.0, 0.45, Vector2.ZERO, "down from the saddle: the beast waits where you left it", {"ride": "horse", "away": 9, "do": "stand", "wait": 170}],
			["Wick's End", 2.0, 0.90, Vector2.ZERO, "the shell beetle's glow at night", {"ride": "beetle", "away": 9, "wait": 120}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the mounts' page (O, then Mounts)", {"ride": "horse", "do": "menu", "wait": 100}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "no beast goes indoors", {"ride": "horse", "do": "indoors", "wait": 150}],
		])
	if a.size() > 2 and a[2] == "chasm":
		# Claude, 2026-12-11: the pits in a dungeon's floor: one seen, one fallen into, a foe thrown in, a dash across
		_film_list = [
			["The Rat Warrens", 1.6, 0.55, Vector2.ZERO, "a pit in the floor, lit from below", {"dun": "chasm", "want": "dungeon", "need": "chasm", "wait": 1200}],
			["The Rat Warrens", 2.0, 0.55, Vector2.ZERO, "walk into it: you fall, and climb out bruised", {"dun": "fall", "want": "dungeon", "need": "chasm", "wait": 500}],
			["The Rat Warrens", 2.0, 0.55, Vector2.ZERO, "a heavy blow throws a foe in", {"dun": "throw", "want": "dungeon", "need": "chasm", "wait": 1100}],
			["The Rat Warrens", 2.0, 0.55, Vector2.ZERO, "a dash carries you over: in the air", {"dun": "leap", "want": "dungeon", "need": "chasm", "wait": 700}],
			["The Rat Warrens", 2.0, 0.55, Vector2.ZERO, "a dash carries you over: landed, unhurt", {"dun": "leapt", "want": "dungeon", "need": "chasm", "wait": 900}],
		]
	if a.size() > 2 and a[2] == "foes":
		# Claude, 2026-12-10: the foes with a job of their own (critter.gd), each caught in its warning
		_film_list = [
			["Wick's End", 2.0, 0.42, Vector2.ZERO, "a shieldbearer and two bone archers: the arrow's line is painted", {"pack": ["bulwark", "bowman", "bowman"], "watch": true, "idle": true, "wait": 300}],
			["Lanternmoss", 2.0, 0.50, Vector2.ZERO, "an ash sapper lobs a bomb; a gloam mender heals its kin", {"pack": ["sapper", "mender", "skel", "rat"], "watch": true, "wait": 300}],
			["Thornwall Keep", 2.0, 0.58, Vector2.ZERO, "a dire wolf paints its charge; a broodmother", {"pack": ["charger", "brood"], "watch": true, "idle": true, "wait": 300}],
			["Gallowsport", 2.0, 0.50, Vector2.ZERO, "a gravecaller, and a chest that is not a chest", {"pack": ["caller", "mimic"], "watch": true, "idle": true, "wait": 300}],
			["Briarhome", 2.0, 0.50, Vector2.ZERO, "a marked foe: an elite with a name", {"pack": ["skel", "wolf"], "mark": true, "watch": true, "idle": true, "wait": 300}],
		]
	if a.size() > 2 and a[2] == "teach":
		# Claude, 2026-12-09: the opening card, the first steps, a tip, the help page
		_film_list = [
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "a new game: the story card", {"teach": "card1", "wait": 90}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the controls card", {"teach": "card2", "wait": 90}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "first steps, and a tip", {"teach": "steps", "wait": 140}],
			["Wick's End", 1.6, 0.45, Vector2.ZERO, "the help pages (F1)", {"teach": "help", "wait": 90}],
		]
	if a.size()>2 and a[2]=="lords":
		_film_list=[]
		for dest in ["The Sunken Forges","The Drowned Bell","The Ice Caves","Gravewatch"]:
			_film_list.append([dest,1.65,0.45,Vector2.ZERO,dest,{"dun":"trial","wait":4500,"want":"crypt" if dest=="Gravewatch" else "dungeon"}])
	if a.size() > 2 and a[2] == "widow":
		_film_list = [[Dungeon.Widow.CAVE, 2.0, 0.5, Vector2.ZERO, "the Brine Widow", {"dun":"widow","wait":9000}]]
	if a.size() > 2 and a[2] == "feel":                      # Claude, 2026-12-11: (Sir: "the player combat looks very dull stiff") a strip of the combo
		_film_list = [
			["Wick's End", 2.5, 0.50, Vector2.ZERO, "the hero's combo, frame by frame", {"feel": 1, "wait": 2400}],
			["Wick's End", 2.5, 0.50, Vector2.ZERO, "the heavy blow, frame by frame", {"feel": 2, "wait": 2400}],
			["Wick's End", 2.5, 0.50, Vector2.ZERO, "light blows facing the viewer", {"feel": 3, "dx": 0.0, "dy": 1.0, "wait": 2400}],
			["Wick's End", 2.5, 0.50, Vector2.ZERO, "light blows facing away", {"feel": 4, "dx": 0.0, "dy": -1.0, "wait": 2400}],
		]
	if a.size() > 2 and a[2] == "touch":
		# Claude, 2026-12-07: the phone controls over the game
		_film_list = [
			["Wick's End", 2.0, 0.45, Vector2.ZERO, "phone controls on a town road", {"touch": "idle", "wait": 90}],
			["Briarhome", 2.0, 0.55, Vector2.ZERO, "a thumb on the stick, walking", {"touch": "stick", "wait": 120}],
			["Lanternmoss", 2.0, 0.86, Vector2.ZERO, "at night in the Mirewood", {"touch": "stick", "wait": 120}],
		]
	if a.size() > 2 and a[2] == "dragon":
		# Hoarwing at Rimecrown Keep: each shot sets her up, forces a move, and snaps it at its moment
		_film_list = [
			["Rimecrown Keep", 1.4, 0.40, Vector2.ZERO, "Hoarwing asleep on her nest", {"dragon": "sleep", "hero": Vector2(0, 12), "wait": 90}],
			["Rimecrown Keep", 1.4, 0.42, Vector2.ZERO, "she wakes with a roar", {"dragon": "wake", "hero": Vector2(2, 6)}],
			["Rimecrown Keep", 1.4, 0.44, Vector2.ZERO, "Rime Lane: the breath's warning on the ground", {"dragon": "lane", "hero": Vector2(7, 3), "snap": "tell", "at": 0.8}],
			["Rimecrown Keep", 1.4, 0.46, Vector2.ZERO, "the frost breath, leaving ice", {"dragon": "lane", "hero": Vector2(7, 3), "snap": "act", "at": 0.6, "wait": 480}],
			["Rimecrown Keep", 1.4, 0.48, Vector2.ZERO, "Tail Scythe", {"dragon": "tail", "hero": Vector2(-3, 1), "snap": "tell", "at": 0.5}],
			["Rimecrown Keep", 1.4, 0.80, Vector2.ZERO, "phase 2 at dusk: Eave Shake (icicles)", {"dragon": "eave", "hp": 0.55, "hero": Vector2(5, 3), "snap": "tell", "at": 0.85}],
			["Rimecrown Keep", 1.4, 0.82, Vector2.ZERO, "Wing Chill (a gust that shoves, no harm)", {"dragon": "gust", "hp": 0.55, "hero": Vector2(3, 1), "snap": "act", "at": 0.08}],
			["Rimecrown Keep", 1.4, 0.90, Vector2.ZERO, "Rimefall: hide in the shade of her wing", {"dragon": "rimefall", "hp": 0.24, "hero": Vector2(4, 4), "snap": "tell", "at": 0.75}],
			["Rimecrown Keep", 1.4, 0.92, Vector2.ZERO, "mercy: she curls round her eggs", {"dragon": "curl", "hp": 0.14, "hero": Vector2(2, 2), "wait": 320}],
		]
	DirAccess.make_dir_recursive_absolute(_shots_dir)


func _film_step(_delta: float) -> void:
	if _film_wait > 0 and _film_i >= 0 and _film_list[_film_i].size() > 5:
		if _film_fight(_film_list[_film_i][5]):
			_film_wait = 1                             # the moment the shot is for: take the picture now
	if _film_wait > 0:
		_film_wait -= 1
		_fps_acc.append(Engine.get_frames_per_second())
		if _film_wait == 40 and _film_i >= 0 and _film_list[_film_i].size() <= 5:
			hero.set_move_input(Vector2.ZERO)
		if _film_wait == 0 and _film_i >= 0:
			_film_snap()
		return
	_film_i += 1
	if _room != null:
		_leave()
	if _dun != null:
		_leave_dungeon()
	play.film("close")
	events.film_reset()
	if cut != null:                                 # Claude, 2026-12-07
		cut.stop()
	if story != null:
		story.active = false
		if story.foe != null and is_instance_valid(story.foe):
			story.foe.queue_free()
		story.foe = null
		story._foe_out = false
	if people != null:                              # Claude, 2026-12-07
		people.film_reset()
	_film_t = 0
	_film_phase = 0
	if _film_i >= _film_list.size():
		print("ED_FILM " + JSON.stringify({"shots": _film_out, "critters": _critters.size()}))
		get_tree().quit()
		return
	var s: Array = _film_list[_film_i]
	var p: Dictionary = world.place(s[0])
	if s.size() > 5 and s[5].get("at") is Array:    # Claude, 2026-12-07: a spot on the map, not a named place ("at" as a number is a fight film's frame)
		p = {"x": float(s[5]["at"][0]), "y": float(s[5]["at"][1])}
	if p.is_empty():
		_film_out.append({"name": s[0], "missing": true})
		return
	var pos := Vector2(p["x"], p["y"])
	var ft: Vector2i = world._free_tile(Vector2i(int(pos.x / T), int(pos.y / T)) + Vector2i(0, 4))
	if ft.x >= 0:
		pos = (Vector2(ft) + Vector2(0.5, 0.5)) * T
	hero.global_position = pos
	hero.velocity = Vector2.ZERO
	pip.global_position = pos + Vector2(-30, 30)
	ione.global_position = pos + Vector2(30, 30)
	cam.zoom = Vector2.ONE * float(s[1])
	cam.reset_smoothing()
	day_t = float(s[2])
	hero.set_move_input(s[3] * 0.8)
	_fps_acc.clear()
	_film_wait = 150
	for n in _film_pack:
		if is_instance_valid(n):
			n.queue_free()
	_film_pack.clear()
	play.sheet.pick = false                          # Claude, 2026-12-10: the last shot's screen comes down
	play.sheet.open = false
	if s.size() > 5 and s[5].has("ui"):              # the calling's two screens
		_film_wait = int(s[5].get("wait", 100))
		combat.level = 14
		if s[5]["ui"] == "pick":
			play.calling.id = ""
			play.sheet.pick_calling(true)
			play.sheet.pick_i = 1
		else:
			play.calling.choose("nightwick")
			for sk in ["shadowstep", "shadowstep", "shadowstep", "snuff", "hamstring", "hamstring", "caltrops"]:
				play.calling.learn(sk)
			play.calling.pick_twist(1)
			play.sheet.show("skills")
			play.sheet.srow = 0
	elif s.size() > 5 and s[5].has("dragon"):
		_film_dragon_setup(s[5], pos)
	elif s.size() > 5 and (s[5].has("inside") or s[5].has("door") or s[5].has("dun") or s[5].has("lord") or s[5].has("pit") or s[5].has("city")):
		_film_wait = int(s[5].get("wait", 400))
	elif s.size() > 5 and s[5].has("ride"):           # Claude, 2026-12-11
		_film_wait = int(s[5].get("wait", 120))
	elif s.size() > 5 and s[5].has("forage"):         # Claude, 2026-12-10
		_film_wait = int(s[5].get("wait", 60))
		play.forage.film(str(s[5]["forage"]))
	elif s.size() > 5 and s[5].has("fish"):           # Claude, 2026-12-10
		_film_wait = int(s[5].get("wait", 110))
		play.fish.film(str(s[5]["fish"]))
	elif s.size() > 5 and s[5].has("hunt"):           # Claude, 2026-12-10
		_film_wait = int(s[5].get("wait", 110))
		combat.hp_max = 2000.0
		combat.hp = 2000.0
		hunt.film(str(s[5]["hunt"]))
	elif s.size() > 5 and s[5].has("joint"):          # Claude, 2026-12-10: foes, the rally, then each companion's move
		_film_wait = int(s[5].get("wait", 80))
		combat.hp_max = 2000.0
		combat.hp = 1200.0
		for k in 4:
			var je = _spawn_enemy("skel", hero.global_position + Vector2(84 + 40 * (k % 2), -45 + 30 * k), 3)
			if je != null:
				_film_pack.append(je)
		combat.rally_t = 6.0                           # (the moves themselves are made 14 frames before the picture: _film_fight)
	elif s.size() > 5 and s[5].has("music"):          # Claude, 2026-12-10
		_film_wait = int(s[5].get("wait", 240))
		combat.hp_max = 2000.0
		combat.hp = 2000.0
		music.film_on = true
		if int(s[5].get("away", 0)) > 0:               # out past the town's edge
			var wt: Vector2i = world._free_tile(Vector2i(int(pos.x / T), int(pos.y / T)) + Vector2i(int(s[5]["away"]), 0))
			if wt.x >= 0:
				hero.global_position = (Vector2(wt) + Vector2(0.5, 0.5)) * T
				pip.global_position = hero.global_position + Vector2(-30, 30)
				ione.global_position = hero.global_position + Vector2(30, 30)
				cam.reset_smoothing()
		for k in int(s[5].get("foes", 0)):
			var fe = _spawn_enemy("rat", hero.global_position + Vector2(110 + 40 * k, -30 + 30 * k), 3)
			if fe != null:
				_film_pack.append(fe)
				if fe.has_method("engage"):
					fe.engage()
	elif s.size() > 5 and s[5].has("siege"):          # Claude, 2026-12-10
		_film_wait = int(s[5].get("wait", 110))
		combat.hp_max = 2000.0
		combat.hp = 2000.0
		siege.film(str(s[5]["siege"]))
	elif s.size() > 5 and s[5].has("roamer"):         # Claude, 2026-12-10
		_film_wait = int(s[5].get("wait", 110))
		combat.hp_max = 2000.0
		combat.hp = 2000.0
		roamer.film(str(s[5]["roamer"]))
	elif s.size() > 5 and s[5].has("weather"):        # Claude, 2026-12-10
		_film_wait = int(s[5].get("wait", 90))
		play.weather._film = true
		if str(s[5]["weather"]) == "bolt":
			play.weather.set_now("storm")
			play.weather._bolt_t = 99.0
			play.weather.strike(hero.global_position + Vector2(90, 10), 1.0)
		else:
			play.weather.set_now(str(s[5]["weather"]))
			play.weather._bolt_t = 0.9 if str(s[5]["weather"]) == "storm" else 99.0
	elif s.size() > 5 and s[5].has("look"):
		_film_wait = int(s[5].get("wait", 70))
	elif s.size() > 5 and s[5].has("sail"):
		_film_wait = int(s[5].get("wait", 200))
	elif s.size() > 5 and s[5].has("base"):
		_film_wait = int(s[5].get("wait", 200))
		combat.level = 14
	elif s.size() > 5 and s[5].has("loot"):
		_film_wait = int(s[5].get("wait", 120))
		combat.level = 14
		if s[5]["loot"]=="silk": # Film fixture only, no live rewards.
			var kit = play.loot
			kit.bag.clear()
			for slot in ["weapon","charm"]:
				kit.worn[slot] = kit.make(33,"boss",slot,3)
			if s[5].get("set","")=="dawn": kit.worn.weapon=kit.Sets.weapon("dawn",33)
			for slot in kit.SILK:
				kit.worn[slot]={}
				var piece: Dictionary = kit.Sets.piece(s[5].get("set","widow"),slot,33)
				kit.bag.append(piece)
				if not (s[5]["page"]=="collect" and slot=="helmet"): kit.wear(piece)
			for slot in kit.SILK:
				kit.bag.append(kit.make(26,"foe",slot,2))
			play.sheet.show("hero" if s[5]["page"]=="hero" else "bag")
			play.sheet.cell = play.sheet.COLS if s[5]["page"]=="collect" else 2
			if s[5]["page"]=="relic": play.sheet.cell=0
			if s[5]["page"] in ["guide","hunts","orders"]:
				play.sheet.show("help")
				play.sheet.page={"guide":2,"hunts":3,"orders":4}[s[5]["page"]]
		elif s[5]["loot"] in ["bag", "item"]:
			play.loot.bag.clear()
			for r in [4, 3, 2, 2, 1, 1, 0, 3]:
				play.loot.bag.append(play.loot.make(12 + randi() % 4, "foe", "", r))
			for sl in ["weapon", "armour", "charm"]:
				play.loot.worn[sl] = play.loot.make(12, "foe", sl, 2)
			play.loot.apply()
			play.bag_screen()                         # Claude, 2026-12-09: the new bag page
			if s[5]["loot"] == "item":
				play.sheet.cell = play.sheet.COLS
	elif s.size() > 5 and s[5].has("teach"):
		_film_wait = int(s[5].get("wait", 90))
		play.film_teach(str(s[5]["teach"]))
	elif s.size() > 5 and s[5].has("statmenu"):
		_film_wait = int(s[5].get("wait", 120))
		combat.level = 12
		combat.stats = {"might": 6, "vigor": 4, "agility": 5, "spirit": 3, "pack": 2}
		combat.points = 15
		play.stats_menu()
	elif s.size() > 5 and s[5].has("touch"):
		_film_wait = int(s[5].get("wait", 100))
		touch.film_show(Vector2(0.75, -0.45) if s[5]["touch"] == "stick" else Vector2.ZERO)
	elif s.size() > 5 and s[5].has("rift"):
		_film_wait = int(s[5].get("wait", 300))
		events.film_setup(s[5])
	elif s.size() > 5 and s[5].has("play"):
		_film_wait = int(s[5].get("wait", 200))
		play.film_setup(s[5])
	elif s.size() > 5 and s[5].has("story"):         # Claude, 2026-12-07: a 3D story scene, held at one moment
		_film_wait = int(s[5].get("wait", 45))
		cut.play(str(s[5]["story"]), false)
		cut.seek(cut.shot_time(int(s[5].get("shot", 0))))
	elif s.size() > 5 and s[5].has("storyplay"):     # Claude, 2026-12-07: the main story at work
		_film_wait = int(s[5].get("wait", 150))
		combat.level = 30
		combat.hp_max = 3000.0
		combat.hp = 3000.0
		story.active = true
		story.ch = int(s[5].get("ch", 3))
		story._queue.clear()
		story._after.clear()
		story._ask = ""
		story._t = 0.0
		match str(s[5]["storyplay"]):
			"journal":
				play._journal = true
			"scenes":
				for k in ["sunfall", "lamp", "guttering", "warden", "relit", "bell"]:
					story.seen[k] = true
				play.scenes_menu()
	elif s.size() > 5 and s[5].has("people"):        # Claude, 2026-12-07: the towns' people
		_film_wait = int(s[5].get("wait", 220))
		combat.level = 14
		combat.hp_max = 400.0
		combat.hp = 400.0
	elif s.size() > 5:
		var f: Dictionary = s[5]
		_film_wait = int(f.get("wait", 150))
		combat.hp_max = 400.0
		combat.hp = 400.0
		combat.ember = 100.0
		combat.sun = 100.0 if f.get("skill", "") == "sunflare" else 40.0
		_film_cast = {}
		if f.has("calling"):                         # Claude, 2026-12-10: a calling at work, every skill learnt
			combat.level = 30
			play.calling.choose(str(f["calling"]))
			for sk in play.calling.CALLINGS[f["calling"]]["skills"]:
				play.calling.rank[sk] = 1
			combat.sun = 100.0
		for k in combat.cooldowns:
			combat.cooldowns[k] = 0.0
		# Codex, 2026-12-11. Feel spawns its single partner after the
		# camera settles. It has no initial enemy pack.
		var kinds: Array = f.get("pack", [])
		for i in kinds.size():
			var a := TAU * i / kinds.size() + 0.4
			var at := pos + Vector2(cos(a), sin(a) * 0.7) * (150.0 if kinds[i] == "warden" else randf_range(95.0, 135.0))
			var ft2: Vector2i = world._free_tile(Vector2i(int(at.x / T), int(at.y / T)))
			if ft2.x >= 0:
				at = (Vector2(ft2) + Vector2(0.5, 0.5)) * T
			var e = _spawn_enemy(str(kinds[i]), at, 3)
			if f.get("mark", false) and i == 0:           # Claude, 2026-12-10: a marked foe for the picture
				e.level = 22
				mark_elite(e, 4)
			e.engage()
			_film_pack.append(e)
			if f.get("guard", false):                    # Claude, 2026-12-07: its guard nearly worn, for the picture
				e._poise_set = true
				e.poise = 30.0
		combat.stats["agility"] = 60 if f.get("crit", false) else 0
		combat.crits = 0


func _film_dragon_setup(f: Dictionary, keep: Vector2) -> void:
	_film_wait = int(f.get("wait", 220))
	combat.hp_max = 400.0
	combat.hp = 400.0
	combat.ice.clear()
	if _dragon != null and is_instance_valid(_dragon):
		_dragon.queue_free()
	var p: Dictionary = world.place("Rimecrown Keep")
	var nest := _nest_at(Vector2(p["x"], p["y"]) if not p.is_empty() else keep)
	_dragon = _spawn_dragon(nest)
	var hp_share: float = f.get("hp", 1.0)
	_dragon.hp = _dragon.hp_max * hp_share
	_dragon._phase2 = hp_share <= 0.6
	_dragon._phase3 = hp_share <= 0.25
	var mode: String = f["dragon"]
	if mode != "sleep" and mode != "wake":
		_dragon.state = "fight"
		_dragon._st = 0.0
		if mode != "curl" and mode != "rimefall":
			_dragon.force_next = mode
	var hv: Vector2 = f.get("hero", Vector2(0, 6))
	var at := nest + hv * T
	var ft: Vector2i = world._free_tile(Vector2i(int(at.x / T), int(at.y / T)))
	if ft.x >= 0:
		at = (Vector2(ft) + Vector2(0.5, 0.5)) * T
	hero.global_position = at
	hero.set_move_input(Vector2.ZERO)
	pip.global_position = at + Vector2(-30, 30)
	ione.global_position = at + Vector2(30, 30)
	if mode == "rimefall":                       # stand in the wing's shade when the warning shows
		_dragon._face = 1.0 if hv.x >= 0.0 else -1.0
	cam.reset_smoothing()


## the film's autopilot for a dragon shot
func _film_dragon(f: Dictionary) -> bool:
	_region_t = 0.0
	play._banner_t = 0.0
	if _dragon == null or not is_instance_valid(_dragon):
		return _film_wait <= 1
	var d = _dragon
	hero.set_move_input(Vector2.ZERO)
	match str(f["dragon"]):
		"wake":
			return d.state == "roar" and d._st >= 0.95
		"curl":
			if d.state == "curl" and d._calm_t >= 2.6:
				return true
			if d.state == "curl":
				var to: Vector2 = d.position + Vector2(0, 40) - hero.global_position
				hero.set_move_input(to.normalized() * 0.6 if to.length() > 110.0 else Vector2.ZERO)
			return false
		"rimefall":
			if d.state == "tell" and d._move == "rimefall":
				var to: Vector2 = d._safe_at - hero.global_position
				hero.set_move_input(to.normalized() if to.length() > 12.0 else Vector2.ZERO)
	if f.has("snap"):
		var want: String = f["snap"]
		if d.state == want and d._move == str(f["dragon"]):
			var total: float = d._tell_time() if want == "tell" else float(Dragon.MOVES[d._move][1])
			return d._st >= total * float(f["at"])
	return false


## Claude, 2026-12-10: a lord's shot: go to the land's last lair, let the lord come out, take the picture on its warning
func _film_lord(f: Dictionary) -> bool:
	hero.set_move_input(Vector2.ZERO)
	var w := int(f.get("wait", 460))
	var r := int(f["lord"])
	if _film_wait == w - 20:
		for k in _lords:
			if is_instance_valid(_lords[k]):
				_lords[k].queue_free()
		_lords.clear()
		_lord_seen.clear()
		_update_lords(true)
		if _lord_at.has(r):
			var at: Vector2 = _lord_at[r][2]
			var ft: Vector2i = world._free_tile(Vector2i(int(at.x / T), int(at.y / T)) + Vector2i(0, 5))
			hero.global_position = (Vector2(ft) + Vector2(0.5, 0.5)) * T if ft.x >= 0 else at + Vector2(0, 5.0 * T)
			cam.position = hero.global_position
			cam.reset_smoothing()
	elif _film_wait < w - 110 and _film_wait % 20 == 0:   # the land around has streamed in
		_update_lords(true)
	var node = _lords.get(r)
	if node != null and is_instance_valid(node):
		if node.state == "wander":
			node.engage()
		return _film_wait < w - 220 and node.state == "tell" and node._st > 0.25
	return false


## the film's autopilot for a fight shot; true when the picture should be taken now
func _film_fight(f: Dictionary) -> bool:
	if f.has("debrief"): return f.check.scene(self,f,_shots_dir)
	if f.has("myth_test"): return f.myth_test.run(self,f,_shots_dir)
	if f.has("abyss_test"): return f.abyss_test.run(self,f,_shots_dir)
	if f.has("conversation_test"): return f.conversation_test.run(self,f,_shots_dir)
	if f.has("lantern_test"): return f.lantern_test.run(self,f,_shots_dir)
	if f.has("dawnfilm"): return f.dawnfilm.run(self,f,_shots_dir)
	if f.has("range_test"): return f.range_test.run(self,f,_shots_dir)
	if f.has("plot"): return f.plot.run(self,f)
	if f.has("rays"):
		return f.rays.run(self,f,_shots_dir)
	if f.has("outfit"):
		if not f.has("trial"): f.trial = preload("res://outfit_film.gd").new()
		if str(f.outfit)=="knights": return f.trial.knights(self,_shots_dir)
		if str(f.outfit)=="sets": return f.trial.show_sets(self,_shots_dir)
		return f.trial.frame(self,_shots_dir)
	if f.has("story"):                              # Claude, 2026-12-07: the scene holds still; nothing to wait for
		return false
	if f.has("storyplay"):                          # the story runs itself (story.update); the hero stands still
		hero.set_move_input(Vector2.ZERO)
		return false
	if f.has("feel"):                                # Claude, 2026-12-11: the hero's combo, frame by frame
		return _film_feel(f)
	if f.has("dragon"):
		return _film_dragon(f)
	if f.has("inside") or f.has("door"):
		return _film_inside(f)
	if f.has("dun"):
		return _film_dungeon(f)
	if f.has("pit"):
		return _film_pit(f)
	if f.has("lc"):                                 # Claude, 2026-12-11: scripted checks of Lumenhollow (printed as "LC PASS/FAIL ...")
		return _film_lc(f)
	if f.has("city"):                               # Claude, 2026-12-10
		return _film_city(f)
	if f.has("ride"):                               # Claude, 2026-12-11
		return _film_ride(f)
	if f.has("rift"):
		return events.film_frame(f)
	if f.has("lord"):
		return _film_lord(f)
	if f.has("hunt"):                               # Claude, 2026-12-10
		return hunt.film_frame(str(f["hunt"]))
	if f.has("joint"):                              # Claude, 2026-12-10: each companion's move, 14 frames before the picture
		hero.set_move_input(Vector2.ZERO)
		if _film_wait == 14:
			var who := [pip, ione]
			var jfoe = null
			for q in _film_pack:
				if is_instance_valid(q) and not q.dead:
					jfoe = q
					break
			if jfoe != null:
				var roles: Array = f["joint"]
				for k in roles.size():
					play.joint.make(str(roles[k]), who[k % 2], jfoe, Vector2.RIGHT, k)
		return false
	if f.has("look") or f.has("statmenu") or f.has("teach") or f.has("ui") or f.has("forage") or f.has("weather") or f.has("roamer") or f.has("siege") or f.has("fish") or f.has("music"):
		hero.set_move_input(Vector2.ZERO)
		return false
	if f.has("base"):                               # Claude, 2026-12-07: the land, once the houses around have streamed in
		hero.set_move_input(Vector2.ZERO)
		if _film_wait == int(f.get("wait", 200)) - 90:
			hero.global_position = base.centre + Vector2(0, 2.0 * T)
			base.film(f["base"])
			if f["base"] in ["forge", "stash", "mill", "chapel"]:
				hero.global_position = base.film_at({"forge": "forge", "stash": "stash", "mill": "windmill", "chapel": "chapel"}[f["base"]]) + Vector2(0, 36)
			elif f["base"] in ["inside", "night"]:
				hero.global_position = base.film_at("rest") + Vector2(0, 40)
			elif f["base"] in ["built", "menu"]:            # Claude, 2026-12-07: outside, before the door
				hero.global_position = base.film_at("rest") + Vector2(2.0 * T, 6.6 * T)
			elif f["base"] == "chop":
				hero.global_position = base.builder.film_chop()
			cam.position = hero.global_position
			cam.reset_smoothing()
		return false
	if f.has("loot"):
		hero.set_move_input(Vector2.ZERO)
		if f["loot"] == "drop" and _film_wait == 32:
			play.loot.give(play.loot.make(14, "boss", "weapon", 3), hero.global_position + Vector2(70, 10))
		if f["loot"] == "market" and _film_wait == int(f.get("wait", 200)) - 80:
			var best: Array = []
			var bd := 1e12
			for st in _stalls:
				if is_instance_valid(st[1]) and hero.global_position.distance_squared_to(st[0]) < bd:
					bd = hero.global_position.distance_squared_to(st[0])
					best = st
			if not best.is_empty():
				hero.global_position = best[0] + Vector2(0, 30)
				cam.position = hero.global_position
				cam.reset_smoothing()
				play.loot.bag.clear()
				for r in [1, 0, 1, 2]:
					play.loot.bag.append(play.loot.make(30, "foe", "", r))
				play.market_at(best[0])
		return false
	if f.has("sail"):
		hero.set_move_input(Vector2.ZERO)
		if _film_wait == int(f.get("wait", 200)) - 80:     # the piers have streamed in: walk onto the nearest
			var best: Array = []
			var bd := 1e12
			for pr in _piers:
				if is_instance_valid(pr[1]) and hero.global_position.distance_squared_to(pr[0]) < bd:
					bd = hero.global_position.distance_squared_to(pr[0])
					best = pr
			if best.is_empty():
				return false
			hero.global_position = best[0] + Vector2(0, 6)
			pip.global_position = best[0] + Vector2(-34, 30)
			ione.global_position = best[0] + Vector2(34, 30)
			cam.position = hero.global_position
			cam.reset_smoothing()
			play.sail_menu(best[2])
			if f["sail"] == "go":
				play.gold += 1000
				for i in play._menu.size():
					if play._menu[i].size() > 5 and str(play._menu[i][5]) == str(f["to"]):
						play._choose(i)
						break
		return false
	if f.has("touch"):
		hero.set_move_input(Vector2(0.75, -0.45) * 0.8 if f["touch"] == "stick" else Vector2.ZERO)
		return false
	if f.has("play"):
		return play.film_frame(f)
	if f.has("people"):                             # Claude, 2026-12-07
		hero.set_move_input(Vector2.ZERO)
		if _film_wait == int(f.get("wait", 220)) - 60 and people != null:
			people.film(f)
			cam.position = hero.global_position
			cam.reset_smoothing()
		return false
	if f.get("down", false):                        # Claude, 2026-12-07: the moment a zombie lies still
		for e in combat.enemies:
			if is_instance_valid(e) and not e.dead and e.state == "down" and e._st > 0.02:
				return true
	var foe = null
	var bd := 1e9
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead:
			var d: float = e.global_position.distance_to(hero.global_position)
			if d < bd:
				bd = d
				foe = e
	if f.get("crit", false) and combat.crits > 0 and _film_wait < int(f.get("wait", 200)) - 30:
		return true                                # Claude, 2026-12-07: the moment a critical hit lands
	if f.get("guard", false) and foe != null and foe.has_method("is_broken") and foe.is_broken():
		return true
	if f.get("watch", false) and _film_wait < int(f.get("wait", 200)) - 70:   # Claude, 2026-12-10: not before the place has streamed in
		for e in combat.enemies:
			if is_instance_valid(e) and not e.dead and e.state == "tell" and e._st >= e._tell_time() * 0.6:
				return true
	if f.get("idle", false) or foe == null:
		hero.set_move_input(Vector2.ZERO)
	else:
		var to: Vector2 = foe.global_position - hero.global_position
		if to.length() > 48.0:
			hero.set_move_input(to.normalized() * 0.9)
		else:
			hero.set_move_input(Vector2.ZERO)
			if _film_wait % 14 == 0 and not f.get("heavy", false) and not (f.has("calling") and _film_wait <= int(f["at"]) + 64):
				hero.want_attack()
	if f.has("calling"):                            # Claude, 2026-12-10: asked every frame until it starts (a blow in the
		if f.has("pre") and _film_wait <= int(f["at"]) + 50 and _film_wait > int(f["at"]) + 20 and not _film_cast.has("pre"):
			hero.want_skill(str(f["pre"]))             # way would swallow one press)
			if hero.act == str(f["pre"]):
				_film_cast["pre"] = true
		if _film_wait <= int(f["at"]) and not _film_cast.has("skill"):
			hero.want_skill(str(f["skill"]))
			if hero.act == str(f["skill"]):
				_film_cast["skill"] = true
				print("FILM cast ", f["skill"])
	elif f.has("skill") and _film_wait == int(f["at"]):
		hero.want_skill(str(f["skill"]))
	if f.has("frames"):                              # the picture so many frames after the cast
		return _film_wait == int(f["at"]) - int(f["frames"])
	if f.get("heavy", false):
		if _film_wait == 250:
			hero.heavy_down()
		elif _film_wait == 70:
			hero.heavy_up()
		if hero.act == "h2" and hero.act_t >= hero._s + 0.05:
			return true
	if f.has("skill") and hero.act == str(f["skill"]) and hero.act_t >= hero._s + float(f.get("after", 0.05)):
		return true
	return false


var _feel_crops: Array = []
var _feel_starts := 0
var _feel_act := ""
var _feel_away := {}                 # Codex, 2026-12-11: restore companions after the solo reel
var _feel_idle := 0
var _feel_cx := 40
var _feel_foe = null


## Claude, 2026-12-11: film mode "feel". The hero fights a skeleton that cannot hurt him, the game runs at a quarter of its
## speed, and every 6th frame a crop of the screen round the hero is kept; the crops are laid out in strips
## (feel_<row>_<n>.png, 6 across, 4 down) to look at the swing pose by pose. feel 1: three light blows; feel 2: a heavy.
func _film_feel(f: Dictionary) -> bool:
	_film_t += 1
	var t := _film_t
	hero.set_move_input(Vector2.ZERO)
	if t == 1:
		Engine.time_scale = 0.25
		combat.hp_max = 5000.0
		combat.hp = 5000.0
		_feel_crops = []
		_feel_starts = 0
		_feel_act = ""
		_feel_idle = 0
		_feel_cx = 40 if absf(_feel_dir(f).x) > 0.5 else 0
		hero.face(_feel_dir(f))
		# Invisible followers still teleport back and shoot across the
		# hands. Bench them for this solo film using their normal API.
		_feel_away.clear()
		for a in [pip, ione]:
			if is_instance_valid(a):
				_feel_away[a] = a.away
				a.set_away(true)
	if t == 6:
		_feel_foe = _spawn_enemy("skel", hero.global_position + _feel_dir(f) * 46.0, 1)
		_feel_foe.dmg = 0.0
		_feel_foe.hp_max = 99999.0
		_feel_foe.hp = 99999.0
	if t < 60:
		return false
	var heavy: bool = int(f["feel"]) == 2
	if heavy:
		if t == 60:
			hero.heavy_down(_feel_dir(f))
		if t == 60 + 170:                                   # held 0.7 s of game time (a quarter speed: 4 ms a frame)
			hero.heavy_up(_feel_dir(f))
	elif _feel_starts < 3 and hero._buf == "":
		hero.want_attack(_feel_dir(f))
	if hero.act != _feel_act:
		if hero.act != "":
			_feel_starts += 1
		_feel_act = hero.act
	if t % 6 == 0:
		_feel_grab()
	if _feel_act == "" and _feel_starts >= (1 if heavy else 3):
		_feel_idle += 1
	if _feel_idle > 90 or t > 2300:
		_feel_finish(f)
		return true
	return false


func _feel_dir(f: Dictionary) -> Vector2:
	return Vector2(float(f.get("dx", 1.0)), float(f.get("dy", 0.0)))


func _feel_grab() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var w := 240
	var h := 220
	var x := clampi(img.get_width() / 2 - w / 2 + _feel_cx, 0, maxi(0, img.get_width() - w))      # (the camera keeps the hero in the middle)
	var y := clampi(img.get_height() / 2 - h / 2 - 30, 0, maxi(0, img.get_height() - h))
	_feel_crops.append(img.get_region(Rect2i(x, y, w, h)))


func _feel_finish(f: Dictionary) -> void:
	Engine.time_scale = 1.0
	for a in _feel_away:
		if is_instance_valid(a):
			a.set_away(_feel_away[a])
	_feel_away.clear()
	var n := _feel_crops.size()
	var per := 24
	var sheets := int(ceil(float(n) / per))
	for sh in sheets:
		var sheet := Image.create(6 * 240, 4 * 220, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0, 0, 0, 1))
		for k in per:
			var i := sh * per + k
			if i >= n:
				break
			sheet.blit_rect(_feel_crops[i], Rect2i(0, 0, 240, 220), Vector2i((k % 6) * 240, (k / 6) * 220))
		sheet.save_png("%s/feel_%d_%d.png" % [_shots_dir, int(f["feel"]), sh])
	print("FEEL %d: %d crops in %d sheets; blows begun %d" % [int(f["feel"]), n, sheets, _feel_starts])
	if _feel_foe != null and is_instance_valid(_feel_foe):
		_feel_foe.queue_free()
	_feel_foe = null


func _film_snap() -> void:
	var s: Array = _film_list[_film_i]
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var fn := "%s/film_%02d.png" % [_shots_dir, _film_i]
	img.save_png(fn)
	var avg := 0.0
	for f in _fps_acc:
		avg += f
	avg /= maxf(1.0, _fps_acc.size())
	_film_out.append({"i": _film_i, "name": s[0], "shows": s[4], "file": fn, "fps": round(avg), "region": _region,
		"land": hero.land, "tile": [int(hero.global_position.x / T), int(hero.global_position.y / T)], "stats": world.stats(),
		"fight": {"hp": int(combat.hp), "kills": combat.kills, "hits": combat.hits, "hurt": int(combat.hurt_taken),
			"ember": int(combat.ember), "level": combat.level, "foes": combat.enemies.size(), "act": hero.act,
			"telling": combat.enemies.filter(func(e): return is_instance_valid(e) and e.state == "tell").size(),
			"dragon": {} if _dragon == null or not is_instance_valid(_dragon) else {"state": _dragon.state, "move": _dragon._move,
				"hp": int(_dragon.hp), "hp_max": int(_dragon.hp_max), "ice": combat.ice.size(), "spared": _dragon.spared}},
		"room": {} if _room == null else {"kind": _room.kind, "w": _room.W, "d": _room.D, "uses": _room.uses.size(),
			"things": _room.actors.get_child_count(), "lights": _room.lights.size(), "mirrored": _room.flip, "piece": _room_door[1]},
		"cut": {} if cut == null or not cut.playing else cut.film_info(),
		"story": {} if story == null or not story.active else {"ch": story.ch, "hud": story.hud_lines(), "foe": story._foe_out,
			"foe_name": story.foe.display_name if story.foe != null and is_instance_valid(story.foe) else "",
			"foe_hp": int(story.foe.hp_max) if story.foe != null and is_instance_valid(story.foe) else 0},
		"solmere": {} if not _in_city else {"city": _city_id, "house": town.house if _room != null else "", "floor": town.floor_id if _room != null else "",
			"people": city._walkers.size(), "doors": city.doors.size(), "pet": pets.out, "visits": town.visits, "mount": mounts.out, "riding": mounts.riding},
		"hint": _hint.text, "play": play.film_info(), "piers": _piers.size(), "menu": play._menu_title if play.menu_open() else "",
		"dungeon": {} if _dun == null else {"name": _dun.place_name, "kind": _dun.kind, "level": _dun.level, "rooms": _dun.rooms.size(),
			"size": [_dun.W, _dun.H], "foes": _dun.foes_left(), "lights": _dun.lights.size(), "chests": _dun.chests.size(),
			"cleared": _dun.cleared, "boss": "" if _dun.boss == null or not is_instance_valid(_dun.boss) else _dun.boss.display_name,
			"at": (hero.global_position - _dun.global_position) / T}})


# ------------------------------------------------------------------------------------------------ inside buildings
## Claude, 2026-12-06: houses, taverns, smithies, chapels, keeps, towers, lighthouses, windmills and swamp huts open their
## doors. Each room has the building's own outline (see interior.gd); walking up into a door goes in, walking down out
## of the doorway comes out.
const ROOM_NAME := {"house": "a cottage", "stonehouse": "a stone house", "tavern": "the tavern", "smithy": "the smithy",
	"chapel": "the chapel", "keep": "the great hall", "tower": "the tower", "lighthouse": "the lighthouse",
	"windmill": "the mill", "stilt": "a stilt hut", "shop": "the shop", "barn": "the barn"}


func _load_interiors() -> void:
	var bj := "res://assets/buildings.json"
	if FileAccess.file_exists(bj):
		var d = JSON.parse_string(FileAccess.get_file_as_string(bj))
		if d is Dictionary:
			_bld = d
	var ij := "res://assets/interior.json"
	if FileAccess.file_exists(ij):
		var r = JSON.parse_string(FileAccess.get_file_as_string(ij))
		if r is Dictionary:
			_int_rects = r
	var ip := "res://assets/interior.png"
	if ResourceLoader.exists(ip):
		_int_atlas = load(ip)
	elif FileAccess.file_exists(ip):                 # fetched but not imported yet: read the png itself
		var img := Image.load_from_file(ProjectSettings.globalize_path(ip))
		if img != null and not img.is_empty():
			_int_atlas = ImageTexture.create_from_image(img)
	if _int_atlas == null:
		_bld = {}                                    # no pictures for the insides yet: the doors stay shut
	var cj := "res://assets/city.json"               # Claude, 2026-12-10: Solmere's pictures (and the pets')
	if FileAccess.file_exists(cj):
		var cr = JSON.parse_string(FileAccess.get_file_as_string(cj))
		if cr is Dictionary:
			_city_rects = cr
	var cp := "res://assets/city.png"
	if ResourceLoader.exists(cp):
		_city_atlas = load(cp)
	elif FileAccess.file_exists(cp):
		var cimg := Image.load_from_file(ProjectSettings.globalize_path(cp))
		if cimg != null and not cimg.is_empty():
			_city_atlas = ImageTexture.create_from_image(cimg)
	if _city_atlas == null:
		_city_rects = {}
	var uj := "res://assets/under.json"              # Claude, 2026-12-10: Lumenhollow's pictures (and the mounts')
	if FileAccess.file_exists(uj):
		var ur = JSON.parse_string(FileAccess.get_file_as_string(uj))
		if ur is Dictionary:
			_under_rects = ur
	var up := "res://assets/under.png"
	if ResourceLoader.exists(up):
		_under_atlas = load(up)
	elif FileAccess.file_exists(up):
		var uimg := Image.load_from_file(ProjectSettings.globalize_path(up))
		if uimg != null and not uimg.is_empty():
			_under_atlas = ImageTexture.create_from_image(uimg)
	if _under_atlas == null:
		_under_rects = {}


## a building piece the world has just made: if it can be entered, remember where its door is
func _door_of(node: Node2D, p: Dictionary) -> void:
	var name := str(p.get("name", ""))
	if name.begins_with("h_dock"):
		_pier_of(node)
	elif name.begins_with("h_stall"):
		_stall_of(node)
	if not _bld.has(name):
		return
	var info: Dictionary = _bld[name]
	var spr: Sprite2D = node as Sprite2D
	if spr == null:
		for ch in node.get_children():
			if ch is Sprite2D:
				spr = ch
	var mirrored := spr != null and spr.flip_h
	var wp := node.position
	var par := node.get_parent()
	if par is Node2D:
		wp += (par as Node2D).position
	var d: Array = info["door"]
	var at := wp + Vector2(float(d[0]) * (-1.0 if mirrored else 1.0), float(d[1]))
	var entry := [at, name, mirrored, node]
	if str(info.get("room", "")) in ["dungeon", "crypt"]:      # Claude, 2026-12-07: a way down: whose is it?
		var place := _place_near(at, ["dungeon", "crypt"], 14.0 * T)
		if place.is_empty():
			return
		entry.append(place)
	var cell := Vector2i(floori(at.x / SEE_CELL), floori(at.y / SEE_CELL))
	if not _doors.has(cell):
		_doors[cell] = []
	for o in _doors[cell]:                           # the world made this piece again (streamed back in)
		if o[0].distance_squared_to(at) < 4.0:
			o[3] = node
			return
	_doors[cell].append(entry)


## Claude, 2026-12-07: a pier in a port: where boats leave for the other ports
func _pier_of(node: Node2D) -> void:
	var wp := node.position
	var par := node.get_parent()
	if par is Node2D:
		wp += (par as Node2D).position
	for pr in _piers:
		if pr[0].distance_squared_to(wp) < 4.0:
			pr[1] = node
			return
	var port := _place_near(wp, ["port"], 34.0 * T)
	if port.is_empty():
		return
	_piers.append([wp, node, str(port["name"])])


## Claude, 2026-12-07: a market stall
func _stall_of(node: Node2D) -> void:
	var wp := node.position
	var par := node.get_parent()
	if par is Node2D:
		wp += (par as Node2D).position
	for st in _stalls:
		if st[0].distance_squared_to(wp) < 4.0:
			st[1] = node
			return
	_stalls.append([wp, node])


## walk up to a stall's counter: the town's market
func _check_stall() -> bool:
	var hp: Vector2 = hero.global_position
	for st in _stalls:
		if not is_instance_valid(st[1]):
			continue
		var rel: Vector2 = hp - st[0]
		if absf(rel.x) < 44.0 and rel.y > -6.0 and rel.y < 60.0:
			if play.menu_open():
				return true
			_hint.text = "Walk up to the stall to trade at the market"
			if not _film and _door_cool <= 0.0 and rel.y < 34.0 and (_push_up or hero.velocity.y < -30.0):
				_door_cool = 1.5
				play.market_at(st[0])
			return true
	return false


func _check_pier(delta: float) -> void:
	var hp: Vector2 = hero.global_position
	var near: Array = []
	for pr in _piers:
		if is_instance_valid(pr[1]) and hp.distance_to(pr[0]) < 72.0:
			near = pr
			break
	if near.is_empty():
		_pier_t = 0.0
		_pier_used = false
		if not _check_stall() and base != null:
			base.check()
		return
	if play.menu_open():
		return
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and e.state in ["chase", "tell", "attack"] and e.global_position.distance_to(hp) < 420.0:
			_hint.text = "Foes at your back - no boat will wait"
			return
	_hint.text = "Stand still on the pier to take a boat from %s" % near[2]
	if _pier_used or _film or _door_cool > 0.0:
		return
	if hero.velocity.length() < 25.0:
		_pier_t += delta
		if _pier_t > 0.7:
			_pier_t = 0.0
			_pier_used = true                              # step off the pier and back on to call it again
			play.sail_menu(near[2])
	else:
		_pier_t = 0.0


func _check_doors(delta: float) -> void:
	_door_cool = maxf(0.0, _door_cool - delta)
	_hint.text = ""
	if _fallen > 0.0 or _bld.is_empty():
		return
	var hp: Vector2 = hero.global_position
	var c := Vector2i(floori(hp.x / SEE_CELL), floori(hp.y / SEE_CELL))
	var best: Array = []
	var bd := 1e9
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for d in _doors.get(c + Vector2i(dx, dy), []):
				var rel: Vector2 = hp - d[0]
				if absf(rel.x) < 60.0 and rel.y > -12.0 and rel.y < 70.0:
					var dist := rel.length()
					if dist < bd:
						bd = dist
						best = d
	if best.is_empty():
		_check_pier(delta)
		return
	var room: String = ROOM_NAME.get(str(_bld[best[1]]["room"]), "inside")
	var down := best.size() > 4                      # Claude, 2026-12-07: a cave mouth or crypt door
	if down:
		room = str(best[4]["name"])
	var rel2: Vector2 = hp - best[0]
	var foes := false
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and e.state in ["chase", "tell", "attack"] and e.global_position.distance_to(hp) < 420.0:
			foes = true
	if foes:
		_hint.text = "Foes at your back - the door stays shut"
		return
	_hint.text = "Walk up to enter %s" % room
	if down:                                         # Claude, 2026-12-07: its level, and how it compares with yours
		var dlv := _dungeon_level(best)
		var gap: int = dlv - combat.level
		var how := "deadly - come back stronger" if gap >= 6 else ("hard" if gap >= 3 else ("easy" if gap <= -5 else "fair"))
		_hint.text = "Walk up to go down into %s   ·   %slevel %d (you %d: %s)%s" % [room,
			"DREAD " if Dungeon.DREAD.has(room) else "", dlv, combat.level, how, ("   ·   Boss rematch" if Dungeon.Sets.PLACE.has(room) else "   (cleared)") if play.cleared.has(room) else ""]
	if not _film and _door_cool <= 0.0 and absf(rel2.x) < 24.0 and rel2.y < 40.0 and (_push_up or hero.velocity.y < -30.0):
		if down:
			_enter_dungeon(best)
		else:
			_enter(best)


func _enter(d: Array) -> void:
	var info: Dictionary = _bld[d[1]]
	var r = Interior.new()
	r.info = info
	r.flip = d[2]
	r.atlas = _int_atlas
	r.rects = _int_rects
	r.shader_code = DARK_SHADER
	r.seed_n = int(d[0].x) * 7919 + int(d[0].y) * 31
	r.position = INSIDE_AT
	add_child(r)
	r.setup()
	if society != null:                              # Claude, 2026-12-07: locals, guild agents, companions waiting
		for g in society.guests(str(info["room"]), d[0]):
			if g[0] == "comp" or g[0] == "main":       # Claude, 2026-12-07: "main": the king, royal guards (game sheet)
				if not _meta.has(g[1]):
					continue
				var mr: Array = _meta[g[1]]
				r.add_guest("", _sheet, Rect2(mr[0], mr[1], mr[2], mr[3]), g[2], g[3], Color.WHITE, "lord" if g[0] == "main" else "")
			else:
				var tint := Color(1, 1, 1)
				if g[0] == "agent":
					tint = {"lamp": Color(1.15, 1.0, 0.7), "tide": Color(0.8, 0.95, 1.2), "thorn": Color(0.85, 1.15, 0.8)}.get(g[1], Color.WHITE)
				else:
					tint = Color(randf_range(0.8, 1.1), randf_range(0.8, 1.05), randf_range(0.8, 1.1))
				r.add_guest(g[1] if g[0] == "local" else "k_villager", null, Rect2(), g[2], g[3], tint)
	_room = r
	_region_t = 0.0  # Claude, 2026-12-07: no region title inside a room
	_banner.modulate.a = 0.0
	_banner_sub.modulate.a = 0.0
	_room_door = d
	_room_zoom = cam.zoom.x
	play.save_game()                                 # Claude, 2026-12-07: the game keeps itself at every door
	world.process_mode = Node.PROCESS_MODE_DISABLED
	world.visible = false
	for a in [hero, pip, ione]:
		if a != null:
			a.reparent(r.actors, false)
			a.world = null
	hero.global_position = r.global_position + r.entry()
	hero.velocity = Vector2.ZERO
	if pip != null:
		pip.global_position = hero.global_position + Vector2(-22, 2)
	if ione != null:
		ione.global_position = hero.global_position + Vector2(22, 2)
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and e.has_method("calm"):
			e.calm()
	cam.zoom = Vector2.ONE * maxf(cam.zoom.x, 2.0)
	_inside_cam()
	cam.reset_smoothing()
	combat.ice.clear()
	combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 0.45)
	_air_visible(false)
	_say("You step into %s." % ROOM_NAME.get(str(info["room"]), "the building"))


func _leave() -> void:
	var d := _room_door
	var out: Vector2 = d[0] + Vector2(0, 30)
	_streets(true)
	_to_streets()
	hero.global_position = out
	hero.velocity = Vector2.ZERO
	if pip != null:
		pip.global_position = out + Vector2(-24, 18)
	if ione != null:
		ione.global_position = out + Vector2(24, 18)
	_room.queue_free()
	_room = null
	_use_here = []
	cam.zoom = Vector2.ONE * _room_zoom
	cam.position = hero.global_position
	cam.reset_smoothing()
	_door_cool = 1.0
	combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 0.4)
	_air_visible(true)
	play.save_game()


func _air_visible(on: bool) -> void:
	if _in_city:                                     # Claude, 2026-12-10: the coast's ash and rain stay out of Solmere and its rooms
		on = false
	for n in _air:
		var p = _air[n]
		if is_instance_valid(p):
			p.visible = on
	if _edge != null:
		_edge.visible = on


func _inside_cam() -> void:
	var r = _room
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var cp: Vector2 = hero.global_position
	var w: float = r.W * T
	var h: float = (r.D + Interior.FACE) * T
	if w + 2.0 * T <= view.x:
		cp.x = r.global_position.x + w * 0.5
	else:
		cp.x = clampf(cp.x, r.global_position.x + view.x * 0.5 - T, r.global_position.x + w - view.x * 0.5 + T)
	if h + 2.0 * T <= view.y:
		cp.y = r.global_position.y + (r.D - Interior.FACE) * T * 0.5
	else:
		cp.y = clampf(cp.y, r.global_position.y - Interior.FACE * T + view.y * 0.5 - T, r.global_position.y + r.D * T - view.y * 0.5 + T)
	cam.position = cp


func _inside_step(_delta: float) -> void:
	var r = _room
	_inside_cam()
	var sky := _sky()
	var local: Vector2 = hero.global_position - r.global_position
	r.shade(sky[0], sky[1], local, hero.lantern)
	_use_here = r.use_near(local)
	_hint.text = ("E  " + str(_use_here[2])) if not _use_here.is_empty() else ""
	if local.y > r.D * T + 2.0 and not _film and not r.no_door:
		_leave()


# ------------------------------------------------------------------------------------------------ Solmere, the Sunlit City
## Claude, 2026-12-10: the streets the party stands in when it is under no roof - the world's, or Solmere's (city.gd).
## A ship from any port's pier goes there (play.sail_menu); Captain Hale on its quay sails back (solmere.sail_menu).
func _streets(on: bool) -> void:
	if _in_city:
		city.shown(on)
	else:
		world.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		world.visible = on


func _to_streets() -> void:
	for a in [hero, pip, ione]:
		if a != null:
			a.reparent(city.actors if _in_city else world._entities, false)
			a.world = null if _in_city else world


func enter_city(from: String, quiet := false, which := "solmere") -> void:
	if _room != null or _dun != null:
		return
	if _in_city and which == _city_id:
		return
	if not _cities.has(which):
		var paths := {"bell":"res://bell_isles.gd", "lumen":"res://deepcity.gd", "solmere":"res://city.gd"}
		var c = load(paths.get(which,paths.solmere)).new()
		c.position = {"bell": Vector2(-90000, -52000), "lumen":CITY2_AT}.get(which,CITY_AT)
		add_child(c)
		c.setup(self)
		c.shown(false)
		_cities[which] = c
	var to = _cities[which]
	if not to.ok:
		_say("No boat goes there today.")
		return
	if not _in_city:                                 # (from one city to the other, the pier you first left stays yours)
		_city_from = [hero.global_position, from]
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and e.has_method("calm"):
			e.calm()
	if mounts != null:
		mounts.dismount(true)
	_streets(false)
	_in_city = true
	_city_id = which
	city = to
	town = bell if which == "bell" else (lumen if which == "lumen" else solmere)
	_big_map = false
	_streets(true)
	_to_streets()
	hero.global_position = city.global_position + city.arrive()
	lamps.city_arrival()
	hero.velocity = Vector2.ZERO
	if pip != null:
		pip.global_position = hero.global_position + Vector2(-26, 14)
	if ione != null:
		ione.global_position = hero.global_position + Vector2(26, 14)
	cam.zoom = Vector2.ONE * clampf(cam.zoom.x, 1.0, 2.0)
	cam.position = hero.global_position
	cam.reset_smoothing()
	combat.ice.clear()
	_air_visible(false)
	_region_t = 0.0
	_banner.modulate.a = 0.0
	_banner_sub.modulate.a = 0.0
	_door_cool = 1.0
	town.visits += 1
	if not quiet:
		if story.active:
			var intro:String={"solmere":"portlight","lumen":"undertow","bell":"clockport"}[which]
			if not story.seen.has(intro) and not story._queue.has(intro): story._queue.append(intro)
		combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 1.2)
		if which == "bell":
			play._banner("BELLWATER", "The Clock Isles")
			_say("Speak with Ora at the end of the pier. Press M for the tide chart.")
		elif which == "lumen":
			play._banner("LUMENHOLLOW", "the City Below")
			_say("The barge slides under the mountain. Then the dark opens: a lake that shines from beneath, and a city of lanterns on its shore.")
			play.tutor.tip("lumen")
		else:
			play._banner("SOLMERE", "the Sunlit City")
			_say("The ship rounds the Beacon and the whole harbour opens, warm and gold. Welcome to Solmere.")
			play.tutor.tip("solmere")
		play.save_game()


## a ship out of Solmere, to a port of the realm
func leave_city(pos: Vector2, pname: String) -> void:
	if not _in_city:
		return
	if _room != null:
		_leave()
	if mounts != null:
		mounts.dismount(true)
	_streets(false)
	_in_city = false
	_big_map = false
	_streets(true)
	_to_streets()
	play._teleport(pos + Vector2(0, 2.0 * T))
	_door_cool = 4.0
	_pier_used = true
	_air_visible(true)
	combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 1.2)
	play._banner(pname.to_upper(), "the boat sets you ashore")
	play.save_game()


func _city_step(delta: float) -> void:
	_door_cool = maxf(0.0, _door_cool - delta)
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var b: Rect2 = city.bounds()
	var cp: Vector2 = hero.global_position + hero.velocity * 0.12
	cp.x = clampf(cp.x, b.position.x + view.x * 0.5, b.end.x - view.x * 0.5) if view.x < b.size.x else b.get_center().x
	cp.y = clampf(cp.y, b.position.y + view.y * 0.5, b.end.y - view.y * 0.5) if view.y < b.size.y else b.get_center().y
	cam.position = cp
	if _fallen > 0.0:
		_fallen -= delta
		if _fallen <= 0.0:
			_rise()
		return
	_hint.text = city.step(delta)


## E in Solmere's streets: the person or thing at hand; false when there is none (the key is then the skill's)
func city_use() -> bool:
	if not _in_city or _room != null or _dun != null or city.use_here.is_empty():
		return false
	city.use()
	return true


## through one of Solmere's doors, and up and down its stairs
func city_enter(house: String, door: Vector2) -> void:
	_room_door = [door, town.KEY + ":" + house, false, null]
	_room_zoom = cam.zoom.x
	_city_room(house, str(town.HOUSES[house]["first"]), "")
	_say("You step into %s." % str(town.HOUSES[house]["name"]))


func city_floor(house: String, fl: String) -> void:
	_city_room(house, fl, town.floor_id)


func _city_room(house: String, fl: String, from_fl: String) -> void:
	var sp: Dictionary = town.spec(house, fl)
	var r = Interior.new()
	r.info = sp["info"]
	r.atlas = _int_atlas
	r.rects = _int_rects
	r.atlas2 = _city_atlas
	r.rects2 = _city_rects
	r.atlas3 = _under_atlas
	r.rects3 = _under_rects
	r.recipe = sp["recipe"]
	r.labels = town.labels()
	r.bright = 0.9 if _city_id == "solmere" else 0.8
	r.no_door = bool(sp["nodoor"])
	for row in r.recipe:
		var nm := str(row[0])
		if nm.begins_with("k:") and town.NPCS.has(nm.substr(2)):
			var N: Array = town.NPCS[nm.substr(2)]
			var kp: Array = city.pic(str(N[1]), str(N[2]))
			if not kp.is_empty():
				r.keepers[nm.substr(2)] = kp
	r.shader_code = DARK_SHADER
	r.seed_n = absi(hash(house + "/" + fl)) % 1000003 + 1
	r.position = INSIDE_AT
	add_child(r)
	r.setup()
	if _city_id == "bell": city.dress_room(r,house)
	for g in town.guests(house, fl):
		var gp: Array = city.pic(str(g[0]), str(g[1]))
		if not gp.is_empty():
			r.add_guest("", gp[0], gp[1], str(g[2]), str(g[3]), Color.WHITE, str(g[4]))
	var old = _room
	_room = r
	town.house = house
	town.floor_id = fl
	_streets(false)
	for a in [hero, pip, ione]:
		if a != null:
			a.reparent(r.actors, false)
			a.world = null
	hero.global_position = r.global_position + (r.entry_at("stairs:" + from_fl) if from_fl != "" else r.entry())
	hero.velocity = Vector2.ZERO
	if pip != null:
		pip.global_position = hero.global_position + Vector2(-22, 2)
	if ione != null:
		ione.global_position = hero.global_position + Vector2(22, 2)
	if old != null:
		old.queue_free()
	_use_here = []
	cam.zoom = Vector2.ONE * maxf(cam.zoom.x, 2.0)
	_inside_cam()
	cam.reset_smoothing()
	combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 0.4)
	if from_fl != "":
		_say(str(sp["name"]).capitalize() + ".")


# ------------------------------------------------------------------------------------------------ down in the dungeons
## Claude, 2026-12-07: the 15 dungeons' cave mouths and the 5 crypts' doors go down into dungeon.gd's halls: rooms of
## monsters, an elite, chests, and a boss in the top hall; walking back down the entrance steps climbs out again.
## Claude, 2026-12-10: what the two cities' friends give, together (society.gd)
func city_perks() -> Dictionary:
	var p: Dictionary = solmere.perks()
	if lumen != null:
		var q: Dictionary = lumen.perks()
		for k in ["dmg", "crit", "xp", "price", "gold", "heal"]:
			p[k] = float(p[k]) + float(q.get(k, 0.0))
		p["pot"] = int(p["pot"]) + int(q.get("pot", 0))
		p["harm"] = float(p["harm"]) * float(q.get("harm", 1.0))
		p["bless"] = maxf(float(p["bless"]), float(q.get("bless", 1.0)))
	return p


func indoors() -> bool:
	return _room != null or _dun != null or _in_city    # Claude, 2026-12-10: (in Solmere the world waits as well)


## where the party stands in the world (indoors: just outside the door they came in by)
func outside_at() -> Vector2:
	if _in_city:                                     # Claude, 2026-12-10: in Solmere: the pier they took ship from
		return _city_from[0]
	if _room != null:
		return _room_door[0] + Vector2(0, 30)
	if _dun != null:
		return _dun_door[0] + Vector2(0, 40)
	return hero.global_position


## where loot lies: in the world, or down in the dungeon
func coin_parent() -> Node2D:
	return _dun.actors if _dun != null else (city.actors if _in_city else world._entities)


func _place_near(at: Vector2, kinds: Array, r: float) -> Dictionary:
	var best := {}
	var bd := r * r
	for p in ed.get("places", []):
		if not (str(p["kind"]) in kinds):
			continue
		var d := at.distance_squared_to(Vector2(float(p["x"]), float(p["y"])) * T)
		if d < bd:
			bd = d
			best = p
	return best


## Claude, 2026-12-07: a way down's level: the land's danger at the door, kept to its region's range, one higher;
## a dread one's own (far higher)
func _dungeon_level(d: Array) -> int:
	var pname := str(d[4]["name"])
	if story != null and story.TRIALS.has(pname): return story.TRIALS[pname]
	if Dungeon.DREAD.has(pname):
		return int(Dungeon.DREAD[pname])
	var reg := maxi(1, _region_at(d[0]))
	var lv := int(world.zone_at(d[0]).get("level", 1))
	for r in ed.get("regions", []):
		if int(r["id"]) == reg:
			lv = clampi(lv, int(r["levels"][0]), int(r["levels"][1]))
	return lv + 1


const Abyss=preload("res://abyss.gd")

const Rift=preload("res://rift.gd")
const Realm=preload("res://realm.gd")
var _rift

func open_rift(i:int):
	if indoors() or not Abyss.unlocked(play,i): return
	var target:=Rift.site(self,hero.global_position)
	if target==Vector2.INF:
		_say("The rift needs open ground. Try a clearing away from the water.")
		return
	if is_instance_valid(_rift): _rift.queue_free()
	_rift=Rift.new()
	_rift.index=i
	_rift.home=hero.global_position
	_rift.position=target
	world._entities.add_child(_rift)
	_say("Walk through the rift to reach "+Realm.LANDS[i]+".")

func _cross_rift()->bool:
	if not is_instance_valid(_rift) or indoors() or _fallen>0. or combat.hp<=0 or play.menu_open(): return false
	if hero.global_position.distance_to(_rift.global_position)>32.: return false
	var i:int=_rift.index
	var home:Vector2=_rift.home
	_rift.queue_free()
	_rift=null
	_enter_dungeon([home-Vector2(0,40),0,0,0,{"name":Realm.LANDS[i],"kind":"realm","abyss":i}])
	return _dun!=null

func _cross_keep()->bool:
	var i:int=_dun.domain
	var land:bool=_dun.kind=="realm"
	if land and not _dun.unlocked(): return false
	var foot:Vector2=_dun_door[0]
	_leave_dungeon()
	_enter_dungeon([foot,0,0,0,{"name":Abyss.Places[i] if land else Realm.LANDS[i],"kind":"dungeon" if land else "realm","abyss":i,"back":not land,"via_rift":true}])
	return _dun!=null

func _enter_dungeon(d: Array) -> void:
	var place: Dictionary = d[4]
	var pname := str(place["name"])
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and e.has_method("calm"):
			e.calm()
	var dn = Realm.new() if place.kind=="realm" else Dungeon.new()
	dn.domain=int(place.get("abyss",-1))
	dn.myth=int(place.get("myth",-1))
	if dn.myth>=0 and (dn.myth>=3 or combat.level<Dungeon.Myths.LEVEL[dn.myth]):
		dn.free()
		return
	if dn.domain>=0 and not Abyss.unlocked(play,dn.domain):
		dn.free()
		return
	dn.place_name = pname
	dn.kind = "crypt" if str(place["kind"]) == "crypt" else "dungeon"
	dn.dread = Dungeon.DREAD.has(pname)
	dn.kind_label = ("Dread " if dn.dread else "") + ("Crypt" if dn.kind == "crypt" else "Dungeon")
	var dw: Array = d.duplicate()                    # Claude, 2026-12-10: from Solmere: the land is the port's they sailed from
	if _in_city:
		dw[0] = outside_at()
	dn.region = maxi(1, _region_at(dw[0]))
	dn.level = int(combat.level) if _pit_next else _dungeon_level(dw)
	if _pit_next:                                    # Claude, 2026-12-10: the Ember Pit (dungeon.gd): waves, at your level
		_pit_next = false
		dn.pit = true
		dn.dread = false
		dn.kind = "dungeon"
		dn.kind_label = "Pit"
		dn.level = maxi(1, int(combat.level))
	if dn.domain>=0:
		dn.dread=true
		dn.level=Abyss.Levels[dn.domain]
		dn.region=[4,5,3,7,8,9,10][dn.domain]
		dn.kind_label="Demon Domain"
	if dn.myth>=0:
		dn.kind_label="Myth Hunt"
		dn.region=Dungeon.Myths.REGION[dn.myth]
		dn.level=Dungeon.Myths.LEVEL[dn.myth]
		dn.dread=true
	dn.seed_n = absi(hash(pname)) % 1000003 + 1
	dn.cleared = play.cleared.has(pname)
	dn.opened = play.dungeon_opened(pname)
	dn.atlas = _int_atlas
	dn.rects = _int_rects
	dn.shader_code = DARK_SHADER
	dn.main = self
	dn.sheet = _sheet
	dn.meta = _meta
	dn.position = DUNGEON_AT
	if place.kind=="realm":
		dn.kind="realm"
		dn.kind_label="Outer Realm"
		dn.position.x+=16000
		dn.returning=place.get("back",false)
	add_child(dn)
	dn.setup()
	_dun = dn
	_dun_door = d
	_dun_zoom = cam.zoom.x
	_region_t = 0.0
	_banner.modulate.a = 0.0
	_banner_sub.modulate.a = 0.0
	play.save_game()
	_streets(false)
	for a in [hero, pip, ione]:
		if a != null:
			a.reparent(dn.actors, false)
			a.world = null
	hero.global_position = dn.global_position + dn.entry()
	hero.velocity = Vector2.ZERO
	if pip != null:
		pip.global_position = hero.global_position + Vector2(-26, 10)
	if ione != null:
		ione.global_position = hero.global_position + Vector2(26, 10)
	cam.zoom = Vector2.ONE * clampf(cam.zoom.x, 1.0, 2.0)
	cam.position = hero.global_position
	cam.reset_smoothing()
	combat.ice.clear()
	combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 0.6)
	_air_visible(false)
	play._banner(pname.to_upper(), "%s   ·   level %d%s" % [dn.kind_label, dn.level, "   ·   cleared" if dn.cleared else ""])
	if dn.myth>=0:
		_say("Track "+Dungeon.Myths.NAMES[dn.myth]+" beyond the sealed gate.")
	elif dn.kind=="realm":
		_say("Cinder: The blue stone holds a memory. The red mark is the castle.")
	elif dn.domain>=0:
		_say(Abyss.Lords[dn.domain]+": "+Abyss.Stories[dn.domain])
	elif pname=="Emberdeep" and story.ch==1:
		_say("Pip: Find the Keybearer beyond the ambush hall. The Warden keeps our Hearthshard behind the iron gate.")
	elif story.ROADS.has(pname) and not story.shards.has(story.ROADS[pname][0]):
		_say("Cinder: I can feel %s. Find the Keybearer and open the last gate."%story.ROADS[pname][1])
	elif Dungeon.Sets.PLACE.has(pname):
		var set_name: String = Dungeon.Sets.DATA[Dungeon.Sets.PLACE[pname]].title
		_say(("Boss rematch" if dn.set_rematch else ("Dread hunt" if dn.dread else "Boss hunt")) + "   ·   40% chance of " + set_name + (" armor, 20% weapon." if Dungeon.Sets.RELICS.has(Dungeon.Sets.PLACE[pname]) else " armor."))
	elif dn.dread:
		_say("A dread place: its monsters are far beyond this land. Walk back down the steps to flee.")
	else:
		_say("You go down into %s. Walk back down the steps to climb out." % pname)


## Claude, 2026-12-10: down into the Ember Pit from where you stand (play.gd's travel menu); the steps bring you back
func enter_pit() -> void:
	if _room != null or _dun != null:                # Claude, 2026-12-10: (from Solmere's streets too: Varro's gate)
		return
	_pit_next = true
	_enter_dungeon([hero.global_position - Vector2(0, 40), 0, 0, 0, {"name": "The Ember Pit", "kind": "dungeon"}])
	play._banner("THE EMBER PIT", "Wave after wave, for gold and gear.   Your best: wave %d" % play.pit_best)


func _leave_dungeon() -> void:
	if _dun != null and _dun.pit:                   # Claude, 2026-12-10: a wager not won is lost
		play.pit_left()
	var d := _dun_door
	var out: Vector2 = d[0] + Vector2(0, 40)
	_streets(true)
	_to_streets()
	hero.global_position = out
	hero.velocity = Vector2.ZERO
	if pip != null:
		pip.global_position = out + Vector2(-24, 18)
	if ione != null:
		ione.global_position = out + Vector2(24, 18)
	_dun.queue_free()
	_dun = null
	cam.zoom = Vector2.ONE * _dun_zoom
	cam.position = hero.global_position
	cam.reset_smoothing()
	_door_cool = 1.5
	combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 0.4)
	_air_visible(true)
	play.save_game()


func _dungeon_step(delta: float) -> void:
	var dn = _dun
	cam.position = hero.global_position + hero.velocity * 0.12
	var local: Vector2 = hero.global_position - dn.global_position
	if dn.myth>=0 and is_instance_valid(dn.boss) and not dn.boss.dead:
		var attention:=1.-smoothstep(210.,450.,local.distance_to(dn.room_centre(1)))
		cam.position=cam.position.lerp(dn.room_centre(1)+dn.position-Vector2(0,90 if dn.myth==0 else 53),attention*.72)
		cam.zoom=Vector2.ONE*lerpf(clampf(_dun_zoom,1.,2.),2.06,attention)
	elif dn.kind=="realm":
		var look:=1.-smoothstep(160.,490.,local.distance_to(dn.room_centre(1)))
		cam.position.y-=213.*look
		cam.zoom=Vector2.ONE*lerpf(1.86,1.16,look)
	elif dn.domain>=0:
		cam.position.y-=120.*(1.-smoothstep(30.,260.,local.distance_to(dn.entry())))
		if is_instance_valid(dn.boss) and not dn.boss.dead:
			# Ease upward so the telegraph bar doesn't hide a lord on approach.
			var dif:Vector2=dn.boss.global_position-hero.global_position
			var focus:=1.-smoothstep(165.,390.,dif.length())
			cam.position.y-=clampf(54.-dif.y*.34,0.,110.)*focus
	dn.shade(local, hero.lantern)
	if _fallen > 0.0:
		_fallen -= delta
		if _fallen <= 0.0:
			_rise()
		return
	_hint.text = dn.step(local)
	if dn.kind=="realm":
		if not _film:
			if dn.at_exit(local): _leave_dungeon()
			elif local.distance_to(dn.room_centre(1))<46.: _cross_keep()
		return
	if is_instance_valid(dn.boss) and dn.boss is Dungeon.Widow and not dn.boss.dead and dn.boss.mode!="nest":
		# Keep both pearl shrines and the entire climbing wall in view.
		cam.position = dn.boss.hall.get_center()-Vector2(0,38)
	if local.distance_to(dn.entry()) < 3.0 * T and not dn.opened.has(-2):
		_hint.text = "Walk down the steps to climb out"
	if dn.at_exit(local) and not _film:
		if _dun_door[4].get("via_rift",false): _cross_keep()
		else: _leave_dungeon()


## what the hero does with the thing at hand
func _use() -> void:
	if _room == null or _use_here.is_empty():
		return
	var u: Array = _use_here
	var key := "%d,%d,%s" % [int(_room_door[0].x), int(_room_door[0].y), str(u[1])]
	var now := _now()
	var at: Vector2 = _room_door[0]
	if _in_city:                                     # Claude, 2026-12-10: one of Solmere's rooms (solmere.gd)
		at = outside_at()
		key = "%s,%s,%s,%s" % [town.KEY, town.house, town.floor_id, str(u[1])]
		if str(u[1]) == "lookout":
			minimap.reveal(at, 60.0)
			_say("Wren's charts lie open: you copy sixty tiles of coast round the port you sailed from onto your map.")
			return
		if town.room_use(str(u[1])):
			return
	match str(u[1]):
		"rest":
			_sleep(false)
		"inn":                                       # Claude, 2026-12-07: the keepers open their shops
			play.shop("inn", at)
		"sharpen":
			play.shop("smith", at)
		"bless":
			play.shop("priest", at)
		"trade":                                     # Claude, 2026-12-07: a shop's counter is the town's market
			play.market_at(at)
		"warm":
			if lamps.kindling(): return
			hero.chill_t = 0.0
			combat.heal(combat.hp_max * 0.2)
			_say("The fire's warmth soaks into your bones.")
		"chest":
			if _used_at.has(key):
				_say("The chest is empty now.")
				return
			_used_at[key] = now
			var gain: int = 20 + 10 * combat.level
			var coins: int = 10 + 5 * combat.level
			combat.give_xp(gain)
			combat.ember = minf(100.0, combat.ember + 30.0)
			combat.number(hero.global_position + Vector2(0, -70), "+%d xp" % gain, Color(0.75, 0.9, 1.0), false)
			play.add_gold(coins)
			_say("In the chest: %d gold and an old keepsake (+%d xp)." % [coins, gain])
		"lookout":
			var reach := 60.0 if str(_bld[_room_door[1]]["room"]) == "lighthouse" else 45.0
			minimap.reveal(_room_door[0], reach)
			_say("From up high you see the land for %d tiles around. Your map is filled in." % int(reach))
		"bread":
			combat.heal(combat.hp_max * 0.4)
			_say("Warm bread from the mill. You feel stronger.")
		"brew":
			combat.heal(combat.hp_max * 0.3)
			hero.chill_t = 0.0
			_say("The bitter brew burns going down, and the cold leaves you.")
		"talk":
			_say(wick.greeting(lamps.location(),"resident",_talk()))
		_:                                           # Claude, 2026-12-07: locals, guild agents, companions, lords
			society.use(str(u[1]), at)


## sleep in a bed (free) or a rented room (the inn): mended, the Ember full, and the next morning
func _sleep(inn: bool) -> void:
	combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 1.4)
	combat.hp = combat.hp_max
	combat.ember = 100.0
	hero.chill_t = 0.0
	pass_time_to(0.29 if (day_t > 0.62 or day_t < 0.25) else fposmod(day_t + 0.25, 1.0))
	if inn:
		_say("You rent a room and sleep. Over breakfast: " + _rumour())
	else:
		_say("You sleep a while. Mended, and the Ember full.")


## Claude, 2026-12-07: time passes to the given time of day (0 midnight, 0.25 six in the morning ...), into the next
## day when that is earlier than now
func pass_time_to(t: float) -> void:
	if t <= day_t + 0.001:
		day_n += 1
	day_t = fposmod(t, 1.0)


func day_part() -> String:
	var h := day_t * 24.0
	if h < 5.0:
		return "night"
	if h < 7.0:
		return "dawn"
	if h < 11.0:
		return "morning"
	if h < 14.0:
		return "midday"
	if h < 17.0:
		return "afternoon"
	if h < 20.0:
		return "dusk"
	if h < 22.0:
		return "evening"
	return "night"


func clock_text() -> String:
	return "%02d:%02d on day %d (%s)" % [int(day_t * 24.0), int(fmod(day_t * 24.0 * 60.0, 60.0)), day_n, day_part()]


## the innkeeper's rumour: the nearest place worth the walk that the map does not show yet, marked on it
func _rumour() -> String:
	var at: Vector2 = _room_door[0]
	if _dragon_done == "":
		var rk: Dictionary = world.place("Rimecrown Keep")
		if not rk.is_empty() and at.distance_to(Vector2(rk["x"], rk["y"])) < 700.0 * T:
			var v0: Vector2 = Vector2(rk["x"], rk["y"]) - at
			if randf() < 0.35:
				minimap.reveal(Vector2(rk["x"], rk["y"]), 8.0)
				return "\"A frost drake sleeps at Rimecrown Keep, %s. Fire is the only thing she fears.\"" % _dir_words(v0)
	var found := {}
	for f in minimap.found_places():
		found[str(f["name"])] = true
	var best := {}
	var bd := 1e18
	for p in ed.get("places", []):
		if not str(p["kind"]) in ["crypt", "dungeon", "lair", "castle", "landmark", "shrine", "lighthouse"]:
			continue
		if found.has(str(p["name"])):
			continue
		var pos := Vector2(float(p["x"]), float(p["y"])) * T
		var dd := at.distance_squared_to(pos)
		if dd < bd:
			bd = dd
			best = p
	if best.is_empty():
		return "\"You've seen more of this land than I ever will.\""
	var bp := Vector2(float(best["x"]), float(best["y"])) * T
	minimap.reveal(bp, 6.0)
	return "\"Folk speak of %s, %s. It's on your map now.\"" % [str(best["name"]), _dir_words(bp - at)]


func _dir_words(v: Vector2) -> String:
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	var i := int(round(fposmod(v.angle(), TAU) / (TAU / 8.0))) % 8
	var tiles := v.length() / T
	var far := "a short walk" if tiles < 60.0 else "a day's walk" if tiles < 220.0 else "far"
	return "%s to the %s" % [far, names[i]]


func _talk() -> String:
	var lines := ["\"Keep your lantern lit. The Gloam comes closer every winter.\"",
		"\"My brother went to the crypt on the hill. He never came back up.\"",
		"\"The smith can put an edge on that blade, if you ask.\"",
		"\"Rest here if you like. The fire is the one thing we have plenty of.\"",
		"\"They say the old sun is not dead, only sleeping, under the Maw.\""]
	return lines[int(absf(_room_door[0].x + _room_door[0].y)) % lines.size()]


## the film's autopilot for a building shot: find the nearest building of the kind, go in (or stand at its door)
func _film_inside(f: Dictionary) -> bool:
	_film_t += 1
	hero.set_move_input(Vector2.ZERO)
	if _film_phase == 0:
		if _film_t < 50:
			return false
		var want := str(f.get("inside", f.get("door", "")))
		var best: Array = []
		var bd := 1e18
		for cell in _doors:
			for d in _doors[cell]:
				if is_instance_valid(d[3]) and str(_bld[d[1]]["room"]) == want:
					var dd: float = d[0].distance_squared_to(hero.global_position)
					if dd < bd:
						bd = dd
						best = d
		if best.is_empty():
			return _film_t > 160
		if f.has("door"):
			hero.global_position = best[0] + Vector2(0, 34)
			cam.position = hero.global_position
			cam.reset_smoothing()
		else:
			_enter(best)
		_film_phase = 1
		_film_t = 0
		return false
	if f.has("use") and _room != null and _film_t == 20:
		for u in _room.uses:
			if str(u[1]) == str(f["use"]):
				hero.global_position = _room.global_position + u[0]
				break
	if f.has("play") and _room != null and _film_t == 30:
		play.film(str(f["play"]))
	if f.has("soc") and _room != null and _film_t == 30 and society != null:   # Claude, 2026-12-07
		society.film(str(f["soc"]))
	return _film_t >= int(f.get("settle", 60))


## Claude, 2026-12-07: the film's dungeon shots: find the nearest way down of the kind wanted, go down, and set the scene
## Claude, 2026-12-10: the Ember Pit on film: down, into the hall, a wave; then the wave struck down for the breath after
func _film_pit(f: Dictionary) -> bool:
	_film_t += 1
	if _film_t < 50:
		hero.set_move_input(Vector2.ZERO)
		return false
	if _film_t == 50:
		enter_pit()
		combat.hp_max = 2000.0
		combat.hp = combat.hp_max
		if str(f["pit"]) == "five":
			_dun.pit_wave = 4
		return false
	var dn = _dun
	if dn == null:
		return _film_t > 120
	if _film_t == 60:
		hero.global_position = dn.global_position + dn.room_centre(1) + Vector2(0, 60)
		cam.position = hero.global_position
		cam.reset_smoothing()
	var foe2: Node2D = null
	var bd := 1e9
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and e.global_position.distance_to(hero.global_position) < bd:
			bd = e.global_position.distance_to(hero.global_position)
			foe2 = e
	if foe2 != null and bd > 48.0:
		hero.set_move_input((foe2.global_position - hero.global_position).normalized() * 0.9)
	else:
		hero.set_move_input(Vector2.ZERO)
		if foe2 != null and _film_t % 14 == 0:
			hero.want_attack()
	match str(f["pit"]):
		"wave", "five":
			return dn.pit_state == 1 and _film_t >= 150
		"beaten":
			if _film_t == 170:
				for e in combat.enemies.duplicate():
					if is_instance_valid(e) and not e.dead:
						combat.dot(e, 99999.0, Color(1.0, 0.6, 0.2))
			return dn.pit_state == 2 and dn.pit_t < 5.2
	return false


## Claude, 2026-12-10: Solmere. Each shot puts the party where it should be (a street, a room) and does one thing there.
func _film_city(f: Dictionary) -> bool:
	if f.has("bell_test"):
		if not f.has("driver"): f.driver = load("res://bell_film.gd").new()
		return f.driver.step(self,f,_shots_dir)
	_film_t += 1
	var what := str(f["city"])
	if _film_t < 20:
		hero.set_move_input(Vector2.ZERO)
		return false
	if _film_t == 20:
		match what:
			"sailmenu":
				if _in_city:
					leave_city(hero.global_position, "Gallowsport")
				play.sail_menu("Gallowsport")
			"arrive":
				if _in_city and _city_id != str(f.get("which", "solmere")):
					leave_city(hero.global_position, "Gallowsport")
				if not _in_city:
					enter_city("Gallowsport", false, str(f.get("which", "solmere")))
			"leave":
				if _in_city:
					leave_city(_city_from[0], str(_city_from[1]))
			_:
				var wc := str(f.get("which", "solmere"))    # Claude, 2026-12-10: "which": "lumen" films the City Below
				if not _in_city or _city_id != wc:
					if _room != null:
						_leave()
					enter_city("Gallowsport", true, wc)
				if _in_city and f.has("pre"):                 # Claude, 2026-12-11: something set up before the door is opened
					_film_estate(str(f["pre"]))
				if _in_city and f.has("to"):
					hero.global_position = city.global_position + Vector2(float(f["to"][0]), float(f["to"][1])) * T
				if _in_city and f.has("room"):
					var hs := str(f["room"][0])
					var door: Vector2 = city.global_position + city.arrive()
					for d in city.doors:
						if str(d[1]) == hs:
							door = city.global_position + d[3]
					hero.global_position = door + Vector2(0, 20)
					city_enter(hs, door)
					if str(f["room"][1]) != town.floor_id:
						city_floor(hs, str(f["room"][1]))
				if pip != null:
					pip.global_position = hero.global_position + Vector2(-26, 14)
				if ione != null:
					ione.global_position = hero.global_position + Vector2(26, 14)
				cam.position = hero.global_position
				cam.reset_smoothing()
		return false
	if _film_t == 50 and f.has("do"):
		var todo := str(f["do"])
		if todo.begins_with("talk:"):
			town.talk(todo.substr(5))
		elif todo.begins_with("use:"):
			if todo.substr(4) in ["sol:ship", "lum:barge"]:
				town.sail_menu()
			else:
				town.room_use(todo.substr(4))
		elif todo.begins_with("mount:"):              # Claude, 2026-12-10: into the saddle
			mounts.give(todo.substr(6), "film")
			mounts.choose(todo.substr(6))
			mounts.toggle()
		elif todo == "mountmenu":
			mounts.menu()
		elif todo.begins_with("call:"):
			town.call(todo.substr(5))
		elif todo.begins_with("estate:"):             # Claude, 2026-12-11: a house owned, used and furnished, then its page
			_film_estate(todo)
			town.estate_menu(todo.get_slice(":", 1))
		elif todo == "pet":
			pets.give("emberfox", "film")
			pets.give("moth", "film")
			pets.send_out("emberfox")
		elif todo == "petmenu":
			pets.menu()
		elif todo == "journal":
			play.film("journal")
		elif todo == "drill":
			if not city._dummies.is_empty():
				hero.global_position = city._dummies[0].global_position + Vector2(-30, 4)
	if str(f.get("do", "")) == "drill" and _film_t > 60 and _film_t % 16 == 0:
		hero.want_attack(Vector2(1, 0))
	if f.has("walk") and _film_t > 60:
		hero.set_move_input(f["walk"] * 0.7)
	else:
		hero.set_move_input(Vector2.ZERO)
	return false


## Claude, 2026-12-11: scripted checks of Lumenhollow, run through the game's own menus where the player would use them.
var _lc_pass := 0
var _lc_fail := 0
var _lc_q := 0
var _lc_guard := 0
var _lc_hold := 0
var _lc_spot := ""
var _lc_st := -1
var _lk_on := false                       # Claude, 2026-12-11: the real-kill checks (film mode "lumkill")
var _lk_kind := ""                        # "errand" (up to the surface, the foes killed) or "look" (the Star Well, on foot)
var _lk_b = null
var _lk_id := ""
var _lk_st := 0
var _lk_t := 0
var _lk_ph := 0
var _lk_made := 0
var _lk_sw := 0
var _lk_door: Array = []
var _lk_p0 := Vector2.ZERO
var _lk_far := 0.0
var _lc_door := 0
var _lc_dist: Dictionary = {}
var _lc_dt := 0
var _lc_x0 := 0.0
var _lc_gold := 0


func _lc(name: String, ok: bool, extra := "") -> void:
	if ok:
		_lc_pass += 1
	else:
		_lc_fail += 1
	print("LC %s  %s   %s" % ["PASS" if ok else "FAIL", name, extra])


## picks the row of the open menu whose words hold `part` (as a click would): "ok", "missing", "off" (greyed) or "poor"
func _lc_pick(part: String) -> String:
	for i in play._menu.size():
		var o: Array = play._menu[i]
		if o.size() > 3 and str(o[3]) != "none" and str(o[0]).findn(part) >= 0:
			if not o[2]:
				return "off"
			if int(o[1]) > play.gold:
				return "poor"
			play._choose(i)
			return "ok"
	return "missing"


func _lc_same(a, b) -> bool:
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for k in a:
			if not b.has(k) or not _lc_same(a[k], b[k]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _lc_same(a[i], b[i]):
				return false
		return true
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	return a == b


func _lc_norm(v):
	return JSON.parse_string(JSON.stringify(v))


func _film_lc(f: Dictionary) -> bool:
	_film_t += 1
	var L = lumen
	var stage := str(f["lc"])
	if _film_t < 12:
		hero.set_move_input(Vector2.ZERO)
		return false
	if _film_t == 12:
		var phone := stage.begins_with("touch")           # (the phone's button is looked at in the open, not in the city)
		if not phone and (not _in_city or _city_id != "lumen"):
			_lc("in Lumenhollow for the check '%s'" % stage, false, "city=%s in_city=%s" % [_city_id, str(_in_city)])
			return true
		combat.level = maxi(combat.level, 30)
		combat.hp_max = 5000.0
		combat.hp = 5000.0
		_lc_door = 0                                      # (each stage starts clean: the ride's leftovers must not reach the doors)
		_lc_dt = 0
		_lc_dist = {}
		_lc_spot = ""
		_lk_on = bool(f.get("real", false))
		_lk_kind = ""
		if stage != "doors" and stage != "ride" and not phone:
			hero.global_position = city.global_position + Vector2(45.5, 46.6) * T
			cam.position = hero.global_position
			cam.reset_smoothing()
	match stage:
		"houses":
			if _film_t == 12:
				_lc_houses()
			if _film_t == 70:
				_lc_clock_check()
			return _film_t >= 72
		"quests":
			if _film_t == 12:
				play.gold = 20000
				L.add_pts("watch", 0)
				if _lk_on:
					_film_estate("estate:moss:let:2")             # (the Roof for Dunmore wants a house to let)
			hero.set_move_input(Vector2.ZERO)
			var fin := false
			if not _lk_drive():
				fin = _lc_quests()
			if fin:
				_lc("moonstag: the stag is in the stable", mounts.has("stag"))
				for fl in ["pike", "reeve_friend", "encore", "glowjar", "lampfree", "lift", "goodtenant", "bearer"]:
					_lc("quest reward flag '%s'" % fl, L.flags.has(fl))
				_lc("a hundred-percent: every quest done", _lc_q >= L.QUEST_ORDER.size())
			return fin
		"companions":
			if _film_t == 12:
				_lc_companions()
			return _film_t >= 30
		"save":
			if _film_t == 12:
				_lc_save()
			return _film_t >= 30
		"ride":
			return _lc_ride()
		"doors":
			return _lc_doors()
		"errand":                                             # (an errand made by the world's own maker, of the kind named; the quests' own were slay-errands)
			if _film_t == 12:
				for sk in f.get("skip", []):                          # Claude, 2026-12-11: places already tried by an earlier stage
					play._given[str(sk)] = true
				var at0: Vector2 = outside_at()
				var reg0: int = _region_at(at0)
				var eb: Dictionary = society._task_of(str(f["kind"]), at0, reg0, play._region_level(reg0))
				if eb.is_empty():
					_lc("an errand of kind '%s' can be made" % str(f["kind"]), false)
					return true
				eb["title"] = "Check: " + str(eb["title"])
				play._add_bounty(eb)
				_lk_b = eb
				_lk_kind = "errand"
				_lk_id = ""
				_lk_ph = 0
				_lk_t = 0
				_lk_made = 0
				_lk_sw = 0
				_lk_door = []
				return false
			if _film_t > 12:
				_lk_drive()
				return _lk_kind == ""
			return false
		"corvin":
			return _lk_corvin()
		"save2":
			if _film_t == 12:
				_lk_save()
			return _film_t >= 30
		"touch0", "touch1", "touch2":
			return _lk_touch(stage)
		"lift":
			if _film_t == 12:
				play._menu_open = false
				L.talk("garrow")
				var r := _lc_pick("Ride the Great Lift")
				_lc("Garrow offers the Great Lift once the cog is cast", r == "ok", "row: " + r)
				_lc("the lift carries you up out of Lumenhollow", not _in_city, "hero at %s, pier at %s" % [str(hero.global_position), str(_city_from[0])])
				print("LC DONE  pass=%d  fail=%d" % [_lc_pass, _lc_fail])
			return _film_t >= 40
	return true


## buying, letting, furnishing, collecting, and how the rent counts the days
func _lc_houses() -> void:
	var L = lumen
	play.gold = 20000
	L.talk("reeve")
	_lc("the Reeve offers the houses", _lc_pick("Houses") == "ok")
	var g0: int = play.gold
	var r := _lc_pick("Buy Mosslight")
	_lc("buy Mosslight Cottage from the Reeve's menu", r == "ok" and L.owns("moss"), "row %s, paid %d (price %d)" % [r, g0 - play.gold, L.price_of("moss")])
	_lc("the price taken is the price shown", g0 - play.gold == L.price_of("moss"))
	r = _lc_pick("Let it to a tenant")
	_lc("let it to a tenant", r == "ok" and str(L.own["moss"]["use"]) == "let" and str(L.own["moss"]["who"]) != "", "tenant: %s" % str(L.own["moss"]["who"]))
	var rent0: int = L.rent_of("moss")
	r = _lc_pick("Furnish it")
	_lc("furnish: rent goes up a quarter", r == "ok" and L.rent_of("moss") == int(round(28 * 1.25)), "rent %d -> %d" % [rent0, L.rent_of("moss")])
	var d0 := day_n
	day_n += 4
	_lc("four days later four days of rent are waiting", L.due("moss") == 4 * L.rent_of("moss"), "due %d, rent %d a day" % [L.due("moss"), L.rent_of("moss")])
	L.talk("reeve")
	g0 = play.gold
	var owed: int = L.due_all()
	r = _lc_pick("Collect your rents")
	_lc("collect the rent at the Reeve", r == "ok" and play.gold - g0 == owed and L.due("moss") == 0, "+%d gold (owed %d), left %d" % [play.gold - g0, owed, L.due("moss")])
	day_n += 40
	_lc("the Reeve holds at most a week of rent", L.due("moss") == L.RENT_DAYS * L.rent_of("moss"), "due %d after 40 days" % L.due("moss"))
	day_n = d0 + 44
	var rb: int = L.rents
	L.collect()
	_lc("rents collected, ever, adds up", L.rents > rb, "total %d" % L.rents)
	# the real clock: a day turns at midnight, and the rent counts it
	L.own["moss"]["from"] = day_n
	var dn := day_n
	day_t = 0.9995
	_lc_x0 = float(dn)
	play._menu_open = false


func _lc_clock_check() -> void:
	var L = lumen
	_lc("midnight turns the day and the rent counts it", day_n == int(_lc_x0) + 1 and L.due("moss") == L.rent_of("moss"), "day %d -> %d, due %d" % [int(_lc_x0), day_n, L.due("moss")])


## every quest, each step through the menu the player would use; a 'find' by standing on its spot
func _lc_quests() -> bool:
	var L = lumen
	if _lc_hold > 0:
		_lc_hold -= 1
		return false
	if _lc_q >= L.QUEST_ORDER.size():
		return true
	var id := str(L.QUEST_ORDER[_lc_q])
	var Q: Dictionary = L.QUESTS[id]
	if L.q_done(id):
		if _lc_spot != "":
			_lc("quest %s: standing on '%s' finds it (the city's own trigger)" % [id, _lc_spot], true)
		_lc("quest %s - %s" % [id, str(Q["name"])], true, "gold now %d" % play.gold)
		_lc_q += 1
		_lc_guard = 0
		_lc_spot = ""
		play._menu_open = false
		return false
	_lc_guard += 1
	if _lc_guard > 18:
		_lc("quest %s - %s" % [id, str(Q["name"])], false, "stuck at step %d" % L.q_at(id))
		_lc_q += 1
		_lc_guard = 0
		return false
	var st: int = L.q_at(id)
	if _lc_spot != "" and st > _lc_st:                     # the city noticed the party standing on it
		_lc("quest %s: standing on '%s' finds it (the city's own trigger)" % [id, _lc_spot], true)
		_lc_spot = ""
	var who: String = str(Q["giver"]) if st < 0 else str(L._who(id))
	var r := ""
	if st < 0:
		if id == "bearer":
			for fk in ["watch", "glass", "moss"]:
				L.add_pts(fk, int(L.TIER_PTS[L.TIER_PTS.size() - 1]))
		L.talk(who)
		r = _lc_pick("Quest: " + str(Q["name"]))
		if r != "ok":
			_lc("quest %s begins at %s" % [id, who], false, "row: " + r)
			_lc_q += 1
			_lc_guard = 0
		play._menu_open = false
		return false
	var s: Dictionary = L._step(id)
	var kind := str(s.get("t", ""))
	match kind:
		"find":
			if _lc_spot != str(s["spot"]):
				_lc_spot = str(s["spot"])
				_lc_st = st
				if not city.SPOTS.has(_lc_spot):
					_lc("quest %s: spot '%s' is on the city's map" % [id, _lc_spot], false)
					L.found(_lc_spot)
					return false
				hero.global_position = city.global_position + city.SPOTS[_lc_spot] * T
				cam.position = hero.global_position
				_lc_hold = 90
				return false
			_lc("quest %s: standing on '%s' finds it" % [id, _lc_spot], L.q_at(id) > _lc_st)
			if L.q_at(id) <= _lc_st:
				L.found(_lc_spot)
			_lc_spot = ""
		"look":
			if _lk_on:                                        # (walk up the street, in at the Spire's door, to the telescope)
				_lk_kind = "look"
				_lk_id = id
				_lk_st = st
				_lk_ph = 0
				_lk_t = 0
				return false
			day_t = 0.5
			var q0: int = L.q_at(id)
			L.room_use("lum:starwell")
			_lc("the Star Well shows nothing by day", L.q_at(id) == q0)
			day_t = 0.96
			L.room_use("lum:starwell")
			_lc("the Star Well shows a star by night", L.q_at(id) > q0)
			day_t = 0.5
		"bring":
			for k in s["what"]:
				play.forage.mats[k] = int(play.forage.mats.get(k, 0)) + int(s["what"][k])
			L.talk(who)
			r = _lc_pick("hand over")
		"task":
			L.talk(who)
			r = _lc_pick("take the errand")
			if r == "ok":
				var made := false
				for b in play.bounties.duplicate():
					if str(b.get("sq", "")) == id:
						made = true
						if _lk_on:                                # (up to the surface, and the foes are really killed)
							_lk_b = b
							_lk_kind = "errand"
							_lk_id = id
							_lk_st = st
							_lk_ph = 0
							_lk_t = 0
							_lk_made = 0
							_lk_sw = 0
							_lk_door = []
						else:
							play._complete(b)
				_lc("quest %s: the errand became a bounty%s" % [id, "" if _lk_on else " that finishes the step"], made)
		_:
			L.talk(who)
			r = _lc_pick(str(s.get("row", "")))
	if r != "" and r != "ok":
		_lc("quest %s step %d (%s) with %s" % [id, st, kind, who], false, "menu row '%s': %s" % [str(s.get("row", "")), r])
		_lc_q += 1
		_lc_guard = 0
	play._menu_open = false
	return false


func _lc_companions() -> void:
	var L = lumen
	var inn_has: bool = false
	for g in L.guests("inn", "rooms"):
		if str(g[2]) == "npc:corvin":
			inn_has = true
	_lc("Corvin waits in the inn's upper room", inn_has)
	play.gold = 20000
	L.talk("corvin")
	var r := _lc_pick("Ask Corvin")
	_lc("Corvin's menu offers to ask him", r == "ok", r)
	r = _lc_pick("Ask Corvin to join you")
	_lc("Corvin joins once his warrant is torn up", r == "ok" and society.recruited.has("corvin"), "row %s, party %s" % [r, str(society.party)])
	var gone := true
	for g in L.guests("inn", "rooms"):
		if str(g[2]) == "npc:corvin":
			gone = false
	_lc("Corvin leaves the room once he walks with you", gone)
	play._menu_open = false
	for who in ["brannoch", "sela"]:
		L.talk(who)
		r = _lc_pick("Ask " + who.capitalize())
		var r2 := _lc_pick("to join you")
		_lc("%s can be won" % who.capitalize(), r2 == "ok" and society.recruited.has(who), "rows %s / %s" % [r, r2])
		play._menu_open = false
	_lc("a party of two and the rest resting", society.party.size() <= 2, str(society.party))
	society.apply_party()


func _lc_save() -> void:
	var L = lumen
	var keep: String = play._save_path
	play._save_path = "user://emberdeep_save_test.json"             # never Sir's own save
	var path: String = play._save_path
	play.save_game(true)
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	_lc("the game writes a save while in Lumenhollow", d is Dictionary)
	if d is Dictionary:
		_lc("the save holds Lumenhollow and Solmere both", d.has("lumen") and d.has("solmere"), str(d.keys().size()) + " keys")
		var c = d.get("city")
		_lc("the save remembers the game was kept in the City Below", c is Array and c.size() >= 4 and str(c[3]) == "lumen", str(c))
		var before_l = _lc_norm(L.save_state())
		var before_s = _lc_norm(solmere.save_state())
		L.own = {}
		L.rents = 0
		L.q = {}
		L.flags = {}
		L.pts = {"watch": 0, "glass": 0, "moss": 0}
		solmere.q = {}
		solmere.flags = {}
		L.load_state(d["lumen"])
		solmere.load_state(d["solmere"])
		_lc("Lumenhollow comes back whole from the save (houses, quests, standing)", _lc_same(_lc_norm(L.save_state()), before_l), "own %s" % str(L.own.keys()))
		_lc("Solmere comes back whole from the same save", _lc_same(_lc_norm(solmere.save_state()), before_s))
		_lc("the houses, rents and quests survive: moss let, quests done", L.owns("moss") and L.q_done("moonstag") and L.q_done("deserter"))
		if c is Array and c.size() >= 4:                             # the game is loaded: it puts you back in the city it was kept in
			leave_city(_city_from[0], str(_city_from[1]))
			enter_city(str(c[2]), true, str(c[3]))
			_lc("resuming puts you back in Lumenhollow", _in_city and _city_id == "lumen")
			hero.global_position = city.global_position + Vector2(45.5, 46.6) * T
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	play._save_path = keep
	play._menu_open = false


func _lc_ride() -> bool:
	var T0 := _film_t
	var L = lumen
	var spot: Vector2 = city.global_position + Vector2(40.0, 47.0) * T
	if T0 == 13:
		mounts.give("horse", "check")
		mounts.choose("horse")
		hero.global_position = spot
		cam.position = hero.global_position
		cam.reset_smoothing()
	elif T0 == 20:
		if mounts.riding:
			mounts.dismount(true)
		_lc_x0 = hero.global_position.x
	elif T0 > 20 and T0 <= 120:
		hero.set_move_input(Vector2(1, 0))
	elif T0 == 121:
		var walked: float = hero.global_position.x - _lc_x0
		_lc_gold = int(walked)
		hero.set_move_input(Vector2.ZERO)
		hero.global_position = spot
		hero.velocity = Vector2.ZERO
	elif T0 == 130:
		mounts.toggle()
		_lc("X puts you in the saddle in Lumenhollow's streets", mounts.riding, mounts.out)
		_lc_x0 = hero.global_position.x
	elif T0 > 130 and T0 <= 230:
		hero.set_move_input(Vector2(1, 0))
	elif T0 == 231:
		var rode: float = hero.global_position.x - _lc_x0
		_lc("in the saddle you cover more ground than on foot", rode > float(_lc_gold) * 1.15, "on foot %d px, mounted %d px in 100 frames" % [_lc_gold, int(rode)])
		hero.set_move_input(Vector2.ZERO)
		_lc("the rider stays on the streets (not in a wall or the lake)", city.walkable(hero.global_position - city.global_position), str(hero.global_position - city.global_position))
		# the inn's door, mounted: where does the horse go?
		for d in city.doors:
			if str(d[1]) == "inn":
				hero.global_position = city.global_position + d[3] + Vector2(0, 60)
				hero.velocity = Vector2.ZERO
				_lc_dist = {"door": d}
	elif T0 > 231 and T0 <= 380:
		if _room == null:
			hero.set_move_input(Vector2(0, -1))
			_push_up = true
		else:
			if _lc_dt == 0:
				_lc_dt = T0
				_lc("walking up to a house's door mounted still goes in", true, "after %d frames" % (T0 - 231))
				_lc("the beast does not follow you indoors", not mounts.riding, "riding=%s" % str(mounts.riding))
			hero.set_move_input(Vector2.ZERO)
	elif T0 == 381:
		_push_up = false
		if _room == null:
			_lc("walking up to a house's door mounted still goes in", false, "never entered")
		else:
			_leave()
		_lc("back out in the street the beast is still yours", mounts.has("horse") and mounts.out == "horse")
		mounts.toggle()
		_lc("and you can mount again", mounts.riding)
		hero.global_position = spot + Vector2(120, 0)
		cam.position = hero.global_position
		cam.reset_smoothing()
		play._menu_open = false
	return T0 >= 420


## each door, walked to with the real hero by the street grid and pushed into; the shrine's included
func _lc_doors() -> bool:
	var L = lumen
	var Lc = city
	if _lc_door == 0 and _lc_dt == 0 and _lc_dist.is_empty():
		L.add_pts("watch", 0)
		for k in L.ESTATE_ORDER:
			if not L.owns(str(k)):
				play.gold = 20000
				L.buy(str(k))                                   # every house stands open
		if mounts.riding:
			mounts.dismount(true)
		day_t = 0.5
	if _lc_door >= Lc.doors.size():
		return true
	var d: Array = Lc.doors[_lc_door]
	var zone: Rect2 = d[0]
	if _room != null:
		_lc("door '%s' (%s): walked up and in" % [str(d[1]), str(d[2])], true, "%d frames" % _lc_dt)
		if _lk_kind == "look":                            # (the Star Well check stays inside, to use the telescope)
			return true
		_leave()
		_lc_door += 1
		_lc_dt = 0
		_lc_dist = {}
		_push_up = false
		_door_cool = 0.0
		play._menu_open = false
		return false
	if _lc_dist.is_empty():
		var goal := Vector2i(int(floor(zone.get_center().x / T)), int(floor((zone.end.y - 6.0) / T)))
		var seed_tile := goal
		if not Lc.walkable((Vector2(goal) + Vector2(0.5, 0.5)) * T):
			var found := false
			for rr in range(1, 4):
				for dy in range(-rr, rr + 1):
					for dx in range(-rr, rr + 1):
						var c := goal + Vector2i(dx, dy)
						if not found and Lc.walkable((Vector2(c) + Vector2(0.5, 0.5)) * T):
							seed_tile = c
							found = true
		var dist := {seed_tile: 0}
		var q: Array = [seed_tile]
		var far := seed_tile
		while not q.is_empty():
			var c: Vector2i = q.pop_front()
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + o
				if dist.has(n) or not Lc.walkable((Vector2(n) + Vector2(0.5, 0.5)) * T):
					continue
				dist[n] = int(dist[c]) + 1
				q.append(n)
				if int(dist[n]) <= 9:
					far = n
		_lc_dist = dist
		_lc_dist["seed"] = seed_tile
		hero.global_position = Lc.global_position + (Vector2(far) + Vector2(0.5, 0.5)) * T
		hero.velocity = Vector2.ZERO
		cam.position = hero.global_position
		cam.reset_smoothing()
		_lc_dt = 1
		return false
	_lc_dt += 1
	if _lc_dt > 520:
		_lc("door '%s' (%s): walked up and in" % [str(d[1]), str(d[2])], false, "stuck at %s, door zone %s" % [str(hero.global_position - Lc.global_position), str(zone)])
		_lc_door += 1
		_lc_dt = 0
		_lc_dist = {}
		_push_up = false
		hero.set_move_input(Vector2.ZERO)
		return false
	var loc: Vector2 = hero.global_position - Lc.global_position
	var here := Vector2i(int(floor(loc.x / T)), int(floor(loc.y / T)))
	var seed_t: Vector2i = _lc_dist["seed"]
	var best := here
	var bd: int = int(_lc_dist.get(here, 9999))
	for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n2: Vector2i = here + o
		if _lc_dist.has(n2) and n2 != Vector2i(0, 0) and int(_lc_dist[n2]) < bd:
			bd = int(_lc_dist[n2])
			best = n2
	if here == seed_t or bd == 0:
		hero.set_move_input(Vector2(0, -1))                  # at the door: push up into it
		_push_up = true
	else:
		var tgt := (Vector2(best) + Vector2(0.5, 0.5)) * T
		hero.set_move_input((tgt - loc).normalized())
		_push_up = false
	return false


## Claude, 2026-12-11: film mode "lumkill". While an errand or the Star Well is under way this has the party's frames.
func _lk_drive() -> bool:
	if not _lk_on:
		return false
	if _lk_kind == "errand":
		_lk_errand()
		return true
	if _lk_kind == "look":
		_lk_look()
		return true
	return false


## the hero walks at the nearest foe (or the dungeon's keeper) and swings his own blade at it every 12th frame
func _lk_fight(keeper_first: bool) -> void:
	var tgt = null
	if keeper_first and _dun != null and _dun.boss != null and is_instance_valid(_dun.boss) and not _dun.boss.dead:
		tgt = _dun.boss
		_dun.boss.engage()
	else:
		var bd := 900.0
		for e in combat.enemies:
			if is_instance_valid(e) and not e.dead:
				var dd: float = e.global_position.distance_to(hero.global_position)
				if dd < bd:
					bd = dd
					tgt = e
	if tgt == null:
		hero.set_move_input(Vector2.ZERO)
		return
	var to: Vector2 = tgt.global_position - hero.global_position
	if to.length() > 48.0:
		hero.set_move_input(to.normalized() * 0.9)
	else:
		hero.set_move_input(Vector2.ZERO)
		if _lk_t % 12 == 0:
			hero.want_attack(to.normalized())
			_lk_sw += 1


## a hunt's foes come three at a time, made the way the world makes them (so the kill is counted as a real one)
func _lk_feed(b: Dictionary) -> void:
	var alive := 0
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and str(e.get("kind")) == str(b["kind"]):
			alive += 1
	var left: int = int(b["need"]) - int(b["have"])
	if alive < mini(3, left) and _lk_made < int(b["need"]) + 8 and _lk_t % 20 == 0:
		var k := _lk_made % 4
		var pos: Vector2 = hero.global_position + Vector2(110.0 + 20.0 * k, -50.0 + 33.0 * k)
		var ft: Vector2i = world._free_tile(Vector2i(int(pos.x / T), int(pos.y / T)))
		if ft.x >= 0:
			pos = (Vector2(ft) + Vector2(0.5, 0.5)) * T
		var e = _spawn_enemy(str(b["kind"]), pos, play._region_level(_region_at(pos)))
		if e != null:
			_film_pack.append(e)
			_lk_made += 1


## an errand of the Deepwatch: up to the surface, the foes really killed, back down; the quest must have moved on
func _lk_errand() -> void:
	var L = lumen
	var b: Dictionary = _lk_b
	var id := _lk_id
	var typ := str(b.get("type", ""))
	_lk_t += 1
	combat.hp = combat.hp_max                             # (the errand is on trial, not the hero's health)
	match _lk_ph:
		0:
			play._menu_open = false
			hero.set_move_input(Vector2.ZERO)
			if _in_city:
				leave_city(_city_from[0], str(_city_from[1]))
			_lk_ph = 1
			_lk_t = 0
		1:
			if _lk_t == 60 and typ == "slay":
				var ft: Vector2i = world._free_tile(Vector2i(int(b["target"].x / T), int(b["target"].y / T)) + Vector2i(0, 2))
				hero.global_position = (Vector2(ft) + Vector2(0.5, 0.5)) * T if ft.x >= 0 else b["target"]
				cam.position = hero.global_position
				cam.reset_smoothing()
			elif _lk_t == 60 and typ == "clear":              # (the way down is only in the world once the land round it has streamed in)
				var ft3: Vector2i = world._free_tile(Vector2i(int(b["target"].x / T), int(b["target"].y / T)) + Vector2i(0, 4))
				hero.global_position = (Vector2(ft3) + Vector2(0.5, 0.5)) * T if ft3.x >= 0 else b["target"]
				pip.global_position = hero.global_position + Vector2(-30, 30)
				ione.global_position = hero.global_position + Vector2(30, 30)
				cam.position = hero.global_position
				cam.reset_smoothing()
			elif typ == "clear" and _lk_t >= 150 and _lk_door.is_empty() and _lk_t % 30 == 0:
				var nd := 1e18
				var near := ""
				for cell in _doors:
					for d in _doors[cell]:
						if d.size() > 4 and d[4] is Dictionary:
							var dd2: float = d[0].distance_squared_to(hero.global_position)
							if str(d[4].get("name", "")) == str(b["place"]) and dd2 < nd:
								nd = dd2
								_lk_door = d
							elif dd2 < 1000000.0:
								near += "%s (%.0f px), " % [str(d[4].get("name", "")), sqrt(dd2)]
				if not _lk_door.is_empty():
					hero.global_position = _lk_door[0] + Vector2(0, 34)
					cam.position = hero.global_position
					cam.reset_smoothing()
					_lk_made = _lk_t                              # (the door found: in 50 frames the hero goes down)
				elif _lk_t >= 450:
					var ring: Array = []
					for cell in _doors:
						for d in _doors[cell]:
							if d.size() > 4 and d[4] is Dictionary:
								ring.append([d[0].distance_to(hero.global_position), str(d[4].get("name", "")), str(d[4].get("kind", "")), d[0]])
					ring.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
					var rs := ""
					for q in mini(4, ring.size()):
						rs += "%s [%s] %.0f px at %s; " % [str(ring[q][1]), str(ring[q][2]), float(ring[q][0]), str(ring[q][3])]
					print("LK the place: %s" % JSON.stringify(world.place(str(b["place"]))))
					print("LK in the play list: %s" % str(play._places.filter(func(p): return str(p[0]) == str(b["place"]))))
					_lc("quest %s: the place '%s' has a door in the world" % [id, str(b.get("place", ""))], false, "target %s, hero %s; ways down within 1000 px: %s; the nearest ways down anywhere: %s (%d known)" % [str(b["target"]), str(hero.global_position), near, rs, ring.size()])
					b["lkfail"] = true
					play._complete(b)
					_lk_ph = 3
					return
			elif typ == "clear" and not _lk_door.is_empty() and _lk_t == _lk_made + 50:
				_enter_dungeon(_lk_door)
			if (typ == "hunt" and _lk_t >= 60) or (typ == "slay" and _lk_t >= 70) or (typ == "clear" and _dun != null) or (typ not in ["hunt", "slay", "clear"] and _lk_t >= 60):
				_lk_ph = 2
				_lk_t = 0
		2:
			if not play.bounties.has(b):
				_lk_ph = 3
				_lk_t = 0
				hero.set_move_input(Vector2.ZERO)
				return
			if _lk_t > 5000:
				b["lkfail"] = true
				var why := ""
				if _dun != null:
					var kb = _dun.boss
					why = "; in the dungeon (dread %s, level %d, hero level %d)" % [str(_dun.dread), int(_dun.level), int(combat.level)]
					if kb != null and is_instance_valid(kb):
						why += "; keeper '%s' hp %.0f/%.0f, state %s, %.0f px away, dead %s" % [str(kb.display_name), float(kb.hp), float(kb.hp_max), str(kb.state), kb.global_position.distance_to(hero.global_position), str(kb.dead)]
					else:
						why += "; no keeper standing (boss %s)" % str(kb)
				else:
					why = "; hero at %s (not in a dungeon), door %s" % [str(hero.global_position), str(_lk_door.size())]
				_lc("quest %s: errand '%s' killed for real" % [id, str(b["title"])], false, "timed out after %d swings%s%s" % [_lk_sw, (", %d foes made" % _lk_made) if typ == "hunt" else "", why])
				play._complete(b)
				return
			if typ == "clear" and play.cleared.has(str(b.get("place", ""))):
				# the keeper fell (the hoard and the "cleared" banner): the bounty pays once the hero is out in the open, as it does
				# for a player (play._update_bounties only looks outdoors), so walk out, then wait for it
				hero.set_move_input(Vector2.ZERO)
				if not b.has("lkclr"):
					b["lkclr"] = _lk_t
					_lc("quest %s: the keeper of '%s' fell to the hero's blade" % [id, str(b.get("place", ""))], _lk_sw > 0, "%d swings" % _lk_sw)
				elif _dun != null and _lk_t >= int(b["lkclr"]) + 90:
					_leave_dungeon()
				return
			if typ == "hunt":
				_lk_feed(b)
			if typ == "clear" and _dun != null and _lk_t == 25:
				var dn = _dun
				hero.global_position = dn.global_position + dn.room_centre(1) + Vector2(0, 3.5 * T)
				pip.global_position = hero.global_position + Vector2(-26, 14)
				ione.global_position = hero.global_position + Vector2(26, 14)
				cam.position = hero.global_position
				cam.reset_smoothing()
			_lk_fight(typ == "clear")
		3:
			var how := ""
			match typ:
				"hunt":
					how = "%d of %d %s slain" % [int(b.get("have", 0)), int(b.get("need", 0)), str(b.get("kind", ""))]
				"slay":
					var n = b.get("node")
					how = "%s felled" % str(b.get("name", "")) if n == null or not is_instance_valid(n) or n.dead else "(its foe still stands?)"
				"clear":
					how = "%s cleared: %s" % [str(b.get("place", "")), str(play.cleared.has(str(b.get("place", ""))))]
			if not b.has("lkfail"):
				_lc("quest %s: errand '%s' (%s) finished by real kills" % [id, str(b["title"]), typ], _lk_sw > 0, "%s; %d swings%s" % [how, _lk_sw, (", %d foes made" % _lk_made) if typ == "hunt" else ""])
			if _dun != null:
				_leave_dungeon()
			_lk_ph = 4
			_lk_t = 0
		4:
			if _lk_t >= 20:
				enter_city("Gallowsport", true, "lumen")
				_lk_ph = 5
				_lk_t = 0
		5:
			if _lk_t < 40:
				return
			if id != "":
				var adv: bool = L.q_at(id) > _lk_st or L.q_done(id)
				_lc("quest %s: the real kill moved the quest on" % id, _in_city and _city_id == "lumen" and adv and not L.flags.has("t_" + id), "step %d -> %d, back in the city: %s" % [_lk_st, L.q_at(id), str(_in_city)])
			else:
				_lc("back down in Lumenhollow after the errand", _in_city and _city_id == "lumen")
			hero.global_position = city.global_position + Vector2(45.5, 46.6) * T
			cam.position = hero.global_position
			cam.reset_smoothing()
			_lk_kind = ""
			_lk_b = null
			_lc_guard = 0
			_lc_hold = 20


## the Star Well, the way a player gets to it: up the street, in at the Spire's door, to the telescope, E by day and by night
func _lk_look() -> void:
	var L = lumen
	var id := _lk_id
	_lk_t += 1
	match _lk_ph:
		0:
			hero.set_move_input(Vector2.ZERO)
			day_t = 0.5
			_lk_made = -1
			for i in city.doors.size():
				if str(city.doors[i][1]) == "spire":
					_lk_made = i
			if _lk_made < 0:
				_lc("quest %s: the Star Spire has a door" % id, false)
				_lk_kind = ""
				L.room_use("lum:starwell")
				return
			_lc_door = _lk_made
			_lc_dt = 0
			_lc_dist = {}
			_lk_ph = 1
			_lk_t = 0
		1:
			var inside := _lc_doors()
			if _room != null and inside:
				_push_up = false
				hero.set_move_input(Vector2.ZERO)
				_lk_ph = 2
				_lk_t = 0
			elif _lc_door != _lk_made:                      # (the walk gave up: it has said so)
				_lk_kind = ""
				day_t = 0.96
				L.room_use("lum:starwell")
				day_t = 0.5
		2:
			var found := false
			var tgt := Vector2.ZERO
			for u in _room.uses:
				if str(u[1]) == "lum:starwell":
					tgt = _room.global_position + u[0]
					found = true
			if not found:
				_lc("quest %s: the Spire has a telescope to look through" % id, false)
				_leave()
				_lk_kind = ""
				return
			if not _use_here.is_empty() and str(_use_here[1]) == "lum:starwell":
				hero.set_move_input(Vector2.ZERO)
				_lk_ph = 3
				_lk_t = 0
			elif _lk_t > 500:
				_lc("quest %s: walked to the telescope" % id, false, "hero %s, telescope %s" % [str(hero.global_position), str(tgt)])
				_leave()
				_lk_kind = ""
			else:
				hero.set_move_input((tgt - hero.global_position).normalized() * 0.8)
		3:
			day_t = 0.5
			var q0: int = L.q_at(id)
			_use()
			_lc("the Star Well shows nothing by day (walked to the telescope, E)", L.q_at(id) == q0, "hint was '%s'" % str(_hint.text))
			day_t = 0.96
			_use()
			_lc("the Star Well shows a star by night (walked to the telescope, E)", L.q_at(id) > q0, "step %d -> %d" % [q0, L.q_at(id)])
			day_t = 0.5
			_leave()
			_lc_door = 0
			_lc_dt = 0
			_lc_dist = {}
			_push_up = false
			hero.global_position = city.global_position + Vector2(45.5, 46.6) * T
			cam.position = hero.global_position
			cam.reset_smoothing()
			_lk_kind = ""
			_lc_guard = 0
			_lc_hold = 20


## Corvin: won through the menus, put in the party through the party page, then seen walking with the hero
func _lk_corvin() -> bool:
	var L = lumen
	var t := _film_t
	if t == 12:
		play._menu_open = false
		L.talk("corvin")
		var r := _lc_pick("Ask Corvin")
		var r2 := _lc_pick("Ask Corvin to join you")
		_lc("Corvin can be won (the deserter's debt is paid)", r2 == "ok" and society.recruited.has("corvin"), "rows %s / %s" % [r, r2])
		play._menu_open = false
		society.party_menu()
		var r3 := _lc_pick("Corvin")
		play._menu_open = false
		_lc("the party page puts Corvin in a slot", r3 == "ok" and society.party.has("corvin") and society.party.size() == 2, "%s, party %s" % [r3, str(society.party)])
		var slot = ione if society.party.size() > 1 and str(society.party[1]) == "corvin" else pip
		_lc("the slot takes Corvin's face", str(slot.sprite_name) == "corvin" and slot._meta.has("corvin") and not slot.away and slot.visible, "sprite '%s'" % str(slot.sprite_name))
		_lk_door = [slot]
	elif t == 16:
		_lk_p0 = _lk_door[0].global_position
		_lk_far = 0.0
	elif t > 16 and t <= 200:
		var dir := Vector2(1, 0) if t < 110 else Vector2(-1, 0)
		hero.set_move_input(dir * 0.8)
		_lk_far = maxf(_lk_far, _lk_door[0].global_position.distance_to(_lk_p0))
	elif t == 201:
		hero.set_move_input(Vector2.ZERO)
		var gap: float = _lk_door[0].global_position.distance_to(hero.global_position)
		_lc("Corvin follows the hero through the streets", _lk_far > 40.0 and gap < 140.0, "moved %.0f px, ends %.0f px from the hero" % [_lk_far, gap])
	return t >= 215


## every part of the save reloaded from what it wrote, then the whole saved again: the two saves must agree
func _lk_save() -> void:
	var keep: String = play._save_path
	play._save_path = "user://emberdeep_save_test.json"             # never Sir's own save
	var path: String = play._save_path
	play.save_game(true)
	var d1 = JSON.parse_string(FileAccess.get_file_as_string(path))
	_lc("the whole game writes a save", d1 is Dictionary, "%d keys" % (d1.size() if d1 is Dictionary else 0))
	if d1 is Dictionary:
		var mods := {"lumen": lumen, "solmere": solmere, "society": society, "pets": pets, "mounts": mounts, "forage": play.forage, "fish": play.fish,
			"joint": play.joint, "gems": play.gems, "calling": play.calling, "tips": play.tutor, "loot": play.loot}
		for k in mods:
			var m = mods[k]
			if m == null or not m.has_method("save_state") or not m.has_method("load_state"):
				_lc("part '%s' can be saved and loaded" % k, false)
				continue
			var a = _lc_norm(m.save_state())
			m.load_state(_lc_norm(a))
			var b = _lc_norm(m.save_state())
			_lc("part '%s' comes back whole from what it wrote" % k, _lc_same(a, b))
		play.save_game(true)
		var d2 = JSON.parse_string(FileAccess.get_file_as_string(path))
		var bad: Array = []
		if d2 is Dictionary:
			for k in d1:
				if not d2.has(k) or not _lc_same(d1[k], d2[k]):
					bad.append(str(k))
		var hard: Array = bad.filter(func(k): return k != "day")        # (the clock runs between the two saves)
		_lc("a second save, after every part reloaded, agrees with the first", d2 is Dictionary and hard.is_empty() and d2.size() == d1.size(), "differing: %s" % str(bad))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	play._save_path = keep
	play._menu_open = false


## a finger on the phone's screen: a real touch event, handed to the controls' own input code (which the film otherwise skips)
func _lk_tap(id: String) -> bool:
	touch._layout()
	var at := Vector2.ZERO
	for b in touch._buttons:
		if str(b[0]) == id:
			at = b[1]
	if at == Vector2.ZERO:
		return false
	var was := _film
	_film = false
	var dn := InputEventScreenTouch.new()
	dn.index = 0
	dn.position = at
	dn.pressed = true
	touch._input(dn)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = at
	up.pressed = false
	touch._input(up)
	_film = was
	return true


func _lk_touch(stage: String) -> bool:
	var t := _film_t
	var has := false
	if t == 12:
		play._menu_open = false
		if _in_city:
			leave_city(_city_from[0], str(_city_from[1]))
		if stage == "touch0":
			if mounts.riding:
				mounts.dismount(true)
			mounts.owned.clear()
			mounts.out = ""
		elif stage == "touch1":
			mounts.give("horse", "check")
			mounts.choose("horse")
		touch.film_show(Vector2.ZERO)
		touch._layout()
		for b in touch._buttons:
			if str(b[0]) == "mount":
				has = true
		if stage == "touch0":
			_lc("the phone shows no Mount button before you own a beast", not has)
		elif stage == "touch1":
			_lc("the phone shows a Mount button once you own a beast", has)
	elif t == 30 and stage != "touch0":
		_lc("before the tap the hero is %s" % ("on foot" if stage == "touch1" else "in the saddle"), mounts.riding == (stage == "touch2"))
		var ok := _lk_tap("mount")
		_lc("a touch lands on the Mount button", ok)
	elif t == 50 and stage != "touch0":
		if stage == "touch1":
			_lc("the tap puts the hero in the saddle", mounts.riding and hero.mount_mul > 1.0, "riding=%s, mount_mul=%s" % [str(mounts.riding), str(hero.mount_mul)])
		else:
			_lc("the second tap takes the hero down again", not mounts.riding and hero.mount_mul == 1.0, "riding=%s" % str(mounts.riding))
			print("LC DONE  pass=%d  fail=%d" % [_lc_pass, _lc_fail])
	return t >= 80


## Claude, 2026-12-11: "estate:<house>:<use>:<furnishing>": the film owns a Lumenhollow house (the test save only)
func _film_estate(what: String) -> void:
	var id := what.get_slice(":", 1)
	if lumen == null or not lumen.ESTATES.has(id):
		return
	if not lumen.owns(id):
		lumen.buy(id)
	for k in int(what.get_slice(":", 3)) - int(lumen.own[id]["furn"]):
		lumen.furnish(id)
	lumen.own[id]["from"] = int(day_n) - 3            # three days of rent waiting
	if str(lumen.own[id]["use"]) != what.get_slice(":", 2):
		lumen.set_use(id, what.get_slice(":", 2))
		lumen.own[id]["from"] = int(day_n) - 3


## Claude, 2026-12-11: mounts in the open world. "ride": which beast; "do": walk (the default), charge, stand, menu, stable, indoors.
func _film_ride(f: Dictionary) -> bool:
	_film_t += 1
	var id := str(f["ride"])
	var what := str(f.get("do", "walk"))
	var dir: Vector2 = f.get("dir", Vector2(1, 0))
	if _film_t < 20:
		hero.set_move_input(Vector2.ZERO)
		return false
	if _film_t == 20:
		if _in_city:
			leave_city(_city_from[0], str(_city_from[1]))
		if mounts.riding:
			mounts.dismount(true)
		combat.level = maxi(combat.level, 20)
		combat.hp_max = 2000.0
		combat.hp = 2000.0
		if int(f.get("away", 0)) != 0:                 # out past the town's edge, where there is room to run
			var wt: Vector2i = world._free_tile(Vector2i(int(hero.global_position.x / T), int(hero.global_position.y / T)) + Vector2i(int(f["away"]), 0))
			if wt.x >= 0:
				hero.global_position = (Vector2(wt) + Vector2(0.5, 0.5)) * T
				pip.global_position = hero.global_position + Vector2(-30, 30)
				ione.global_position = hero.global_position + Vector2(30, 30)
				cam.position = hero.global_position
				cam.reset_smoothing()
		if id != "":
			if what == "walk":
				mounts.owned[id] = true # keep the unlock banner clear of the rider in stride captures
			else:
				mounts.give(id, "film")
			mounts.choose(id)
		else:                                          # the stable as a newcomer sees it
			mounts.owned.clear()
			mounts.out = ""
		match what:
			"menu":
				mounts.menu()
			"stable":
				mounts.stable(str(f.get("where", "world")), 1.0, "The inn's stable")
			"indoors":
				pass
			_:
				mounts.toggle()
		if what == "charge":
			for k in 3:
				var fe = _spawn_enemy("skel", hero.global_position + dir * (250.0 + 30.0 * k) + Vector2(0, -22 + 22 * k), 3)
				if fe != null:
					_film_pack.append(fe)
		print("film ride: %s riding=%s lift=%s" % [id, mounts.riding, hero.get("ride_lift")])
		return false
	match what:
		"menu", "stable":
			hero.set_move_input(Vector2.ZERO)
			return false
		"indoors":                                      # the nearest house: mount up outside, go in, try X inside
			hero.set_move_input(Vector2.ZERO)
			if _film_t == 30:
				var best: Array = []
				var bd := 1e18
				for cell in _doors:
					for d in _doors[cell]:
						if is_instance_valid(d[3]) and str(_bld[d[1]]["room"]) == "tavern":
							var dd: float = d[0].distance_squared_to(hero.global_position)
							if dd < bd:
								bd = dd
								best = d
				if not best.is_empty():
					hero.global_position = best[0] + Vector2(0, 30)
					cam.position = hero.global_position
					cam.reset_smoothing()
					mounts.toggle()
					_film_ride_door = best
			if _film_t == 60 and not _film_ride_door.is_empty():
				_enter(_film_ride_door)
			if _film_t == 90:
				mounts.toggle()
			return false
		"stand":
			if _film_t < 70:
				hero.set_move_input(dir * 0.8)
			elif _film_t == 70:
				mounts.toggle()
				hero.set_move_input(Vector2.ZERO)
			elif _film_t < 104:
				hero.set_move_input(Vector2(-0.5, 0.75))
			else:
				hero.set_move_input(Vector2.ZERO)
			return false
		"charge":
			hero.set_move_input(dir)
			if _film_t == 50:
				hero.want_attack(dir)
			return mounts._charge_t > 0.0 and mounts._charge_t < 0.16
	hero.set_move_input(dir * 0.8)
	if dir == Vector2.RIGHT and _film_t >= 40 and _film_t < 88:
		_ride_grab(id, _film_t - 40)
	return false


# Film only. Keep the original stills, plus two short strips of each gait.
func _ride_grab(id: String, frame: int) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var canvas_size := get_viewport().get_visible_rect().size
	var at := Vector2i(hero.get_global_transform_with_canvas().origin * Vector2(img.get_size()) / canvas_size)
	var src := Rect2i(at - Vector2i(180,272),Vector2i(360,320))
	if frame % 24 == 0:
		_ride_sheet = Image.create_empty(6*360,4*320,false,img.get_format())
	_ride_sheet.blit_rect(img,src,Vector2i(frame%6*360,frame%24/6*320))
	if frame % 24 == 23:
		_ride_sheet.save_png("%s/stride_%s_%d.png" % [_shots_dir,id,frame/24])
		_ride_sheet = null


## Claude, 2026-12-11: the film's party set down at a named place (or at a spot it stood at before)
func _film_goto(pname: String) -> void:
	var p: Dictionary = world.place(pname)
	var pos: Vector2 = _film_need_pos
	if not p.is_empty():
		pos = Vector2(p["x"], p["y"])
		var ft: Vector2i = world._free_tile(Vector2i(int(pos.x / T), int(pos.y / T)) + Vector2i(0, 4))
		if ft.x >= 0:
			pos = (Vector2(ft) + Vector2(0.5, 0.5)) * T
	elif pos == Vector2.ZERO:
		return
	hero.global_position = pos
	hero.velocity = Vector2.ZERO
	pip.global_position = pos + Vector2(-30, 30)
	ione.global_position = pos + Vector2(30, 30)
	cam.position = pos
	cam.reset_smoothing()


func _film_dungeon(f: Dictionary) -> bool:
	_film_t += 1
	hero.set_move_input(Vector2.ZERO)
	if _film_phase == 0:
		var need := str(f.get("need", ""))          # Claude, 2026-12-11: "need": "chasm" looks from place to place for a dungeon with a pit
		if need != "" and _film_t == 1 and _film_need_at != "":
			_film_goto(_film_need_at)
		if _film_t < 50:
			return false
		var best: Array = []
		var bd := 1e18
		for cell in _doors:
			for d in _doors[cell]:
				if d.size() > 4 and ((f.get("dun") in ["trial","passage"] and d[4].name==_film_list[_film_i][0]) or str(_bld[d[1]]["room"]) == str(f.get("want", "dungeon")) or (need != "" and str(_bld[d[1]]["room"]) in ["dungeon", "crypt"])):
					var dd: float = d[0].distance_squared_to(hero.global_position)
					if dd < bd:
						bd = dd
						best = d
		if best.is_empty() and need == "":
			return _film_t > 160
		if f["dun"] == "door":
			hero.global_position = best[0] + Vector2(0, 34)
			cam.position = hero.global_position
			cam.reset_smoothing()
		else:
			if not best.is_empty():
				play.cleared.erase(str(best[4]["name"]))
				_enter_dungeon(best)
			if need == "chasm" and (_dun == null or _dun.chasms.is_empty()) and _film_need_at == "":
				var tried := "nothing here" if best.is_empty() else str(best[4]["name"])
				if _dun != null:
					_leave_dungeon()
				var more := ["Emberdeep", "Old Barrow", "Rotfen Hollow", "The Ice Caves", "Solace, the Buried City", "Coldbrook", "Briarhome", "Gallowsport"]
				print("film: no pit in %s" % tried)
				if _film_try < more.size():
					_film_goto(more[_film_try])
					_film_try += 1
					_film_t = 0
					return false
				return true
			if need == "chasm" and _dun != null and _film_need_at == "":
				_film_need_at = str(best[4]["name"])
				_film_need_pos = best[0] + Vector2(0, 40)
				print("film: pits in %s: %s" % [_film_need_at, _dun.chasms])
			if _dun == null:
				return true
			combat.hp_max = 400.0 if not _dun.dread else 9000.0
			combat.hp = combat.hp_max
		_film_phase = 1
		_film_t = 0
		return false
	var what := str(f["dun"])
	if what == "door":
		return _film_t >= 60
	var dn = _dun
	if dn == null:
		return _film_t > 60
	if what=="passage": return f.check.floor_test(self,dn,_shots_dir)
	if what=="trial":
		if not f.has("trial"): f.trial=preload("res://lords_film.gd").new()
		return f.trial.frame(self,dn,_shots_dir,_film_i)
	if what == "widow":
		if not f.has("trial"):
			f.trial = preload("res://widow_film.gd").new()
		return f.trial.frame(self,dn,_shots_dir)
	if what in ["traps", "lever", "ambush", "gate", "elite", "key", "shrine", "phase", "chasm", "fall", "throw", "leap", "leapt"]:
		return _film_deep(dn, what)
	if _film_t == 8:
		var at := Vector2.ZERO
		match what:
			"room", "fight":
				at = dn.room_centre(2) + Vector2(0, 40)
			"boss", "clear":
				at = dn.room_centre(1) + Vector2(0, 3.5 * T)
			"map":
				at = Vector2(dn.W, dn.H) * T * 0.5
				cam.zoom = Vector2.ONE * 0.5
			_:
				at = dn.entry() + Vector2(0, -2.0 * T)
		hero.global_position = dn.global_position + at
		pip.global_position = hero.global_position + Vector2(-26, 14)
		ione.global_position = hero.global_position + Vector2(26, 14)
		cam.position = hero.global_position
		cam.reset_smoothing()
	if what == "fight" and _film_t > 20:
		var foe = null
		var fd := 1e9
		for e in combat.enemies:
			if is_instance_valid(e) and not e.dead:
				var dd: float = e.global_position.distance_to(hero.global_position)
				if dd < fd:
					fd = dd
					foe = e
		if foe != null:
			var to: Vector2 = foe.global_position - hero.global_position
			if to.length() > 48.0:
				hero.set_move_input(to.normalized() * 0.9)
			elif _film_t % 14 == 0:
				hero.want_attack()
		return _film_t >= 200
	if what == "boss" and _film_t > 30 and dn.boss != null and is_instance_valid(dn.boss):
		dn.boss.engage()
		if dn.boss.state == "tell" and _film_t > 90:
			return true
		return _film_t >= 260
	if what == "clear" and _film_t == 40 and dn.boss != null and is_instance_valid(dn.boss):
		combat.dot(dn.boss, dn.boss.hp + 1.0, Color.WHITE)
	if what == "clear":
		return _film_t >= 130
	return _film_t >= 70


## Claude, 2026-12-07: the film's shots of the harder dungeons (see the "deep" list)
func _film_deep(dn, what: String) -> bool:
	var put := func(local: Vector2) -> void:
		hero.global_position = dn.global_position + local
		pip.global_position = hero.global_position + Vector2(-26, 14)
		ione.global_position = hero.global_position + Vector2(26, 14)
		cam.position = hero.global_position
		cam.reset_smoothing()
	match what:
		"traps":
			var fl = null
			var sp = null
			var hall: Rect2 = Rect2(Vector2(dn.rooms[1].position), Vector2(dn.rooms[1].size)).grow(2.0)
			for t in dn.traps:
				if t["k"] == "flame" and fl == null and not hall.has_point(Vector2(t["c"])):
					fl = t
				if t["k"] == "spikes" and sp == null:
					sp = t
			var t0 = fl if fl != null else sp
			if t0 == null:
				return _film_t > 30
			var cell: Vector2i = t0["c"]
			if _film_t == 8:
				put.call((Vector2(cell) + Vector2(2.2, 2.0)) * T)
			var u := fmod(dn._clock + float(t0["ph"]), float(t0["per"]))
			return _film_t > 20 and ((t0["k"] == "flame" and u > 2.85 and u < 3.2) or (t0["k"] == "spikes" and u > 2.3)) or _film_t > 300
		"lever":                                        # Claude, 2026-12-10: a lever, two rats on its room's traps, the lever thrown
			var lv = null
			for k in dn.casks:
				if is_instance_valid(k) and k.kind == "lever":
					lv = k
					break
			if lv == null:
				print("film lever: this dungeon has no lever")
				return _film_t > 30
			if _film_t == 8:
				put.call(lv.global_position - dn.global_position + Vector2(-36, 8))
			if _film_t == 14:
				var n := 0
				for t in dn.traps:
					if int(t.get("room", -1)) == int(lv.get_meta("room", -2)) and n < 3:
						var fe = _spawn_enemy("rat", dn.global_position + (Vector2(t["c"]) + Vector2(0.5, 0.6 if t["k"] == "spikes" else 1.6)) * T, dn.level)
						if fe != null:
							fe.afflict("stun", 3.0)             # held where they stand, as foes crossing would be
							n += 2 if t["k"] == "flame" else 1
			if _film_t == 40:
				lv.hit(Vector2.RIGHT, {})
			return _film_t >= 52
		"chasm", "fall", "throw", "leap", "leapt":      # Claude, 2026-12-11: the pits (dungeon.gd)
			if dn.chasms.is_empty():
				print("film %s: this dungeon has no pit" % what)
				return _film_t > 30
			var cr: Rect2i = dn.chasms[0]
			var mid := (Vector2(cr.position) + Vector2(cr.size) * 0.5) * T
			var half := Vector2(cr.size) * T * 0.5
			if what == "chasm":
				if _film_t == 8:
					put.call(mid + Vector2(0, half.y + 1.3 * T))
					print("film chasm: %d pits, the first %s" % [dn.chasms.size(), cr])
				return _film_t >= 50
			if what == "fall":
				if _film_t == 8:
					put.call(mid + Vector2(0, half.y + 1.3 * T))
				if _film_t > 20 and dn.chasm_falls == 0:
					hero.set_move_input(Vector2(0, -0.8))
				return (dn.chasm_falls > 0 and dn._clock > dn._chasm_until - 0.45) or _film_t > 240
			if what in ["leap", "leapt"]:                   # run at the rim, dash: one picture in the air, one landed
				var rim := mid.x - half.x - 14.0
				var hx: float = hero.global_position.x - dn.global_position.x
				if _film_t == 8:
					put.call(mid + Vector2(-half.x - 1.8 * T, 0))
				if _film_t > 60 and _film_phase == 1:
					hero.set_move_input(Vector2(1, 0))
					if hx >= rim:
						hero.want_dash()
						_film_phase = 2
				elif _film_phase == 2:
					hero.set_move_input(Vector2(1, 0))
					if what == "leap" and hx > mid.x - 8.0:
						print("film leap: over the middle, dashing=%s falls=%d" % [hero.dashing(), dn.chasm_falls])
						return true
					if hx > mid.x + half.x + 20.0:
						_film_phase = 3
						_film_t = 400
				elif _film_phase == 3:
					if _film_t == 430:
						print("film leapt: landed past the pit, falls=%d hp=%d" % [dn.chasm_falls, int(combat.hp)])
					return _film_t >= 432
				return _film_t > 330 and _film_phase < 3
			# throw: the side of a pit with the longest run-up, two rats at its rim_at, then the charged heavy blow
			var out := Vector2(-1, 0)
			var run := -1
			for pr in dn.chasms:
				for od in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var c0: Vector2i = pr.position + pr.size / 2
					if od.x != 0:
						c0.x = pr.position.x - 1 if od.x < 0 else pr.end.x
					else:
						c0.y = pr.position.y - 1 if od.y < 0 else pr.end.y
					var n := 0
					while n < 5 and dn.is_floor(c0.x + od.x * n, c0.y + od.y * n) and not dn._chasm_cells.has(c0 + od * n):
						n += 1
					if n > run:
						run = n
						out = Vector2(od)
						cr = pr
			mid = (Vector2(cr.position) + Vector2(cr.size) * 0.5) * T
			half = Vector2(cr.size) * T * 0.5
			var rim_at: Vector2 = mid + out * (absf(out.x) * half.x + absf(out.y) * half.y)
			var side := Vector2(-out.y, out.x)
			if _film_t == 8:
				put.call(rim_at + out * minf(2.9, float(run) - 0.4) * T)
				print("film throw: the pit %s, from %s, %d tiles of run-up" % [cr, out, run])
			if _film_t == 10:                               # the place's own foes are cleared off the stage
				for e in combat.enemies.duplicate():
					if is_instance_valid(e) and not e.dead and e.global_position.distance_to(hero.global_position) < 520.0:
						combat.dot(e, 999999.0, Color.WHITE)
			if _film_t == 40:
				for k in 2:
					var fe2 = dn._foe("rat", rim_at + out * 10.0 + side * (-14.0 + 28.0 * k), dn.level, false)   # the dungeon's own foe: it knows the pit
					if fe2 != null:
						fe2.hp_max *= 30.0                        # so the blow throws it rather than killing it where it stands
						fe2.hp = fe2.hp_max
						fe2.afflict("stun", 8.0)
			if _film_t == 50:
				hero.face(-out)
				hero.heavy_down(-out)
			if _film_t > 50 and hero.heavy_held and hero.heavy_t >= 1.2:
				hero.heavy_up(-out)
			if _film_t > 50 and _film_t % 30 == 0 and _film_phase == 1:
				print("film throw: t=%d held=%s heavy_t=%.2f act=%s hp=%d" % [_film_t, hero.heavy_held, hero.heavy_t, hero.act, int(combat.hp)])
			if dn.chasm_kills > 0 and _film_phase == 1:
				_film_phase = 2
				_film_t = 600
				print("film throw: %d into the pit" % dn.chasm_kills)
			return (_film_phase == 2 and _film_t >= 606) or (_film_phase == 1 and _film_t > 500)
		"ambush":
			if dn.ambush_room < 0:
				return _film_t > 30
			if _film_t == 8:
				put.call(dn.room_centre(dn.ambush_room))
			return _film_t >= 70
		"gate":
			if not dn._gate_sets.has("boss"):
				return _film_t > 30
			var cells: Array = dn._gate_sets["boss"]["cells"]
			var mid: Vector2 = (Vector2(cells[cells.size() / 2]) + Vector2(0.5, 0.5)) * T
			var away: Vector2 = (mid - dn.room_centre(1)).normalized()
			if _film_t == 8:
				put.call(mid + away * 1.6 * T)
			return _film_t >= 40
		"elite":
			var kb = dn.keybearer
			if kb == null or not is_instance_valid(kb):
				return _film_t > 30
			if _film_t == 8:
				put.call(kb.global_position - dn.global_position + Vector2(0, 80))
				kb.engage()
			return _film_t >= 60
		"key":
			var kb2 = dn.keybearer
			if _film_t == 8 and kb2 != null and is_instance_valid(kb2) and not kb2.dead:
				put.call(kb2.global_position - dn.global_position + Vector2(0, 60))
				combat.dot(kb2, kb2.hp + 1.0, Color.WHITE)
			if _film_t == 40 and dn.key_node != null and is_instance_valid(dn.key_node):
				put.call(dn.key_node.position - dn.global_position + Vector2(0, 6))
			return _film_t >= 56
		"shrine":
			if dn.shrine_node == null:
				return _film_t > 30
			if _film_t == 8:
				combat.hp = combat.hp_max * 0.4
				put.call(dn.shrine_node.position - dn.global_position + Vector2(0, 26))
			return _film_t >= 40
		"phase":
			var b = dn.boss
			if b == null or not is_instance_valid(b):
				return _film_t > 30
			if _film_t == 8:
				put.call(dn.room_centre(1) + Vector2(0, 3.0 * T))
				b.engage()
			if _film_t == 20:
				combat.dot(b, b.hp_max * 0.7, Color.WHITE)
			return _film_t >= 70
	return _film_t >= 60
