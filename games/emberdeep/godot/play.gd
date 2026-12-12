extends Node2D
## Claude, 2026-12-07: the things to do in Emberdeep's open world, kept easy to read at a glance.
##   * every foe drops gold; coins hop out and fly to the hero. Elites and bosses drop more, and sometimes a potion
##   * healing potions: H (pad: D-pad up) heals 45%. Carry five; buy them at inns and chapels, find them in chests
##   * the smith makes your blade (+15% damage a step) and armour (+12 health, less harm a step) better for gold
##   * the innkeeper offers bounties: hunt so many of a foe, find a place, slay a named elite, face the dragon.
##     A bounty pays the moment it is done - no walking back. The tracker sits under the map; an arrow points the way
##   * treasure chests wait at lairs, landmarks, castles, dungeons and crypts: walk into one to open it
##   * shrines bless you (+5 health for good), beacons light as you pass (you rise at the nearest lit one),
##     and every place you explore gives experience
##   * the journal (Tab, pad Back) counts it all: bounties, shrines, chests, beacons, places, dragons
##   * T (pad D-pad down) travels to any lit beacon or explored town, when no foe is on you
##   * the game saves itself (every minute, at doors, on bounties and levels) and picks up where you left off

const Widow = preload("res://widow.gd")
const Loot = preload("res://loot.gd")   # Claude, 2026-12-07: gear to find, wear and trade
const CharScreen = preload("res://charscreen.gd")
const Tutor = preload("res://tutor.gd")     # Claude, 2026-12-09: the opening card, first steps, first-time tips   # Claude, 2026-12-09: the hero, the bag and the help, on one screen
const Forage = preload("res://forage.gd")   # Claude, 2026-12-10: gathering, the camp, treasure maps
const Calling = preload("res://calling.gd")   # Claude, 2026-12-10: the five callings, their skills (calling.gd)
const DungeonS = preload("res://dungeon.gd")   # Claude, 2026-12-07: the dread list
const POTION_COST := 20
const ROOM_COST := 10
const HONE_COST := 15
const BLESS_COST := 10
const RUMOUR_COST := 5
const MAX_BOUNTIES := 5                # Claude, 2026-12-07: more people give work now (people.gd)
const SAVE := "user://emberdeep_save.json"
const TOWNS := ["town", "city", "port", "village", "start", "homestead"]
const ROWS := 9                        # menu rows shown at once (long lists scroll)
const GOLD := Color(1.0, 0.82, 0.3)
const FIND_KINDS := ["dungeon", "crypt", "castle", "landmark", "lighthouse", "village", "town", "port", "city"]
const CHEST_KINDS := ["lair", "landmark", "castle", "dungeon", "crypt"]
const PLURAL := {"bulwark": "shieldbearers", "bowman": "bone archers", "sapper": "ash sappers", "charger": "dire wolves", "mender": "gloam menders",
	"caller": "gravecallers", "brood": "broodmothers", "spiderling": "spiderlings", "mimic": "mimics", "vampire": "vampires", "werewolf": "werewolves", "wolf": "wolves", "ghoul": "ghouls", "zombie": "zombies",
	"banshee": "banshees", "gargoyle": "gargoyles", "spider": "spiders", "lich": "liches", "cutthroat": "cutthroats", "assassin": "assassins",
	"rat": "rats", "bat": "bats", "skel": "skeletons", "shade": "shades", "cultist": "cultists",
	"knight": "hollow knights", "ratking": "rat kings"}
const ELITE_NAMES := ["Grimtooth", "Old Gnaw", "Ser Hollowmere", "the Ashen Squire", "Mother Mange", "Rustjaw",
	"Ser Wick the Drowned", "Bonelord Kael", "the Lantern-Eater", "Ser Gallow", "Fleabane", "the Mire Baron"]

var main
var combat
var hero
var world
var T := 32.0
var gold := 30
var potions := 3
var potion_max := 5
var blade := 0
var armour := 0
var bounties: Array = []           # Dictionaries: type, title, gold, xp, and per type: kind/need/have, target/radius, name/node
var bounties_done := 0
var shrines := 0
var visited := {}                  # place name -> true (explored, blessed or lit)
var lit := {}                      # beacon name -> position
var chests_open := {}              # place name -> true
var dragons := 0
var pit_best := 0                  # Claude, 2026-12-10: the furthest wave beaten in the Ember Pit
## Claude, 2026-12-10: ranks in the Pit [wave, title, the rarity of the piece it pays]; and a wager on this descent
const PIT_RANKS := [[5, "Ember Initiate", 2], [10, "Pit Fighter", 3], [15, "Ashen Champion", 3], [20, "Pit Lord", 4], [30, "Legend of the Pit", 4]]
var pit_rank := 0
var lords_felled := 0               # Claude, 2026-12-10: lords that walked the land, felled (roamer.gd)
var hunts := 0                      # Claude, 2026-12-10: beasts tracked and felled (hunt.gd)
var sieges := 0                     # Claude, 2026-12-10: night sieges broken (siege.gd)
var music_on := true                # Claude, 2026-12-10: the music (music.gd); F5
var joint                           # Claude, 2026-12-10: joint moves with companions (joint.gd)
var lord_day := -1                 # the day the last one set out: one a day
var pit_wager := {}                # {stake, wave, pay}: lost if you climb out or fall before the wave
var lords := {}                    # Claude, 2026-12-10: region -> true, the lords of the lands you have slain
var totals := {"shrine": 0, "beacon": 0, "chest": 0, "place": 0, "dungeon": 0}
var cleared := {}                  # Claude, 2026-12-07: dungeon or crypt name -> true (its boss slain)
var dun_open := {}                 # "place#chest" -> true: chests found down in the dungeons
var rifts := 0                     # Claude, 2026-12-07: Gloam rifts sealed (events.gd)
var loot                           # Claude, 2026-12-07: the bag, worn gear, the markets (loot.gd)
var sheet                          # Claude, 2026-12-09: the character screen (charscreen.gd)
var tutor                          # Claude, 2026-12-09: the tutorial (tutor.gd)
var forage
var weather                           # Claude, 2026-12-10: the sky (weather.gd)
var gems                              # Claude, 2026-12-10: sockets and gems (gems.gd)
var fish                              # Claude, 2026-12-10: fishing (fish.gd)
var calling                        # Claude, 2026-12-10: the hero's calling and skills (calling.gd)
var soc_data = null                # Claude, 2026-12-07: ranks, guilds, companions from the save (society.gd reads it)
var story_data = null              # Claude, 2026-12-07: the main story from the save (story.gd reads it)
var sol_data = null                # Claude, 2026-12-10: Solmere, the pets, and whether the game was kept in the city
var pets_data = null
var mounts_data = null             # Claude, 2026-12-10
var bell_data = null
var lum_data = null                # Claude, 2026-12-10: Lumenhollow
var city_data = null
var _places: Array = []            # [name, kind, pos px, radius px, region]
var _coins: Array = []
var _gold_pop := 0
var _gold_pop_t := 0.0
var _chests := {}                  # place name -> Chest node
var _chest_at := {}                # place name -> where its chest stands
var _given := {}                   # places already used for a bounty
var _menu_open := false
var _menu_title := ""
var _menu: Array = []              # [label, cost, enabled, action, arg]
var _menu_i := 0
var _menu_rects: Array = []
var _menu_at := Vector2.ZERO
var _journal_btn := Rect2()
var _journal := false
var _hud: Control
var _drink_cd := 0.0
var _tick := 0.0
var _banner_t := 0.0
var _banner_a := ""
var _banner_b := ""
var _glow: Texture2D
var _add: CanvasItemMaterial
var _dragon_paid := false
var _save_t := 60.0
var _save_path := SAVE
var _menu_top := 0


func setup(m) -> void:
	main = m
	combat = m.combat
	hero = m.hero
	world = m.world
	T = m.T
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow = _soft_dot(12)
	loot = Loot.new()
	loot.setup(self)
	gems = load("res://gems.gd").new()             # Claude, 2026-12-10: sockets and gems
	gems.setup(self)
	calling = Calling.new()                          # Claude, 2026-12-10 (before the save is read: it holds the calling)
	add_child(calling)
	calling.setup(self)
	forage = Forage.new()
	add_child(forage)
	forage.setup(self)
	fish = load("res://fish.gd").new()             # Claude, 2026-12-10: fishing
	add_child(fish)
	fish.setup(self)
	joint = load("res://joint.gd").new()            # Claude, 2026-12-10: joint moves with companions
	add_child(joint)
	joint.setup(self)
	weather = load("res://weather.gd").new()       # Claude, 2026-12-10
	add_child(weather)
	weather.setup(self)
	sheet = CharScreen.new()
	sheet.setup(self)
	tutor = Tutor.new()
	tutor.setup(self)
	for p in m.ed.get("places", []):
		var kind := str(p["kind"])
		var reg := int(p.get("region", 1))
		_places.append([str(p["name"]), kind, Vector2(float(p["x"]), float(p["y"])) * T, float(p.get("radius", 3)) * T, reg])
		if kind == "shrine":
			totals["shrine"] += 1
		elif kind == "beacon":
			totals["beacon"] += 1
		elif not (kind in ["start", "homestead"]):
			totals["place"] += 1
		if kind in CHEST_KINDS:
			totals["chest"] += 1
		if kind in ["dungeon", "crypt"]:
			totals["dungeon"] += 1
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_hud = Control.new()
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.draw.connect(_draw_hud)
	layer.add_child(_hud)
	combat.killed.connect(_on_killed)
	combat.leveled.connect(func(_l): save_game())
	if load_game():
		return
	tutor.new_game()
	# the first thing to do, given at once: a small hunt near home
	var reg0: int = m._region_at(hero.global_position)
	_add_bounty(_hunt(m._kind_for(reg0, 0), 5, _region_level(reg0)))


func _soft_dot(r: int) -> Texture2D:
	var n := r * 2 + 1
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - r, y - r).length() / (float(r) + 0.5)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _region_level(reg: int) -> int:
	for r in main.ed.get("regions", []):
		if int(r["id"]) == reg:
			return maxi(1, int(r["levels"][0]))
	return 1


func _say(t: String) -> void:
	main._say(t)


func menu_open() -> bool:
	return _menu_open or _journal or (sheet != null and sheet.open) or (tutor != null and tutor.card_open)


# ------------------------------------------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	if main == null:
		return
	_drink_cd = maxf(0.0, _drink_cd - delta)
	_banner_t = maxf(0.0, _banner_t - delta)
	if _gold_pop_t > 0.0:
		_gold_pop_t -= delta
		if _gold_pop_t <= 0.0 and _gold_pop > 0:
			combat.number(hero.global_position + Vector2(0, -60), "+%d gold" % _gold_pop, GOLD, false)
			_gold_pop = 0
	_update_coins(delta)
	if tutor != null:
		tutor.update(delta)
	# Claude, 2026-12-10: no calling yet (a new game once the opening card is read, or a save from before the callings):
	# the choice comes up by itself, and stays up until one is taken
	if calling.id == "" and not main._film and not menu_open() and combat.hp > 0.0 and main._fallen <= 0.0 \
			and not main.indoors() and (main.cut == null or not main.cut.playing) and not hero.busy():
		var calm := true
		for e in combat.enemies:
			if is_instance_valid(e) and not e.dead and e.state in ["chase", "tell", "act", "recover"]:
				calm = false
		if calm:
			sheet.pick_calling(true)
	_save_t -= delta
	if _save_t <= 0.0:
		save_game()
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.25
		if not main.indoors():
			_check_places()
			_update_chests()
			_update_bounties()
	_hud.queue_redraw()


# ------------------------------------------------------------------------------------------------ gold and potions
class Coin extends Node2D:
	var vel := Vector2.ZERO
	var h := 0.0
	var vh := 0.0
	var value := 1
	var t := 0.0
	var potion := false
	var fuel:=0.

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 5.0 if potion else 4.0, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var y := -h
		if fuel>0.:
			draw_texture_rect(preload("res://wick_art.gd").icon("oil"),Rect2(-11,y-23,22,23),false)
		elif potion:
			draw_circle(Vector2(0, y - 6), 5.5, Color(0.12, 0.02, 0.03))
			draw_circle(Vector2(0, y - 6), 4.5, Color(0.9, 0.16, 0.2))
			draw_rect(Rect2(-1.5, y - 14, 3, 4), Color(0.75, 0.62, 0.5))
			draw_circle(Vector2(-1.5, y - 7.5), 1.4, Color(1.0, 0.7, 0.7))
		else:
			draw_circle(Vector2(0, y - 4), 4.5, Color(0.35, 0.2, 0.02))
			draw_circle(Vector2(0, y - 4), 3.6, Color(1.0, 0.78, 0.22))
			draw_circle(Vector2(-1, y - 5), 1.4, Color(1.0, 0.97, 0.7))


## coins (and maybe a potion) burst out of a fallen foe or an opened chest
func spill(at: Vector2, value: int, potion: bool) -> void:
	var n := clampi(int(value / 3.0), 1, 14)
	var left := value
	for i in n:
		var v := int(left / float(n - i))
		left -= v
		_coin(at, maxi(1, v), false)
	if potion:
		_coin(at, 0, true)


func _coin(at: Vector2, v: int, potion: bool, fuel:=0.) -> void:
	var c := Coin.new()
	c.fuel=fuel
	c.value = v
	c.potion = potion
	var spot := at + Vector2(randf_range(-6, 6), randf_range(-3, 3))
	var a := randf() * TAU
	c.vel = Vector2(cos(a), sin(a) * 0.6) * randf_range(40.0, 120.0)
	c.h = 10.0
	c.vh = randf_range(150.0, 230.0)
	var g := Sprite2D.new()                     # a glint above the dark, so loot reads at night
	g.texture = _glow
	g.material = _add
	g.modulate = Color(1.0, 0.35, 0.3, 0.55) if potion else Color(1.0, 0.8, 0.35, 0.5)
	if fuel>0.: g.modulate=Color(1.,.53,.08,.67)
	g.z_as_relative = false
	g.z_index = 44
	g.position = Vector2(0, -5)
	c.add_child(g)
	main.coin_parent().add_child(c)               # Claude, 2026-12-07: the world, or the dungeon the party is in
	c.global_position = spot
	_coins.append(c)


func _update_coins(delta: float) -> void:
	var hp: Vector2 = hero.global_position
	for i in range(_coins.size() - 1, -1, -1):
		var c = _coins[i]
		if not is_instance_valid(c):
			_coins.remove_at(i)
			continue
		if not c.is_visible_in_tree():               # left behind in the world while the party is indoors
			continue
		c.t += delta
		c.vh -= 560.0 * delta
		c.h += c.vh * delta
		if c.h < 0.0:
			c.h = 0.0
			c.vh = -c.vh * 0.35 if absf(c.vh) > 40.0 else 0.0
		c.vel = c.vel.move_toward(Vector2.ZERO, 240.0 * delta)
		var to: Vector2 = hp + Vector2(0, -8) - c.global_position
		var d := to.length()
		var want: bool = not c.potion or potions < potion_max
		if c.fuel>0.: want=main.lamps.oil<=main.lamps.CAPACITY-3.0
		if want and c.t > 0.45 and d < 130.0:
			c.vel = to.normalized() * clampf(700.0 - d * 3.0, 280.0, 700.0)
			c.h = maxf(0.0, c.h - delta * 60.0)
		c.position += c.vel * delta
		c.get_child(0).position = Vector2(0, -5.0 - c.h)
		if want and c.t > 0.45 and d < 16.0:
			if c.fuel>0.:
				main.lamps.refill(c.fuel)
			elif c.potion:
				potions += 1
				combat.number(hp + Vector2(0, -60), "+1 potion", Color(1.0, 0.5, 0.5), false)
			else:
				gold += c.value
				_gold_pop += c.value
				_gold_pop_t = 0.3
			c.queue_free()
			_coins.remove_at(i)
			continue
		if c.t > 120.0:
			c.queue_free()
			_coins.remove_at(i)
			continue
		c.queue_redraw()


func add_gold(n: int) -> void:
	gold += n
	combat.sfx("coin")
	combat.number(hero.global_position + Vector2(0, -60), "+%d gold" % n, GOLD, false)


func drink() -> void:
	if _drink_cd > 0.0 or combat.hp <= 0.0:
		return
	if potions <= 0:
		_say("No potions left. Buy them at an inn or a chapel, or find them on foes and in chests.")
		return
	if combat.hp >= combat.hp_max:
		_say("You are already at full health.")
		return
	potions -= 1
	_drink_cd = 1.0
	combat.heal(combat.hp_max * (main.society.potion_heal() if main.society != null else 0.45) * calling.potion_mul())
	calling.on_potion()


func _on_killed(e) -> void:
	var lvl := int(e.level)
	var boss: bool = e.boss
	var elite: bool = e.elite
	var mult := 40.0 if boss else 8.0 if elite else 1.0
	var value := int(round((2.0 + lvl) * mult * randf_range(0.8, 1.25) * (1.0 + float(combat.gear["gold"]))
		* (main.society.gold_mult() if main.society != null else 1.0)))
	var pot := randi() % 100 < (100 if boss else 35 if elite else 7)
	spill(e.global_position, value, pot)
	var fuel:float=main.lamps.drop_for(boss,elite) if main.lamps!=null else 0.
	if fuel>0.: _coin(e.global_position,0,false,fuel)
	if e.has_meta("infernal_hunt"): Abyss.bounty(self,e)
	else: loot.drop_from(e)
	if e.get("lord") == true:                        # Claude, 2026-12-10: a lord of the land falls
		lords[str(e.get_meta("region", 0))] = true
		loot.drop_from(e)                             # a second piece from its hoard
		combat.give_xp(150 + 50 * lvl)
		if main.society != null:
			main.society.add_renown(40, "a lord of the land is slain")
		_banner("%s HAS FALLEN" % str(e.display_name).to_upper(), "The land breathes easier.   Lords slain %d / 10" % lords.size())
		save_game.call_deferred()
	if forage != null:                               # Claude, 2026-12-10: hides, ash, ore, a map
		forage.on_kill(e)
	if gems != null:                                 # Claude, 2026-12-10
		gems.on_kill(e)
	var kind = e.get("kind")
	var done: Array = []
	for b in bounties:
		if b["type"] == "hunt" and kind != null and str(kind) == b["kind"]:
			b["have"] += 1
			if b["have"] >= b["need"]:
				done.append(b)
		elif b["type"] == "slay" and b.get("node") == e:
			done.append(b)
	for b in done:
		_complete(b)


# ------------------------------------------------------------------------------------------------ places: explore, shrines, beacons
func _check_places() -> void:
	var hp: Vector2 = hero.global_position
	for p in _places:
		var name: String = p[0]
		if visited.has(name):
			continue
		var kind: String = p[1]
		var d: float = hp.distance_to(p[2])
		if kind == "beacon":
			if d < 5.0 * T:
				visited[name] = true
				lit[name] = p[2]
				combat.bloom(p[2] + Vector2(0, -20), 90.0, Color(1.0, 0.6, 0.25), 0.9)
				combat.ring(p[2], 80.0, Color(1.0, 0.7, 0.3), 0.6, 4.0)
				_say("Beacon lit (%d / %d). If you fall, you rise at the nearest lit beacon." % [lit.size(), totals["beacon"]])
		elif kind in ["start", "homestead"]:
			if d < p[3] + 2.0 * T:
				visited[name] = true
		elif d < p[3] + 2.0 * T:
			visited[name] = true
			var lv := _region_level(p[4])
			if kind == "shrine":
				shrines += 1
				combat.hp_max += 5.0
				combat.hp = minf(combat.hp_max, combat.hp + 5.0)
				combat.heal(combat.hp_max * 0.25)
				combat.bloom(hp + Vector2(0, -24), 80.0, Color(1.0, 0.92, 0.6), 0.9)
				_banner("SHRINE BLESSING", "%s:  +5 health for good   (shrines %d / %d)" % [name, shrines, totals["shrine"]])
			else:
				var xp := 12 + 5 * lv
				var g := 5 + 2 * lv
				combat.give_xp(xp)
				gold += g
				_say("Explored %s   +%d xp   +%d gold" % [name, xp, g])
			var done: Array = []
			for b in bounties:
				if b["type"] == "find" and b["place"] == name:
					done.append(b)
			for b in done:
				_complete(b)


## where the fallen hero rises: the nearest town (from the game) or lit beacon, whichever is closer
func closer_rise(from: Vector2, best: Vector2) -> Vector2:
	var bd := from.distance_squared_to(best) if best.x >= 0.0 else 1e18
	for k in lit:
		var p: Vector2 = lit[k]
		var d := from.distance_squared_to(p)
		if d < bd:
			bd = d
			best = p
	return best


# ------------------------------------------------------------------------------------------------ treasure chests
class Chest extends Node2D:
	var opened := false
	var glow: Sprite2D
	var spr: Sprite2D

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 16.0, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if spr == null:                          # no picture: a plain drawn chest
			var c := Color(0.45, 0.27, 0.12) if not opened else Color(0.28, 0.2, 0.15)
			draw_rect(Rect2(-14, -20, 28, 18), c)
			draw_rect(Rect2(-14, -20, 28, 18), Color(0.12, 0.07, 0.04), false, 2.0)
			draw_rect(Rect2(-14, -14, 28, 3), Color(0.85, 0.7, 0.3))
			draw_rect(Rect2(-2, -16, 4, 6), Color(0.95, 0.85, 0.4))


func _update_chests() -> void:
	var hp: Vector2 = hero.global_position
	for p in _places:
		if not (p[1] in CHEST_KINDS):
			continue
		var name: String = p[0]
		var d: float = hp.distance_to(p[2])
		if d < 30.0 * T and not _chests.has(name):
			_make_chest(p)
		elif d > 40.0 * T and _chests.has(name):
			if is_instance_valid(_chests[name]):
				_chests[name].queue_free()
			_chests.erase(name)
	for name in _chests:
		var c = _chests[name]
		if not is_instance_valid(c) or c.opened:
			continue
		c.glow.modulate.a = 0.45 + 0.25 * sin(Time.get_ticks_msec() / 300.0)
		if hp.distance_to(c.position) < 30.0:
			_open_chest(name, c)


func _make_chest(p: Array) -> void:
	var name: String = p[0]
	if not _chest_at.has(name):
		var t := Vector2i(int(p[2].x / T), int(p[2].y / T + p[3] / T * 0.5 + 2.0))
		var ft: Vector2i = world._free_tile(t)
		_chest_at[name] = (Vector2(ft) + Vector2(0.5, 0.8)) * T if ft.x >= 0 else p[2]
	var c := Chest.new()
	c.position = _chest_at[name]
	c.opened = chests_open.has(name)
	if main._int_atlas != null and main._int_rects.has("i_chest"):
		var r: Array = main._int_rects["i_chest"]
		var at := AtlasTexture.new()
		at.atlas = main._int_atlas
		at.region = Rect2(r[0], r[1], r[2], r[3])
		var s := Sprite2D.new()
		s.texture = at
		s.centered = false
		s.scale = Vector2(1.3, 1.3)
		s.position = Vector2(-r[2] * 0.65, -r[3] * 1.3 + 2.0).round()
		c.add_child(s)
		c.spr = s
	var g := Sprite2D.new()
	g.texture = _glow
	g.material = _add
	g.scale = Vector2(2.4, 2.4)
	g.modulate = Color(1.0, 0.8, 0.35, 0.6)
	g.z_as_relative = false
	g.z_index = 44
	g.position = Vector2(0, -14)
	g.visible = not c.opened
	c.add_child(g)
	c.glow = g
	if c.opened:
		c.modulate = Color(0.55, 0.5, 0.5)
	world._entities.add_child(c)
	_chests[name] = c


func _open_chest(name: String, c) -> void:
	c.opened = true
	chests_open[name] = true
	c.glow.visible = false
	c.modulate = Color(0.55, 0.5, 0.5)
	c.queue_redraw()
	var lv := 1
	for p in _places:
		if p[0] == name:
			lv = _region_level(p[4])
	var value := int((15.0 + 7.0 * lv) * randf_range(0.9, 1.4))
	spill(c.position + Vector2(0, -8), value, randf() < 0.5)
	var xp := 8 + 4 * lv
	combat.give_xp(xp)
	if randf() < 0.4:                                # Claude, 2026-12-07: sometimes a piece of gear
		loot.give(loot.make(lv, "chest"), c.global_position)
	combat.bloom(c.position + Vector2(0, -14), 60.0, GOLD, 0.6)
	combat.burst(c.position + Vector2(0, -10), GOLD, 18, 20.0, true)
	_say("Treasure!  +%d xp   (chests %d / %d)" % [xp, chests_open.size(), totals["chest"]])


# ------------------------------------------------------------------------------------------------ bounties
func _hunt(kind: String, need: int, lv: int) -> Dictionary:
	return {"type": "hunt", "kind": kind, "need": need, "have": 0, "title": "Hunt %d %s" % [need, PLURAL.get(kind, kind + "s")],
		"gold": int(need * (3 + lv) * 1.5) + 20, "xp": need * (8 + 3 * lv)}


func _add_bounty(b: Dictionary) -> void:
	bounties.append(b)
	if b.has("place"):
		_given[b["place"]] = true
	if b.has("target"):
		main.minimap.reveal(b["target"], 6.0)
	_say("New bounty: %s   (reward %d gold)" % [b["title"], b["gold"]])


func offers(at: Vector2) -> Array:
	var out: Array = []
	var reg: int = main._region_at(at)
	var lv := _region_level(reg)
	var kind: String = main._kind_for(reg, randi() % 3)
	if kind == "warden":
		kind = "skel"
	out.append(_hunt(kind, 5 + randi() % 5, lv))
	var best: Array = []
	var bd := 1e18
	for p in _places:
		if not (p[1] in FIND_KINDS) or visited.has(p[0]) or _given.has(p[0]):
			continue
		var d: float = at.distance_to(p[2])
		if d > 25.0 * T and d < bd:
			bd = d
			best = p
	if not best.is_empty():
		var plv := _region_level(best[4])
		out.append({"type": "find", "title": "Find %s" % best[0], "place": best[0], "target": best[2],
			"gold": 30 + int(bd / T * 0.4) + 10 * plv, "xp": 30 + 10 * plv})
	best = []
	bd = 1e18
	for p in _places:
		if p[1] != "lair" or _given.has(p[0]):
			continue
		var d: float = at.distance_to(p[2])
		if d > 30.0 * T and d < bd:
			bd = d
			best = p
	if not best.is_empty():
		var elv := _region_level(best[4]) + 3
		var ek := "ratking" if best[4] in [1, 2, 6] else "knight"
		var nm: String = ELITE_NAMES[(bounties_done + best[0].length()) % ELITE_NAMES.size()]
		var ft: Vector2i = world._free_tile(Vector2i(int(best[2].x / T), int(best[2].y / T)))
		var tp: Vector2 = (Vector2(ft) + Vector2(0.5, 0.5)) * T if ft.x >= 0 else best[2]
		out.append({"type": "slay", "title": "Slay %s" % nm, "name": nm, "kind": ek, "level": elv, "place": best[0],
			"target": tp, "gold": 80 + 25 * elv, "xp": 60 + 20 * elv})
	if combat.level >= 10 and main._dragon_done == "" and not _has("dragon"):
		var rk: Dictionary = world.place("Rimecrown Keep")
		if not rk.is_empty():
			out.append({"type": "dragon", "title": "Face Hoarwing at Rimecrown Keep", "target": Vector2(rk["x"], rk["y"]),
				"gold": 500, "xp": 400})
	return out


func _has(t: String) -> bool:
	for b in bounties:
		if b["type"] == t:
			return true
	return false


func _update_bounties() -> void:
	var hp: Vector2 = hero.global_position
	var done: Array = []
	for b in bounties:
		match str(b["type"]):
			"slay":
				var n = b.get("node")
				var d: float = hp.distance_to(b["target"])
				if (n == null or not is_instance_valid(n)) and d < 32.0 * T:
					b["node"] = _spawn_elite(b)
				elif n != null and is_instance_valid(n) and not n.dead and d > 60.0 * T and n.state in ["wander", "return"]:
					n.queue_free()
					b["node"] = null
			"dragon":
				if main._dragon_done != "":
					done.append(b)
			"rift":                                  # Claude, 2026-12-07: guild and noble work (society.gd)
				if rifts > int(b.get("base", 0)):
					done.append(b)
			"reach":
				if b.get("night", false) and not main.is_night():   # Claude, 2026-12-07: the underworld works after dark
					continue
				if not main.indoors() and hp.distance_to(b["target"]) < float(b.get("radius", 5.0 * T)):
					done.append(b)
			"clear":
				if cleared.has(str(b.get("place", ""))):
					done.append(b)
	if main._dragon_done != "" and not _dragon_paid:
		_dragon_paid = true
		dragons += 1
	for b in done:
		_complete(b)


func _spawn_elite(b: Dictionary):
	var e = main._spawn_enemy(str(b["kind"]), b["target"], int(b["level"]))
	e.display_name = str(b["name"])
	e.hp_max *= 2.0
	e.hp = e.hp_max
	e.dmg *= 1.25
	e.modulate = Color(1.15, 1.0, 0.85)
	var holder := Node2D.new()
	holder.position = Vector2(0, -e.body_h - 22.0)
	holder.scale = Vector2(0.5, 0.5)
	holder.z_as_relative = false
	holder.z_index = 45
	var l := Label.new()
	l.text = str(b["name"])
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color(1.0, 0.75, 0.35))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02))
	l.add_theme_constant_override("outline_size", 8)
	l.size = Vector2(400, 36)
	l.position = Vector2(-200, -18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(l)
	e.add_child(holder)
	return e


func _complete(b: Dictionary) -> void:
	if not bounties.has(b):
		return
	bounties.erase(b)
	bounties_done += 1
	gold += int(b["gold"])
	combat.give_xp(int(b["xp"]))
	combat.ring(hero.global_position + Vector2(0, -20), 120.0, GOLD, 0.7, 5.0)
	combat.bloom(hero.global_position + Vector2(0, -24), 70.0, GOLD, 0.7)
	_banner("BOUNTY COMPLETE", "%s   +%d gold   +%d xp" % [b["title"], b["gold"], b["xp"]])
	if main.society != null:                         # Claude, 2026-12-07: guild work and renown
		main.society.on_bounty(b)
	if bounties.is_empty():
		_say("No bounties left - ask at any tavern for more.")
	save_game()


func _banner(a: String, b: String) -> void:
	combat.sfx("gong", 1.0, -3.0)
	_banner_a = a
	_banner_b = b
	_banner_t = 4.0


# ------------------------------------------------------------------------------------------------ shops (menus)
## the keepers: the innkeeper (rooms, bounties, potions, rumours), the smith (honing, blade, armour), the priest
func shop(who: String, at: Vector2) -> void:
	_menu_at = at
	var pm: float = main.society.price_mult() if main.society != null else 1.0   # Claude, 2026-12-07: your rank's discount
	if who == "inn" and main.society != null:        # Claude, 2026-12-07: rooms by the hour, meals, the inn's people
		main.society.inn_menu(at)
		return
	match who:
		"inn":
			_open("The innkeeper", [["Rent a room and sleep", ROOM_COST, true, "sleep", null],
				["Take a bounty", 0, bounties.size() < MAX_BOUNTIES, "bounties", null],
				["Buy a healing potion", POTION_COST, potions < potion_max, "potion", null],
				["Hear a rumour", RUMOUR_COST, true, "rumour", null], ["Leave", 0, true, "leave", null]])
		"smith":
			var bc := int(round(blade_cost() * pm))
			var ac := int(round(armour_cost() * pm))
			var so: Array = [["Better blade:  +%d  ->  +%d   (+15%% damage)" % [blade, blade + 1], bc, true, "blade", null],
				["Better armour:  +%d  ->  +%d   (+12 health)" % [armour, armour + 1], ac, true, "armour", null],
				["Hone your blade  (+25% damage, 5 minutes)", int(round(HONE_COST * pm)), true, "hone", null]]
			if main.society != null:                 # Claude, 2026-12-07: every smith speaks for the Ashen Blades
				so.append(["The Ashen Blades ...", 0, true, "call", func(): main.society.guild_menu("blades", at)])
			so.append(["Leave", 0, true, "leave", null])
			_open("The smith", so)
		"priest":
			var po: Array = [["Ask a blessing  (full health, less harm)", int(round(BLESS_COST * pm)), true, "bless", null],
				["Buy a healing potion", int(round(POTION_COST * pm)), potions < potion_max, "potion", null]]
			if main.society != null:                 # Claude, 2026-12-07: every priest speaks for the Bell Order
				po.append(["The Bell Order ...", 0, true, "call", func(): main.society.guild_menu("bell", at)])
			if calling.id != "":                     # Claude, 2026-12-10: a calling is for good - unless you pay to be made anew
				po.append(["Take another calling  (%d gold; your skill points come back)" % recall_cost(), 0, true, "recall", null])
			po.append(["Leave", 0, true, "leave", null])
			_open("The priest", po)


## Claude, 2026-12-10: what a priest asks to unmake your calling so that you may take another
func recall_cost() -> int:
	return 100 + 40 * int(combat.level)


## the Ashbow's hawk (its second twist) finds the nearest chest nobody has opened
func nearest_chest() -> void:
	var best := ""
	var bd := 1.0e12
	var at := Vector2.ZERO
	for p in _places:
		if not (p[1] in CHEST_KINDS) or chests_open.has(p[0]):
			continue
		var d: float = hero.global_position.distance_squared_to(p[2])
		if d < bd:
			bd = d
			best = str(p[0])
			at = p[2]
	if best == "":
		_say("The hawk circles and comes back: no chest left unopened in these lands.")
		return
	var to: Vector2 = at - hero.global_position
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	_say("The hawk circles over %s: a chest, %d paces to the %s." % [best, int(to.length() / T), names[posmod(int(roundf(to.angle() / (PI / 4.0))), 8)]])


func blade_cost() -> int:
	return 40 * (blade + 1) * (blade + 2)


func armour_cost() -> int:
	return 30 * (armour + 1) * (armour + 2)


func _open(title: String, opts: Array) -> void:
	combat.sfx("menu")
	_menu_title = title
	_menu = opts
	_menu_i = maxi(0, _menu_step(-1, 1))
	_menu_top = 0
	_menu_open = true


## Claude, 2026-12-07: a "none" row is words (a speech, a requirement), not a choice: drawn plain, never picked
func _menu_text(i: int) -> bool:
	var o: Array = _menu[i]
	return o.size() > 3 and str(o[3]) == "none"


## the next row you can pick from i, going d (+1 / -1) round the list; -1 when every row is words
func _menu_step(i: int, d: int) -> int:
	var n := _menu.size()
	for k in n:
		var j := posmod(i + d * (k + 1), n)
		if not _menu_text(j):
			return j
	return -1


## the k-th row you can pick among those on screen (number keys 1-9)
func _menu_pick(k: int) -> int:
	var c := 0
	for i in range(_menu_top, mini(_menu.size(), _menu_top + ROWS)):
		if _menu_text(i):
			continue
		if c == k:
			return i
		c += 1
	return -1


## fast travel: every lit beacon and explored town, nearest first; not while a foe is on you
const Abyss=preload("res://abyss.gd")
const Myths=preload("res://myths.gd")
func travel_menu() -> void:
	if main.indoors():
		_say("Step outside to travel.")
		return
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and not (e.state in ["wander", "return", "sleep"]) \
				and e.global_position.distance_to(hero.global_position) < 500.0:
			_say("Foes are on you - you can't travel now.")
			return
	var hp: Vector2 = hero.global_position
	var spots: Array = []
	for p in _places:
		if not visited.has(p[0]) or not (p[1] == "beacon" or p[1] in TOWNS):
			continue
		var d: float = hp.distance_to(p[2])
		if d < 12.0 * T:
			continue
		spots.append([d, p])
	spots.sort_custom(func(a, b): return a[0] < b[0])
	var opts: Array = []
	# Claude, 2026-12-10: the Ember Pit is always a step away
	opts.append(["Demon Gates   ·   Chain Whip & seven domains",0,true,"call",Abyss.menu.bind(self)])
	opts.append(["Myth Hunts   ·   Ossur, Cerberus & Stheno",0,true,"call",Myths.menu.bind(self)])
	opts.append(["The Ember Pit: waves for gold and gear  (best: wave %d)" % pit_best, 0, true, "call", pit_menu])
	for sp in spots:
		var p: Array = sp[1]
		var label := ("Beacon: " if p[1] == "beacon" else "") + str(p[0])
		opts.append([label + "   " + main._dir_words(p[2] - hp), 0, true, "travel", p[2]])
	opts.append(["Leave", 0, true, "leave", null])
	_open("Travel", opts)


## Claude, 2026-12-07: stat points - spend them one at a time; the menu stays open
## Claude, 2026-12-09: P and I open the character screen (charscreen.gd); the old list is kept below it
func stats_menu() -> void:
	sheet.show("hero")


func bag_screen() -> void:
	sheet.show("bag")


func stats_list() -> void:
	var opts: Array = []
	for k in combat.STATS:
		var info: Array = combat.STAT_INFO[k]
		opts.append(["%s  %d   -   %s" % [info[0], combat.stats[k], info[1]], 0, combat.points > 0, "stat", k])
	opts.append(["damage %d   ·   critical %.1f%%  x%.2f   ·   health %d" % [int(combat.hero_damage()),
		combat.crit_chance() * 100.0, combat.crit_mult(), int(combat.hp_max)], 0, false, "none", null])
	opts.append(["Done", 0, true, "leave", null])
	var t := "Stats - %d point%s to spend" % [combat.points, "" if combat.points == 1 else "s"]
	if combat.points <= 0:
		t = "Stats - level up for more points"
	_open(t, opts)


## Claude, 2026-12-07: a stall in a town: its market (gear of the region's level)
func market_at(at: Vector2) -> void:
	tutor.tip("market")
	var town := ""
	var lv: int = combat.level
	var bd := 1e18
	for p in _places:
		if p[1] in TOWNS and p[2].distance_squared_to(at) < bd:
			bd = p[2].distance_squared_to(at)
			town = p[0]
			lv = maxi(_region_level(p[4]), mini(combat.level, _region_level(p[4]) + 8))
	_menu_at = at
	loot.market_menu(town if town != "" else "The", lv)


## Claude, 2026-12-07: boats. A pier in a port town takes you to any other port for a fare - the only way to the far
## isles (the Skyrift and the Sunken Isles), and a quick way round the coast
func sail_menu(from: String) -> void:
	if main.indoors():
		return
	var here := Vector2.ZERO
	for p in _places:
		if p[0] == from:
			here = p[2]
	var regions := {}
	for r in main.ed.get("regions", []):
		regions[int(r["id"])] = r
	var opts: Array = []
	for p in _places:
		if p[1] != "port" or p[0] == from:
			continue
		var tiles: float = here.distance_to(p[2]) / T
		var fare := int(round((15 + int(round(tiles / 20.0))) * (main.society.sail_mult() if main.society != null else 1.0)))
		var r: Dictionary = regions.get(int(p[4]), {})
		var lv: Array = r.get("levels", [1, 1])
		var label := "%s  -  %s, Lv %d-%d%s" % [p[0], str(r.get("name", "")).trim_prefix("The "), int(lv[0]), int(lv[1]),
			"" if visited.has(p[0]) else "  (new)"]
		opts.append([label, fare, true, "sail", p[2], str(p[0])])
	opts.sort_custom(func(a, b): return a[1] < b[1])
	if main.solmere != null and main._city_atlas != null:   # Claude, 2026-12-10: every pier has a ship for the Sunlit City
		var sf := int(round(main.solmere.FARE * (main.society.sail_mult() if main.society != null else 1.0)))
		opts.insert(0, ["Solmere, the Sunlit City  -  bright streets, inns, guilds, pets%s" % ("" if main.solmere.visits > 0 else "  (new)"),
			sf, true, "call", func(): main.enter_city(from), null, Color(1.0, 0.86, 0.5)])
	if main.lumen != null and main._under_atlas != null:    # Claude, 2026-12-10: and a river barge for the City Below
		var lf := int(round(main.lumen.FARE * (main.society.sail_mult() if main.society != null else 1.0)))
		opts.insert(1 if main._city_atlas != null else 0, ["Lumenhollow, the City Below  -  glowing lakes, parks, houses to own%s" % ("" if main.lumen.visits > 0 else "  (new)"),
			lf, true, "call", func(): main.enter_city(from, false, "lumen"), null, Color(0.6, 0.95, 0.9)])
	if main.bell != null and main._city_atlas != null and main._under_atlas != null:
		var fare_b := 0 if main.bell.fixed else int(round(main.bell.FARE * main.society.sail_mult()))
		opts.insert(mini(2,opts.size()), ["Bellwater  -  the tide clock, sandbars, bridge relay"+("  (new)" if main.bell.visits == 0 else ""),
			fare_b,true,"call",func(): main.enter_city(from,false,"bell"),null,Color("80f3de")])
	opts.append(["Stay ashore", 0, true, "leave", null])
	_open("Sail from %s" % from, opts)


# ------------------------------------------------------------------------------------------------ saving
func save_game(force := false) -> void:
	_save_t = 60.0
	if main == null or (main._film and not force) or combat.hp <= 0.0:
		return
	var bl: Array = []
	for b in bounties:
		var c: Dictionary = b.duplicate()
		c.erase("node")
		if c.has("target"):
			c["target"] = [c["target"].x, c["target"].y]
		bl.append(c)
	var at: Vector2 = main.outside_at()
	var d := {"v": 1, "gold": gold, "potions": potions, "blade": blade, "armour": armour, "done": bounties_done,
		"shrines": shrines, "dragons": dragons, "lords": lords.keys(), "visited": visited.keys(), "chests": chests_open.keys(), "given": _given.keys(),
		"bounties": bl, "level": combat.level, "xp": combat.xp, "hp_max": combat.hp_max - loot._hp_given, "kills": combat.kills,
		"at": [at.x, at.y], "day": main.day_t, "dragon": main._dragon_done, "used": main._used_at.keys(),
		"map": main.minimap.save_state(), "cleared": cleared.keys(), "dun": dun_open.keys(), "rifts": rifts,
		"stats": combat.stats, "points": combat.points, "crits": combat.crits, "loot": loot.save_state(),
		"base": main.base.save_state(), "world": main.world.save_state(), "dayn": main.day_n,
		"society": main.society.save_state() if main.society != null else {},
		"story": main.story.save_state() if main.story != null else {},
		"tips": tutor.save_state(), "calling": calling.save_state(), "pit": pit_best, "pitrank": pit_rank, "roamed": lords_felled, "hunts": hunts, "sieges": sieges, "gems": gems.save_state(), "fish": fish.save_state(), "joint": joint.save_state(), "roamday": lord_day, "order": combat.party_order, "forage": forage.save_state(),
		"sound": combat.snd.on, "music": music_on}
	if main.solmere != null:                         # Claude, 2026-12-10: Solmere and the pets
		d["solmere"] = main.solmere.save_state()
	if main.pets != null:
		d["pets"] = main.pets.save_state()
	if main.mounts != null:
		d["mounts"] = main.mounts.save_state()
	if main._in_city:
		d["city"] = [main._city_from[0].x, main._city_from[0].y, str(main._city_from[1]), main._city_id]
	if main.lumen != null:
		d["lumen"] = main.lumen.save_state()
	if main.bell != null:
		d["bellwater"] = main.bell.save_state()
	var f := FileAccess.open(_save_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


func load_game(force := false) -> bool:
	if (main._film and not force) or not FileAccess.file_exists(_save_path):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(_save_path))
	if not (d is Dictionary) or int(d.get("v", 0)) != 1:
		return false
	gold = int(d.get("gold", 30))
	potions = int(d.get("potions", 3))
	blade = int(d.get("blade", 0))
	armour = int(d.get("armour", 0))
	bounties_done = int(d.get("done", 0))
	shrines = int(d.get("shrines", 0))
	dragons = int(d.get("dragons", 0))
	for k in d.get("lords", []):
		lords[str(k)] = true
	for k in d.get("visited", []):
		visited[str(k)] = true
	for k in d.get("chests", []):
		chests_open[str(k)] = true
	for k in d.get("given", []):
		_given[str(k)] = true
	rifts = int(d.get("rifts", 0))
	for k in d.get("cleared", []):
		cleared[str(k)] = true
	for k in d.get("dun", []):
		dun_open[str(k)] = true
	for p in _places:
		if p[1] == "beacon" and visited.has(p[0]):
			lit[p[0]] = p[2]
	for b in d.get("bounties", []):
		if b.has("target"):
			b["target"] = Vector2(float(b["target"][0]), float(b["target"][1]))
		for k in ["need", "have", "gold", "xp", "level", "base", "renown"]:
			if b.has(k):
				b[k] = int(b[k])
		bounties.append(b)
	combat.level = int(d.get("level", 1))
	combat.xp = int(d.get("xp", 0))
	combat.hp_max = float(d.get("hp_max", 100.0))
	combat.hp = combat.hp_max
	combat.kills = int(d.get("kills", 0))
	if d.get("stats") is Dictionary:                 # Claude, 2026-12-07: stat points
		for k in combat.STATS:
			combat.stats[k] = int(d["stats"].get(k, 0))
		combat.points = int(d.get("points", 0))
	else:                                            # a save from before stat points: the levels' points to spend
		combat.points = combat.POINTS_PER_LEVEL * (combat.level - 1)
	combat.crits = int(d.get("crits", 0))
	loot._hp_given = 0.0
	gems.load_state(d.get("gems"))                 # Claude, 2026-12-10 (before the gear: its sockets are read with it)
	if d.get("loot") is Dictionary:
		loot.load_state(d["loot"])
	if d.get("world") is Dictionary:                 # Claude, 2026-12-07: trees cleared for your buildings
		main.world.load_state(d["world"])
	if d.get("base") is Dictionary:                  # Claude, 2026-12-07: your land
		main.base.load_state(d["base"])
	combat.blade_mult = 1.0 + 0.15 * blade
	combat.harm_mult = maxf(0.6, 1.0 - 0.05 * armour)
	main.day_t = float(d.get("day", 0.3))
	main.day_n = maxi(1, int(d.get("dayn", 1)))      # Claude, 2026-12-07: the days are counted
	soc_data = d.get("society")
	story_data = d.get("story")                     # Claude, 2026-12-07
	sol_data = d.get("solmere")                     # Claude, 2026-12-10
	pets_data = d.get("pets")
	mounts_data = d.get("mounts")
	lum_data = d.get("lumen")
	bell_data = d.get("bellwater")
	city_data = d.get("city")
	tutor.load_state(d.get("tips"))                 # Claude, 2026-12-09: what the game has already taught
	pit_best = int(d.get("pit", 0))
	pit_rank = int(d.get("pitrank", 0))
	lords_felled = int(d.get("roamed", 0))
	hunts = int(d.get("hunts", 0))
	sieges = int(d.get("sieges", 0))
	lord_day = int(d.get("roamday", -1))
	if str(d.get("order", "free")) in combat.ORDERS:
		combat.party_order = str(d.get("order", "free"))
	forage.load_state(d.get("forage"))
	fish.load_state(d.get("fish"))                 # Claude, 2026-12-10
	joint.load_state(d.get("joint"))
	combat.snd.on = bool(d.get("sound", true))
	music_on = bool(d.get("music", true))
	calling.load_state(d.get("calling"))            # Claude, 2026-12-10: a save from before the callings is asked to choose
	main._dragon_done = str(d.get("dragon", ""))
	_dragon_paid = main._dragon_done != ""
	for k in d.get("used", []):
		main._used_at[str(k)] = 0.0
	if d.has("map"):
		main.minimap.load_state(d["map"])
	var at: Array = d.get("at", [])
	if at.size() == 2:
		_teleport(Vector2(float(at[0]), float(at[1])))
	_say("Welcome back. Level %d, %d gold, %d bounties under way.   (T travel   Tab journal)" % [combat.level, gold, bounties.size()])
	return true


func _choose(i: int) -> void:
	if i < 0 or i >= _menu.size():
		return
	var o: Array = _menu[i]
	var cost: int = o[1]
	if not o[2]:
		if o[3] == "potion":
			_say("Your potion belt is full (%d)." % potion_max)
		elif o[3] == "bounties":
			_say("You carry %d bounties already - finish one first." % MAX_BOUNTIES)
		return
	if cost > gold:
		_say("Not enough gold - that costs %d, you have %d." % [cost, gold])
		return
	gold -= cost
	_menu_open = false
	match str(o[3]):
		"sleep":
			main._sleep(true)
		"bounties":
			var offs := offers(_menu_at)
			var opts: Array = []
			for b in offs:
				opts.append([b["title"] + "   (%d gold)" % b["gold"], 0, true, "take", b])
			opts.append(["Leave", 0, true, "leave", null])
			_open("Bounties", opts)
		"take":
			_add_bounty(o[4])
		"pit":
			main.combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 0.6)
			main.enter_pit()
		"travel":
			main.music.accent("ride",7.0)
			main.combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 0.9)
			_teleport(o[4] + Vector2(0, 2.0 * T))
			_say("You travel to %s." % str(o[0]).get_slice("   ", 0))
			save_game()
		"call":                                      # Claude, 2026-12-07: loot.gd's menus
			(o[4] as Callable).call()
		"stat":
			if combat.spend_point(str(o[4])):
				combat.ring(hero.global_position + Vector2(0, -20), 60.0, Color(1.0, 0.85, 0.4), 0.4, 3.0)
				_say("%s %d." % [combat.STAT_INFO[o[4]][0], combat.stats[o[4]]])
			stats_list()
			_menu_i = i
		"sail":
			main.music.accent("sea",9.0)
			main.combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 1.2)
			_teleport(o[4] + Vector2(0, 2.0 * T))
			main._door_cool = 4.0
			_banner(str(o[5]).to_upper(), "the boat sets you ashore")
			_say("You sail to %s for %d gold." % [str(o[5]), cost])
			save_game()
		"potion":
			potions += 1
			_say("A healing potion (%d / %d). Drink it with H." % [potions, potion_max])
		"rumour":
			_say("The innkeeper leans in: " + main._rumour())
		"blade":
			blade += 1
			combat.blade_mult = 1.0 + 0.15 * blade
			combat.sparks(hero.global_position + Vector2(0, -30), Vector2.UP, Color(1.0, 0.7, 0.3), 16, 0.9)
			_banner("BLADE +%d" % blade, "+%d%% damage" % (15 * blade))
		"armour":
			armour += 1
			combat.hp_max += 12.0
			combat.hp = combat.hp_max
			combat.harm_mult = maxf(0.6, 1.0 - 0.05 * armour)
			_banner("ARMOUR +%d" % armour, "+%d health, %d%% less harm" % [12 * armour, int(round((1.0 - combat.harm_mult) * 100.0))])
		"recall":                                    # Claude, 2026-12-10
			sheet.pick_calling(false)
		"hone":
			combat.honed_t = 300.0
			combat.sparks(hero.global_position + Vector2(0, -30), Vector2.UP, Color(1.0, 0.7, 0.3), 14, 0.8)
			_say("The smith hones your blade: +25% damage for five minutes.")
		"bless":
			combat.hp = combat.hp_max
			combat.ember = 100.0
			hero.chill_t = 0.0
			combat.ward_t = main.society.bless_time() if main.society != null else 300.0
			combat.bloom(hero.global_position + Vector2(0, -24), 70.0, Color(1.0, 0.92, 0.6), 0.8)
			_say("A blessing of the old sun: mended, and a fifth less harm for %d minutes." % int(combat.ward_t / 60.0))


## keys and buttons: menus and the journal take them first; H drinks, Tab opens the journal. True when used here.
func handle_input(e: InputEvent) -> bool:
	if tutor != null and tutor.card_open:            # Claude, 2026-12-09: the opening card
		return tutor.handle_input(e)
	if fish != null and fish.active:                 # Claude, 2026-12-10: a line is out (fish.gd)
		return fish.handle_input(e)
	if sheet != null and sheet.open and not _menu_open:   # Claude, 2026-12-09: the character screen takes it all
		var was := true
		var used: bool = sheet.handle_input(e)
		if was and not sheet.open:
			save_game()
		return used
	if _menu_open:
		var n := _menu.size()
		if e is InputEventKey and e.pressed:
			match e.keycode:
				KEY_W, KEY_UP:
					_menu_i = maxi(0, _menu_step(_menu_i, -1))
				KEY_S, KEY_DOWN:
					_menu_i = maxi(0, _menu_step(_menu_i, 1))
				KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J:
					if not e.echo:
						_choose(_menu_i)
				KEY_ESCAPE, KEY_Q, KEY_BACKSPACE, KEY_TAB:
					_menu_open = false
				_:
					var k: int = e.keycode - KEY_1
					if k >= 0 and k < mini(n, ROWS) and not e.echo:
						_choose(_menu_pick(k))
			return true
		if e is InputEventJoypadButton and e.pressed:
			match e.button_index:
				JOY_BUTTON_DPAD_UP:
					_menu_i = maxi(0, _menu_step(_menu_i, -1))
				JOY_BUTTON_DPAD_DOWN:
					_menu_i = maxi(0, _menu_step(_menu_i, 1))
				JOY_BUTTON_A, JOY_BUTTON_X:
					_choose(_menu_i)
				JOY_BUTTON_B, JOY_BUTTON_BACK:
					_menu_open = false
			return true
		if e is InputEventMouseMotion or e is InputEventMouseButton:
			var mp: Vector2 = e.position
			for i in _menu_rects.size():
				if (_menu_rects[i] as Rect2).has_point(mp) and not _menu_text(i):
					_menu_i = i
					if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
						_choose(i)
			return e is InputEventMouseButton
		return false
	if _journal:
		var tapped:bool = (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and _journal_btn.has_point(e.position)
		if main.story != null and (tapped or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_V) \
				or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_Y)):
			_journal = false                         # Claude, 2026-12-07: the story's scenes, again
			scenes_menu()
			return true
		if (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventJoypadButton and e.pressed) \
				or (e is InputEventMouseButton and e.pressed):
			_journal = false
			return true
		return false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_H:
			drink()
			return true
		if e.keycode == KEY_TAB:
			_journal = true
			return true
		if e.keycode == KEY_T:
			travel_menu()
			return true
		if e.keycode == KEY_P:
			stats_menu()
			return true
		if e.keycode == KEY_I or e.keycode == KEY_B:
			bag_screen()
			return true
		if e.keycode == KEY_F1:
			sheet.show("help")
			return true
		if e.keycode == KEY_U:                       # Claude, 2026-12-10: the next order for those who walk with you
			party_order_next()
			return true
		if e.keycode == KEY_Z:                       # "Together!"
			party_rally()
			return true
		if e.keycode == KEY_F2:                      # Claude, 2026-12-10: sound off and on (sfx.gd)
			combat.snd.on = not combat.snd.on
			_say("Sound on." if combat.snd.on else "Sound off.")
			combat.sfx("coin")
			save_game()
			return true
		if e.keycode == KEY_F5:                      # Claude, 2026-12-10: music off and on (music.gd)
			music_on = not music_on
			_say(("Music on." if combat.snd.on else "Music on - but all sound is off (F2).") if music_on else "Music off.")
			save_game()
			return true
		if e.keycode == KEY_Y:                       # Claude, 2026-12-10: make camp (forage.gd)
			forage.camp_menu()
			return true
		if e.keycode == KEY_N:                       # Claude, 2026-12-10: the Skills page
			sheet.show("skills")
			return true
		if e.keycode == KEY_O and main.society != null:   # Claude, 2026-12-07: who walks with you
			main.society.party_menu()
			return true
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_DPAD_UP:
			drink()
			return true
		if e.button_index == JOY_BUTTON_DPAD_DOWN:
			travel_menu()
			return true
		if e.button_index == JOY_BUTTON_BACK:
			_journal = true
			return true
		if e.button_index == JOY_BUTTON_DPAD_LEFT:
			stats_menu()
			return true
		if e.button_index == JOY_BUTTON_DPAD_RIGHT:
			bag_screen()
			return true
	return false


# ------------------------------------------------------------------------------------------------ the HUD
func _draw_hud() -> void:
	# The build palette already shows the wallet. Keep the potion counter off the tiles.
	if main.base!=null and main.base.builder.active and not menu_open(): return
	var c := _hud
	var f := ThemeDB.fallback_font
	var vp := c.get_viewport_rect().size
	# gold and potions, beside the health bar
	var x := 322.0
	var y := vp.y - 112.0
	c.draw_circle(Vector2(x + 9, y + 8), 8.0, Color(0.35, 0.2, 0.02))
	c.draw_circle(Vector2(x + 9, y + 8), 6.5, GOLD)
	c.draw_circle(Vector2(x + 7, y + 6), 2.2, Color(1.0, 0.97, 0.7))
	c.draw_string(f, Vector2(x + 24, y + 15), str(gold), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.9, 0.6))
	y += 26.0
	c.draw_circle(Vector2(x + 9, y + 10), 7.5, Color(0.12, 0.02, 0.03))
	c.draw_circle(Vector2(x + 9, y + 10), 6.2, Color(0.9, 0.16, 0.2) if potions > 0 else Color(0.35, 0.2, 0.2))
	c.draw_rect(Rect2(x + 7, y - 1, 4, 5), Color(0.75, 0.62, 0.5))
	c.draw_string(f, Vector2(x + 24, y + 16), "%d / %d   H" % [potions, potion_max], HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
		Color(1.0, 0.8, 0.8) if potions > 0 else Color(0.6, 0.5, 0.5))
	if blade > 0 or armour > 0:
		c.draw_string(f, Vector2(x, y + 40), "blade +%d   armour +%d" % [blade, armour], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.82, 0.8))
	if combat.points > 0:                            # Claude, 2026-12-07: points waiting to be spent
		var pa := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 180.0)
		c.draw_string(f, Vector2(x, y + 58), "+%d stat points   press P" % combat.points, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
			Color(1.0, 0.85, 0.35, pa))
	# the bounty tracker, under the map
	if main._dun==null or main._dun.domain<0:
		var tx := vp.x - 330.0
		var ty := 268.0
		if main.story != null:                           # Claude, 2026-12-07: the main story's goal comes first
			var sl: Array = main.story.hud_lines()
			if sl.size() == 2:
				c.draw_string(f, Vector2(tx, ty), str(sl[0]), HORIZONTAL_ALIGNMENT_RIGHT, 316, 15, Color(1.0, 0.72, 0.35))
				ty += 19.0
				c.draw_multiline_string(f, Vector2(tx, ty), str(sl[1]), HORIZONTAL_ALIGNMENT_RIGHT, 316, 15, 2, Color(1.0, 0.92, 0.75))
				ty += 19.0 * mini(2, int(f.get_string_size(str(sl[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / 316.0) + 1) + 12.0
		c.draw_string(f, Vector2(tx, ty), "BOUNTIES", HORIZONTAL_ALIGNMENT_RIGHT, 316, 17, Color(1.0, 0.8, 0.45))
		ty += 24.0
		if bounties.is_empty():
			c.draw_string(f, Vector2(tx, ty), "none - ask at a tavern", HORIZONTAL_ALIGNMENT_RIGHT, 316, 15, Color(0.75, 0.72, 0.72))
			ty += 20.0
		var tight := bounties.size() > 3                 # Claude, 2026-12-07: five fit when the rows close up
		for b in bounties:
			c.draw_string(f, Vector2(tx, ty), str(b["title"]), HORIZONTAL_ALIGNMENT_RIGHT, 316, 15 if tight else 18, Color(1.0, 0.95, 0.85))
			ty += 17.0 if tight else 20.0
			c.draw_string(f, Vector2(tx, ty), _progress(b), HORIZONTAL_ALIGNMENT_RIGHT, 316, 13 if tight else 15, Color(0.8, 0.85, 0.95))
			ty += 21.0 if tight else 26.0
		c.draw_string(f, Vector2(tx, ty), "I bag   P hero   O party   F1 help", HORIZONTAL_ALIGNMENT_RIGHT, 316, 14, Color(0.7, 0.66, 0.66))
		c.draw_string(f, Vector2(tx, ty + 18.0), "Tab journal   T travel   M map", HORIZONTAL_ALIGNMENT_RIGHT, 316, 14, Color(0.7, 0.66, 0.66))
		if not main.indoors():
			_draw_arrow(c, f, vp)
	if _banner_t > 0.0:
		var a := clampf(_banner_t / 0.6, 0.0, 1.0) * clampf((4.0 - _banner_t) / 0.25, 0.0, 1.0)
		c.draw_string(f, Vector2(0, vp.y * 0.30), _banner_a, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 40, Color(1.0, 0.85, 0.4, a))
		c.draw_string(f, Vector2(0, vp.y * 0.30 + 34), _banner_b, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 20, Color(1.0, 0.95, 0.85, a))
	if _menu_open:
		_draw_menu(c, f, vp)
	elif _journal:
		_draw_journal(c, f, vp)
	elif sheet != null and sheet.open:
		sheet.draw(c, f, vp)
	if tutor != null:                                # Claude, 2026-12-09: tips, the first steps, the opening card
		tutor.draw(c, f, vp)


func _progress(b: Dictionary) -> String:
	match str(b["type"]):
		"hunt":
			return "%d / %d slain   ·   %d gold" % [b["have"], b["need"], b["gold"]]
		"rift":                                      # Claude, 2026-12-07
			return "they open on dark nights   ·   %d gold" % b["gold"]
		_:
			var d: Vector2 = b["target"] - hero.global_position
			var where: String = "here" if not main.indoors() and d.length() < 6.0 * T else main._dir_words(d)
			if b.get("night", false):                # Claude, 2026-12-07: underworld work waits for the dark
				where += "   ·   after dark"
			return "%s   ·   %d gold" % [where, b["gold"]]


## the way to the first bounty that has a place: an arrow at the screen's edge, or a marker over it when in sight
func _draw_arrow(c: Control, f: Font, vp: Vector2) -> void:
	var tgt := Vector2.INF
	var bd := 1e18
	for b in bounties:
		if b.has("target"):
			var t: Vector2 = b["target"]
			var n = b.get("node")
			if n != null and is_instance_valid(n) and not n.dead:
				t = n.global_position
			var d := t.distance_squared_to(hero.global_position)
			if d < bd:
				bd = d
				tgt = t
	if main.story!=null and (tgt==Vector2.INF or (main.story.active and main.story.ch<=3 and main.story.target()!=Vector2.INF)):
		tgt = main.story.target()
	if tgt == Vector2.INF:
		return
	var xf: Transform2D = c.get_viewport().get_canvas_transform()
	var sp: Vector2 = xf * tgt
	var r := Rect2(Vector2(70, 70), vp - Vector2(140, 200))
	var pulse := 0.8 + 0.2 * sin(Time.get_ticks_msec() / 200.0)
	if r.has_point(sp):
		var m := sp + Vector2(0, -60.0 - 6.0 * sin(Time.get_ticks_msec() / 250.0))
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(-12, -16), m + Vector2(12, -16), m]), GOLD * pulse)
		return
	var mid := vp * 0.5
	var dir := (sp - mid).normalized()
	var k := 1e9
	if absf(dir.x) > 0.001:
		k = minf(k, (r.size.x * 0.5) / absf(dir.x))
	if absf(dir.y) > 0.001:
		k = minf(k, (r.size.y * 0.5) / absf(dir.y))
	var at := r.get_center() + dir * k
	var side := dir.orthogonal()
	c.draw_colored_polygon(PackedVector2Array([at + dir * 18.0, at - dir * 10.0 + side * 13.0, at - dir * 10.0 - side * 13.0]),
		Color(GOLD.r, GOLD.g, GOLD.b, pulse))
	var dist := int(tgt.distance_to(hero.global_position) / T)
	c.draw_string(f, at - dir * 34.0 + Vector2(-40, 6), "%d" % dist, HORIZONTAL_ALIGNMENT_CENTER, 80, 15, Color(1.0, 0.9, 0.7))


## Claude, 2026-12-07: the story scenes you have seen, to watch again (3D, scenes3d.gd)
func scenes_menu() -> void:
	var opts: Array = []
	var cut = main.cut
	main.story.add_temples(opts)
	for id in cut.ORDER:
		if main.story.seen.has(id):
			var k: Array = cut.SCENES[id]
			var sid: String = id
			opts.append(["%s  -  %s" % [k[0], k[1]], 0, true, "call", func(): main.story.replay(sid)])
	if opts.is_empty():
		opts.append(["none yet - the story's scenes play as it goes on", 0, false, "none", null])
	opts.append(["Leave", 0, true, "leave", null])
	_open("The story so far", opts)


func _panel(c: Control, r: Rect2) -> void:
	c.draw_rect(r.grow(3.0), Color(0.02, 0.01, 0.02, 0.9))
	c.draw_rect(r, Color(0.09, 0.06, 0.07, 0.94))
	c.draw_rect(r, Color(0.75, 0.55, 0.3), false, 2.0)


func _draw_menu(c: Control, f: Font, vp: Vector2) -> void:
	var w := 640.0
	for o in _menu:                                  # Claude, 2026-12-10: the box grows to its longest line (gear with gems)
		w = maxf(w, f.get_string_size("0   " + str(o[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + (190.0 if int(o[1]) > 0 else 80.0))
	w = maxf(w, f.get_string_size(_menu_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 330.0)
	w = minf(w, vp.x - 40.0)
	var lh := 36.0
	var shown := mini(_menu.size(), ROWS)
	if _menu_i < _menu_top:
		_menu_top = _menu_i
	elif _menu_i >= _menu_top + shown:
		_menu_top = _menu_i - shown + 1
	if _menu_i < shown and _menu_step(_menu_i, -1) >= _menu_i:   # the first choice: keep the words above it in view
		_menu_top = 0
	var h := 70.0 + lh * shown + 30.0
	var r := Rect2((vp.x - w) * 0.5, vp.y * 0.5 - h * 0.5, w, h)
	_panel(c, r)
	c.draw_string(f, r.position + Vector2(0, 36), _menu_title, HORIZONTAL_ALIGNMENT_CENTER, w, 24, Color(1.0, 0.85, 0.5))
	c.draw_string(f, r.position + Vector2(w - 150, 36), "gold %d" % gold, HORIZONTAL_ALIGNMENT_RIGHT, 132, 16, GOLD)
	if _menu.size() > shown:
		c.draw_string(f, r.position + Vector2(18, 36), "%d / %d" % [_menu_i + 1, _menu.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.66, 0.62))
	_menu_rects.clear()
	var num := 0
	for i in range(_menu.size()):
		if i < _menu_top or i >= _menu_top + shown:
			_menu_rects.append(Rect2())
			continue
		var o: Array = _menu[i]
		var row := Rect2(r.position.x + 14, r.position.y + 56 + (i - _menu_top) * lh, w - 28, lh - 4)
		_menu_rects.append(row)
		if i == _menu_i and not _menu_text(i):
			c.draw_rect(row, Color(0.75, 0.5, 0.2, 0.28))
			c.draw_rect(row, Color(1.0, 0.75, 0.4, 0.8), false, 1.5)
		var cost: int = o[1]
		var ok: bool = o[2] and cost <= gold
		var col := Color(1.0, 0.95, 0.85) if ok else Color(0.55, 0.52, 0.52)
		if o.size() > 6 and o[6] is Color:          # Claude, 2026-12-07: gear in its rarity's colour
			col = (o[6] as Color) if ok or not o[2] else (o[6] as Color).darkened(0.45)
		if _menu_text(i):                           # words: no number, in their own colour
			var tc := (o[6] as Color) if o.size() > 6 and o[6] is Color else Color(0.85, 0.82, 0.78)
			c.draw_string(f, row.position + Vector2(10, 23), str(o[0]), HORIZONTAL_ALIGNMENT_LEFT, w - 50, 18, tc)
			continue
		num += 1
		c.draw_string(f, row.position + Vector2(10, 23), "%d   %s" % [num, str(o[0])], HORIZONTAL_ALIGNMENT_LEFT,
			w - 150 if cost > 0 else w - 50, 18, col)
		if cost > 0:
			c.draw_string(f, row.position + Vector2(row.size.x - 130, 23), "%d gold" % cost, HORIZONTAL_ALIGNMENT_RIGHT, 120, 17,
				GOLD if cost <= gold else Color(0.9, 0.35, 0.3))
	c.draw_string(f, Vector2(r.position.x, r.end.y - 12), "W/S choose    E take    Esc leave", HORIZONTAL_ALIGNMENT_CENTER, w, 13,
		Color(0.7, 0.66, 0.62))


func _draw_journal(c: Control, f: Font, vp: Vector2) -> void:
	var w := minf(620.0, vp.x - 40.0)
	var lines: Array = []
	if main.story != null:                           # Claude, 2026-12-07: the main story
		var sj: Array = main.story.journal_lines()
		if not sj.is_empty():
			lines.append_array(sj)
			if main.lamps!=null: lines.append(["   "+main.lamps.journal(),GOLD])
			lines.append(["   V / Y · Replays and shrine trials (Lv 20 / 40)" if not cleared.has(main.story.VIGIL) else "   V / Y · Replays   ·   Bring all eight shards to the Heart", Color(0.8, 0.8, 0.85)])
			lines.append(["", Color.WHITE])
	lines.append(["BOUNTIES", Color(1.0, 0.8, 0.45)])
	if bounties.is_empty():
		lines.append(["   none - ask at a tavern", Color(0.75, 0.72, 0.72)])
	for b in bounties:
		lines.append(["   %s  -  %s" % [b["title"], _progress(b)], Color(1.0, 0.95, 0.85)])
	lines.append(["   finished: %d" % bounties_done, Color(0.8, 0.8, 0.85)])
	lines.append(["", Color.WHITE])
	lines.append(["THE WORLD", Color(1.0, 0.8, 0.45)])
	var explored := 0
	for p in _places:
		if visited.has(p[0]) and not (p[1] in ["shrine", "beacon", "start", "homestead"]):
			explored += 1
	lines.append(["   places explored    %d / %d" % [explored, totals["place"]], Color(1.0, 0.95, 0.85)])
	lines.append(["   shrines blessed    %d / %d   (+5 health each)" % [shrines, totals["shrine"]], Color(1.0, 0.95, 0.85)])
	lines.append(["   beacons lit        %d / %d   (you rise at them)" % [lit.size(), totals["beacon"]], Color(1.0, 0.95, 0.85)])
	lines.append(["   chests opened      %d / %d" % [chests_open.size(), totals["chest"]], Color(1.0, 0.95, 0.85)])
	lines.append(["   dungeons cleared   %d / %d   (and %d chests found below)" % [cleared.size(), totals["dungeon"], dun_open.size()],
		Color(1.0, 0.95, 0.85)])
	lines.append(["   Gloam rifts sealed %d   (they open on dark nights)" % rifts, Color(1.0, 0.95, 0.85)])
	var hr: String = main.hunt.rank() if main.get("hunt") != null else ""         # Claude, 2026-12-10
	lines.append(["   beasts hunted      %d%s   (tracks turn up in the wild)" % [hunts, ("   -   " + hr) if hr != "" else ""], Color(1.0, 0.95, 0.85)])
	lines.append(["   fish landed        %d%s   (make camp by water: Y)" % [fish.caught, ("   -   heaviest: %s, %.1f lb" % [fish.best_name, fish.best]) if fish.best > 0.0 else ""], Color(1.0, 0.95, 0.85)])
	lines.append(["   sieges broken      %d   (the bells ring when you are in a town by night)" % sieges, Color(1.0, 0.95, 0.85)])
	lines.append(["   joint moves made   %d   (Z, then a heavy blow: each companion joins it)" % joint.done, Color(1.0, 0.95, 0.85)])
	lines.append(["   dragons            %d / 8" % dragons, Color(1.0, 0.95, 0.85)])
	lines.append(["   lords of the lands %d / 10" % lords.size(), Color(1.0, 0.95, 0.85)])
	var dread_done := 0                              # Claude, 2026-12-07
	for k in DungeonS.DREAD:
		if cleared.has(k):
			dread_done += 1
	lines.append(["   dread dungeons     %d / %d   (far above their lands)" % [dread_done, DungeonS.DREAD.size()], Color(1.0, 0.55, 0.45)])
	lines.append(["   your land          %s" % ("%d pieces built   wood %d   stone %d   (B to build)" % [main.base.built_count(), main.base.builder.wood, main.base.builder.stone] if main.base.claimed
		else "unclaimed - walk into the Homestead"), Color(0.75, 0.95, 0.6)])
	lines.append(["", Color.WHITE])
	lines.append(["YOU", Color(1.0, 0.8, 0.45)])
	lines.append(["   level %d    gold %d    potions %d / %d" % [combat.level, gold, potions, potion_max], Color(1.0, 0.95, 0.85)])
	lines.append(["   blade +%d    armour +%d    kills %d" % [blade, armour, combat.kills], Color(1.0, 0.95, 0.85)])
	lines.append(["   might %d   vigor %d   agility %d   spirit %d   (P: %d points to spend)" % [combat.stats["might"],
		combat.stats["vigor"], combat.stats["agility"], combat.stats["spirit"], combat.points], Color(1.0, 0.95, 0.85)])
	lines.append(["   gear found %d   ·   bag %d / %d   (I)" % [loot.found, loot.bag.size(), loot.BAG_MAX], Color(1.0, 0.95, 0.85)])
	lines.append(["   damage %d   critical %.1f%% x%.2f   (%d critical hits)" % [int(combat.hero_damage()),
		combat.crit_chance() * 100.0, combat.crit_mult(), combat.crits], Color(1.0, 0.95, 0.85)])
	if main.society != null:                         # Claude, 2026-12-07: your rank, guilds, party
		lines.append(["", Color.WHITE])
		lines.append_array(main.society.journal_lines())
	if main.solmere != null:                         # Claude, 2026-12-10: Solmere's standings, and the pet at heel
		for t in main.solmere.journal_lines():
			lines.append([t, Color(1.0, 0.9, 0.7)])
	if main.lumen != null:                           # Claude, 2026-12-10: Lumenhollow's standings, your houses and rents
		for t in main.lumen.journal_lines():
			lines.append([t, Color(0.7, 0.95, 0.9)])
	if main.bell != null and main.bell.visits > 0:
		lines.append(["Bellwater   /   " + main.bell.objective(), Color("80f3de")])
	if main.pets != null and main.pets.journal_line() != "":
		lines.append([main.pets.journal_line(), Color(0.8, 0.95, 0.75)])
	if main.mounts != null and main.mounts.journal_line() != "":   # Claude, 2026-12-10
		lines.append([main.mounts.journal_line(), Color(0.95, 0.85, 0.65)])
	var lh := minf(26.0, (vp.y - 100.0) / float(lines.size()))
	var h := 64.0 + lh * lines.size() + 20.0
	var r := Rect2((vp.x - w) * 0.5, vp.y * 0.5 - h * 0.5, w, h)
	_panel(c, r)
	_journal_btn=Rect2(r.position,Vector2(w,48))
	c.draw_string(f, r.position + Vector2(0, 36), "JOURNAL    /    Scenes ›", HORIZONTAL_ALIGNMENT_CENTER, w, 24, Color(1.0, 0.85, 0.5))
	for i in lines.size():
		c.draw_string(f, r.position + Vector2(24, 70 + i * lh), str(lines[i][0]), HORIZONTAL_ALIGNMENT_LEFT, w - 40,
			int(clampf(lh * 0.62, 12.0, 16.0)), lines[i][1])


# ------------------------------------------------------------------------------------------------ dungeons (dungeon.gd)
## Claude, 2026-12-07: which chests of this dungeon were found before (chest index -> true)
## Claude, 2026-12-10: a wave of the Ember Pit is beaten: gold and xp each time, gear every fifth, the best kept
## Claude, 2026-12-10: who is at the hero's side right now
func party_here() -> Array:
	var out: Array = []
	for a in [main.pip, main.ione]:
		if a != null and is_instance_valid(a) and not a.away:
			out.append(a)
	return out


func party_order_next() -> void:
	if party_here().is_empty():
		_say("You walk alone. Companions join you as the story goes on.")
		return
	var i: int = combat.ORDERS.find(combat.party_order)
	combat.party_order = combat.ORDERS[(i + 1) % combat.ORDERS.size()]
	_say("\"%s\"" % combat.ORDER_WORDS[combat.party_order])
	combat.sfx("menu")
	for a in party_here():
		combat.ring(a.global_position + Vector2(0, -10), 26.0, Color(0.7, 0.9, 1.0), 0.35, 3.0)


## "Together!": six seconds in which companions strike twice as fast and twice as hard; once every 25 seconds
func party_rally() -> void:
	if party_here().is_empty():
		_say("You walk alone. Companions join you as the story goes on.")
		return
	if combat.rally_cd > 0.0:
		_say("They are still catching their breath (%d s)." % int(ceil(combat.rally_cd)))
		return
	combat.rally_t = 6.0
	combat.rally_cd = 25.0
	combat.sfx("gong", 1.4)
	combat.number(hero.global_position + Vector2(0, -92), "TOGETHER!", Color(0.75, 0.92, 1.0), true)
	_say("Together! Land a heavy blow (K) and they join it - " + joint.words())   # Claude, 2026-12-10: joint moves (joint.gd)
	for a in party_here():
		combat.ring(a.global_position + Vector2(0, -10), 44.0, Color(0.75, 0.92, 1.0), 0.5, 4.0)
		combat.bloom(a.global_position + Vector2(0, -24), 40.0, Color(0.75, 0.92, 1.0), 0.5)


func pit_title() -> String:
	return str(PIT_RANKS[pit_rank - 1][1]) if pit_rank > 0 else "no rank yet"


## Claude, 2026-12-10: before the steps down: go, or go on a wager (the stake is paid now; the wave must be beaten
## on this descent)
func pit_menu() -> void:
	var opts: Array = []
	var stake: int = 40 * combat.level
	var safe_w := maxi(3, int(pit_best * 0.6))
	var bold_w := maxi(5, pit_best + 1)
	opts.append(["Go down", 0, true, "call", _pit_go.bind(0, 0, 0)])
	opts.append(["Wager: beat wave %d, win %d gold" % [safe_w, int(stake * 1.5)], stake, true, "call", _pit_go.bind(stake, safe_w, int(stake * 1.5))])
	opts.append(["Bold wager: beat wave %d, win %d gold" % [bold_w, stake * 3], stake, true, "call", _pit_go.bind(stake, bold_w, stake * 3)])
	opts.append(["Your rank: %s" % pit_title(), 0, false, "none", null])
	if pit_rank < PIT_RANKS.size():
		opts.append(["Next rank: %s, at wave %d" % [PIT_RANKS[pit_rank][1], int(PIT_RANKS[pit_rank][0])], 0, false, "none", null])
	opts.append(["Not now", 0, true, "leave", null])
	_open("The Ember Pit      best: wave %d" % pit_best, opts)


func _pit_go(stake: int, wave: int, pay: int) -> void:
	pit_wager = {"stake": stake, "wave": wave, "pay": pay} if stake > 0 else {}
	_menu_open = false
	main.combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 0.6)
	main.enter_pit()
	if stake > 0:
		_say("The wager is laid: %d gold on wave %d." % [stake, wave])


## out of the Pit (up the steps, or carried out): a wager not yet won is lost
func pit_left() -> void:
	if not pit_wager.is_empty():
		_say("The wager is lost: wave %d was not beaten." % int(pit_wager["wave"]))
		pit_wager = {}


func pit_wave_done(n: int, lv: int, at: Vector2) -> void:
	var g := int(round((12.0 + 5.0 * lv) * (1.0 + 0.15 * n)))
	add_gold(g)
	var xp := 15 + 6 * lv + 4 * n
	combat.give_xp(xp)
	combat.number(at + Vector2(0, -96), "WAVE %d BEATEN   +%d gold  +%d xp" % [n, g, xp], Color(1.0, 0.85, 0.4), true)
	if n % 5 == 0:
		loot.give(loot.make(lv + n / 5, "boss" if n % 10 == 0 else "elite"), at + Vector2(0, -30))
		spill(at, g, true)
	if n > pit_best:
		pit_best = n
		if n % 5 == 0:
			_banner("WAVE %d" % n, "A new best in the Ember Pit.")
	if not pit_wager.is_empty() and n >= int(pit_wager["wave"]):     # Claude, 2026-12-10: the wager
		add_gold(int(pit_wager["pay"]))
		_banner("THE WAGER IS WON", "Wave %d beaten: %d gold is yours." % [n, int(pit_wager["pay"])])
		pit_wager = {}
	while pit_rank < PIT_RANKS.size() and n >= int(PIT_RANKS[pit_rank][0]):   # a rank, once: a piece and a purse
		var rk: Array = PIT_RANKS[pit_rank]
		pit_rank += 1
		loot.give(loot.make(lv + 2, "boss", "", int(rk[2])), at + Vector2(0, -30))
		add_gold(150 * pit_rank)
		_banner(str(rk[1]).to_upper(), "A rank in the Ember Pit: a %s piece and %d gold." % [loot.RARITY[int(rk[2])], 150 * pit_rank])
		save_game.call_deferred()
	if n % 5 == 0:
		save_game.call_deferred()


func dungeon_opened(place: String) -> Dictionary:
	var out := {}
	for k in dun_open.keys():
		var parts := str(k).rsplit("#", true, 1)
		if parts.size() == 2 and parts[0] == place:
			out[int(parts[1])] = true
	return out


## Claude, 2026-12-07: a dungeon's own marks: -1 its Hall Key found, -2 its ambush beaten
func dungeon_flag(place: String, idx: int) -> void:
	dun_open["%s#%d" % [place, idx]] = true
	save_game()


func dungeon_chest(place: String, idx: int, big: bool, at: Vector2, lv: int) -> void:
	if not big:
		dun_open["%s#%d" % [place, idx]] = true
	var value := int(round((20.0 + 8.0 * lv) * (4.0 if big else 1.0) * randf_range(0.85, 1.2)))
	spill(at + Vector2(0, -6), value, big or randf() < 0.5)
	if big:
		spill(at + Vector2(10, -4), value / 2, true)
	combat.give_xp(int((10 + 5 * lv) * (5 if big else 1)))
	if big or idx >= 50 or randf() < 0.5:            # Claude, 2026-12-07: the hoard (and the ambush's chest) always hold gear
		loot.give(loot.make(lv, "big" if big else "chest"), at)
	var dread: bool = main._dun != null and main._dun.dread
	if big and dread:                                # a dread hoard: two more pieces, Epic or better
		loot.give(loot.make(lv, "big", "", 4 if randf() < 0.3 else 3), at + Vector2(-18, 4))
		loot.give(loot.make(lv, "big", "", 3), at + Vector2(18, 4))
	combat.bloom(at + Vector2(0, -14), 60.0 if big else 34.0, Color(1.0, 0.8, 0.35), 0.4)
	_say("A great chest - the dungeon's hoard!" if big else "A chest, hidden down here.")
	save_game()


func dungeon_cleared(place: String, what: String) -> void:
	var reward := ""
	if main._dun!=null and main._dun.myth>=0 and place==main._dun.place_name:
		var trophy:=Myths.spoils(main._dun.myth,main._dun.boss.level)
		var cached:int=loot.silk_cache.size()
		loot.give(trophy,main._dun.boss.global_position)
		reward=trophy.name+(" in Cache" if loot.silk_cache.size()>cached else " in Bag")
		if cleared.has(place):
			_banner("MYTH SLAIN",reward)
			save_game()
			return
	if main._dun!=null and main._dun.domain>=0 and place==main._dun.place_name:
		var relic:=Abyss.prize(main._dun.domain)
		var before:int=loot.silk_cache.size()
		loot.give(relic,main._dun.boss.global_position)
		reward=relic.name+(" in Cache" if loot.silk_cache.size()>before else " in Bag")
		if cleared.has(place):
			_banner("LORD DEFEATED",reward)
			save_game()
			return
	var id: String=Loot.Sets.PLACE.get(place,"")
	if id!="" and main._dun!=null and is_instance_valid(main._dun.boss) and main._dun.place_name==place:
		var lord = main._dun.boss
		var piece: Dictionary = loot.roll_hunt(id,lord.level)
		if not piece.is_empty():
			var stored: int = loot.silk_cache.size()
			loot.give(piece, lord.global_position+Vector2(0,-30))
			reward = str(piece.name) + ("  ·  Bag > Cache" if loot.silk_cache.size()>stored else "  ·  In your bag")
		else:
			reward = "No %s this time. Leave and return to hunt again." % Loot.Sets.DATA[id].title
		if main._dun.set_rematch:
			_banner("HUNT COMPLETE",reward)
			save_game()
			return
	if main.story != null and main.story.TRIALS.has(place) and not cleared.has(place):
		var first:bool = place==main.story.CHOIR
		var depth:int = main.story.TRIALS[place]
		for slot in (["helmet","arms","armour"] if first else ["waist","legs"]):
			loot.give(Loot.Sets.piece("dawn",slot,depth),hero.global_position)
		if not first: loot.give(Loot.Sets.weapon("dawn",depth),hero.global_position)
		reward = "Three Sunward pieces · Bag or Cache" if first else "Sunward complete · Dawnspire · Bag or Cache"
	cleared[place] = true
	visited[place] = true
	var lv: int = main._dun.level if main._dun != null else combat.level
	combat.give_xp(60 + 20 * lv)
	if main._dun != null and main._dun.dread:        # Claude, 2026-12-07: the grind paid off
		combat.give_xp(200 + 40 * lv)
		combat.points += 3
		_banner("%s CLEARED" % what.to_upper(), ("+3 stat points and a dread hoard.  " + reward) if reward!="" else "%s falls silent. +3 stat points, and a dread hoard." % place)
		save_game()
		return
	_banner("%s CLEARED" % what.to_upper(), reward if reward!="" else "%s is quiet now. Its hoard is yours." % place)
	save_game()


# ------------------------------------------------------------------------------------------------ the film
## for the film: open a keeper's menu, the journal, or drop loot, so the picture shows it
func film(what: String) -> void:
	match what:
		"inn":
			shop("inn", hero.global_position)
		"bounties":
			_menu_at = main.outside_at()
			_open("Bounties", [])
			var opts: Array = []
			for b in offers(_menu_at):
				opts.append([b["title"] + "   (%d gold)" % b["gold"], 0, true, "take", b])
			opts.append(["Leave", 0, true, "leave", null])
			_menu = opts
		"take":
			for b in offers(hero.global_position):
				if b["type"] in ["find", "slay"]:
					_add_bounty(b)
		"smith":
			gold = 140
			shop("smith", hero.global_position)
		"journal":
			_journal = true
		"close":
			_menu_open = false
			_journal = false
			_banner_t = 0.0
			if sheet != null:
				sheet.close()
			if tutor != null:
				tutor.card_open = false
				tutor.active = false


var _film_k := 0


## Claude, 2026-12-09: film: the teaching, shown as a new game would see it
func film_teach(what: String) -> void:
	tutor.active = true
	tutor.intro_done = true
	match what:
		"card1":
			tutor.card_open = true
			tutor.card_page = 0
		"card2":
			tutor.card_open = true
			tutor.card_page = 1
		"steps":
			tutor.intro_done = true
			tutor.steps = {"walk": true, "run": true, "dash": true}
			tutor.seen = {"new": true}
			tutor._q.clear()
			tutor._tip_t = 0.0
			tutor.tip("loot")
		"help":
			sheet.show("help")


func _teleport(p: Vector2) -> void:
	var ft: Vector2i = world._free_tile(Vector2i(int(p.x / T), int(p.y / T)))
	if ft.x >= 0:
		p = (Vector2(ft) + Vector2(0.5, 0.5)) * T
	hero.global_position = p
	main.pip.global_position = p + Vector2(-30, 30)
	main.ione.global_position = p + Vector2(30, 30)
	main.cam.position = p
	main.cam.reset_smoothing()


## the film's set-up for a shot of the things to do
func film_setup(f: Dictionary) -> void:
	_film_k = 0
	var hp: Vector2 = hero.global_position
	match str(f["play"]):
		"coins":
			for i in 3:
				var a := TAU * i / 3.0 + 0.5
				main._film_pack.append(main._spawn_enemy("rat", hp + Vector2(cos(a), sin(a) * 0.7) * 70.0, 2))
		"chest":
			var best: Array = []
			var bd := 1e18
			for p in _places:
				if p[1] in CHEST_KINDS and not chests_open.has(p[0]):
					var d: float = hp.distance_to(p[2])
					if d < bd:
						bd = d
						best = p
			if not best.is_empty():
				if not _chests.has(best[0]):
					_make_chest(best)
				_teleport(_chests[best[0]].position + Vector2(0, 80))
		"shrine":
			var best: Array = []
			var bd := 1e18
			for p in _places:
				if p[1] == "shrine" and not visited.has(p[0]):
					var d: float = hp.distance_to(p[2])
					if d < bd:
						bd = d
						best = p
			if not best.is_empty():
				_teleport(best[2] + Vector2(0, best[3] + T))
		"take":
			film("take")
		"elite":
			if not _has("slay"):
				film("take")
			for b in bounties:
				if b["type"] == "slay":
					_teleport(b["target"] + Vector2(0, 7.0 * T))
		"journal":
			_journal = true
		"pitmenu":                                   # Claude, 2026-12-10
			gold = 400
			pit_best = 7
			pit_rank = 1
			pit_menu()
		"travel":
			var n := 0
			for p in _places:
				if (p[1] == "beacon" or p[1] in TOWNS) and n < 7:
					visited[p[0]] = true
					if p[1] == "beacon":
						lit[p[0]] = p[2]
					n += 1
			travel_menu()
		"savetest":
			_save_path = "user://emberdeep_save_test.json"
			gold = 123
			potions = 2
			blade = 2
			save_game(true)
			gold = 0
			potions = 0
			blade = 0
			bounties.clear()
			var ok := load_game(true) and gold == 123 and potions == 2 and blade == 2 and bounties.size() > 0
			_banner("SAVE " + ("OK" if ok else "FAILED"), "gold %d  potions %d  blade +%d  bounties %d" % [gold, potions, blade, bounties.size()])
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_save_path))
			_save_path = SAVE


## the film's autopilot for those shots: true when the picture should be taken now
func film_frame(f: Dictionary) -> bool:
	_film_k += 1
	hero.set_move_input(Vector2.ZERO)
	match str(f["play"]):
		"coins":
			if _film_k == 40:
				for e in combat.enemies.duplicate():
					if is_instance_valid(e) and not e.dead and e.global_position.distance_to(hero.global_position) < 220.0:
						combat._strike(e, (e.global_position - hero.global_position).normalized(), {"mult": 50.0, "stop": 2})
			return _film_k == 58
		"shrine":
			return _banner_t > 0.0 and _banner_t < 3.5
	return false


func film_info() -> Dictionary:
	var titles: Array = []
	for b in bounties:
		titles.append(str(b["title"]))
	return {"gold": gold, "potions": potions, "bounties": titles, "menu": _menu_title if _menu_open else "",
		"options": _menu.size() if _menu_open else 0, "coins": _coins.size(), "chests": _chests.size(), "shrines": shrines,
		"journal": _journal, "banner": _banner_a if _banner_t > 0.0 else ""}
