extends SceneTree
# Claude, 2026-12-11: Lumenhollow's logic, tried with the real lumen.gd / solmere.gd / society.gd / deepcity.gd and stand-ins for the rest
class FakeCombat extends Node:
	signal killed
	var stash := {}
	var level := 30
	var hp := 5000.0
	var hp_max := 5000.0
	var ember := 100.0
	var xp := 0
	func _get(p):
		return stash.get(p, 0.0)
	func _set(p, v):
		stash[p] = v
		return true
	func give_xp(n: int) -> void:
		xp += n
	func burst(_a = null, _b = null, _c = null, _d = null, _e = null) -> void: pass
	func ring(_a = null, _b = null, _c = null, _d = null, _e = null) -> void: pass
	func bloom(_a = null, _b = null, _c = null, _d = null) -> void: pass
	func sfx(_a = null, _b = null, _c = null) -> void: pass
	func screen_flash(_a = null, _b = null) -> void: pass
	func number(_a = null, _b = null, _c = null, _d = null) -> void: pass
	func heal(_a = null) -> void: pass
class FakeTutor extends RefCounted:
	func tip(_k: String) -> void: pass
class FakeForage extends RefCounted:
	var mats := {"herb": 0, "ore": 0, "hide": 0, "ash": 0, "fish": 0}
class FakeMounts extends RefCounted:
	var owned := {}
	var out := ""
	var riding := false
	func give(id: String, _w := "") -> void:
		owned[id] = true
		out = id
	func has(id: String) -> bool:
		return owned.has(id)
	func stable(_a = null, _b = null, _c = null, _d = null) -> void: pass
class FakePlay extends Node:
	var main
	var gold := 20000
	var potions := 3
	var potion_max := 5
	var bounties: Array = []
	var bounties_done := 0
	var MAX_BOUNTIES := 4
	var _menu: Array = []
	var _menu_open := false
	var _menu_title := ""
	var tutor := FakeTutor.new()
	var forage := FakeForage.new()
	var _save_path := "user://lw_test_save.json"
	var _places: Array = []
	var says: Array = []
	var gems = null
	var calling = null
	func menu_open() -> bool:
		return _menu_open
	func _say(t: String) -> void:
		says.append(t)
	func _banner(a: String, b: String) -> void:
		says.append(a + " / " + b)
	func _open(title: String, opts: Array) -> void:
		_menu_title = title
		_menu = opts
		_menu_open = true
	func add_gold(n: int) -> void:
		gold += n
	func _region_level(_r: int) -> int:
		return 5
	func _add_bounty(b: Dictionary) -> void:
		bounties.append(b)
	func _complete(b: Dictionary) -> void:
		if not bounties.has(b):
			return
		bounties.erase(b)
		bounties_done += 1
		gold += int(b["gold"])
		main.society.on_bounty(b)
	func _choose(i: int) -> void:
		var o: Array = _menu[i]
		if not o[2] or int(o[1]) > gold:
			return
		gold -= int(o[1])
		_menu_open = false
		match str(o[3]):
			"call":
				(o[4] as Callable).call()
	func save_game(_force := false) -> void:
		var d := {"lumen": main.lumen.save_state(), "solmere": main.solmere.save_state()}
		if main._in_city:
			d["city"] = [0.0, 0.0, "Gallowsport", main._city_id]
		var f := FileAccess.open(_save_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(d))
class FakeSociety extends "res://society.gd":
	func apply_perks() -> void: pass
	func price_mult() -> float:
		return 1.0
	func _process(_d: float) -> void: pass
	func _task_of(k: String, _at: Vector2, _reg: int, lv: int) -> Dictionary:
		return {"title": "fake %s" % k, "kind": k, "gold": 50, "xp": 30, "level": lv, "need": 1, "have": 0}
class FM extends Node:
	const T := 32.0
	var play
	var combat
	var society
	var lumen
	var solmere
	var mounts = FakeMounts.new()
	var pets = null
	var minimap = null
	var hero: Node2D
	var city
	var day_n := 3
	var day_t := 0.5
	var _in_city := true
	var _city_id := "lumen"
	var _city_from := [Vector2(100, 100), "Gallowsport"]
	var _room = null
	var cam := Node2D.new()
	var pip = null
	var ione = null
	var _push_up := false
	var _door_cool := 0.0
	var _under_atlas: Texture2D
	var _under_rects := {}
	var _city_atlas: Texture2D
	var _city_rects := {}
	var _sheet: Texture2D
	var _meta := {}
	var _int_atlas: Texture2D
	var _int_rects := {}
	func is_night() -> bool:
		var h := day_t * 24.0
		return h >= 20.5 or h < 5.5
	func outside_at() -> Vector2:
		return Vector2(100, 100)
	func _region_at(_p: Vector2) -> int:
		return 1
	func pass_time_to(_t: float) -> void: pass
	func clock_text() -> String:
		return "6:00"
	func leave_city(_a, _b) -> void:
		_in_city = false
	func enter_city(_a, _b, which) -> void:
		_in_city = true
		_city_id = str(which)
	func city_enter(_h, _d) -> void: pass
	func _sky() -> Array:
		return [Color(0.3, 0.33, 0.52), 1.0]
	func get_perk(_k) -> float:
		return 0.0
	var _lc_pass := 0
	var _lc_fail := 0
	var _lc_q := 0
	var _lc_guard := 0
	var _lc_hold := 0
	var _lc_spot := ""
	var _lc_st := -1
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
							play._complete(b)
					_lc("quest %s: the errand became a bounty that finishes the step" % id, made)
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

var fm
var stage := 0
var f := 0

func _initialize() -> void:
	fm = FM.new()
	root.add_child(fm)
	fm.combat = FakeCombat.new()
	fm.add_child(fm.combat)
	fm.play = FakePlay.new()
	fm.play.main = fm
	fm.add_child(fm.play)
	fm.society = FakeSociety.new()
	fm.add_child(fm.society)
	fm.society.main = fm
	fm.society.play = fm.play
	fm.society.combat = fm.combat
	fm.lumen = load("res://lumen.gd").new()
	fm.lumen.main = fm
	fm.add_child(fm.lumen)
	fm.lumen.setup(fm)
	fm.solmere = load("res://solmere.gd").new()
	fm.solmere.main = fm
	fm.add_child(fm.solmere)
	fm.solmere.setup(fm)
	fm.hero = Node2D.new()
	fm._city_atlas = _tex("res://assets/city.png")
	fm._city_rects = _json("res://assets/city.json")
	fm._sheet = _tex("res://assets/sprites.png")
	fm._meta = _json("res://assets/sprites.json")
	fm._int_atlas = _tex("res://assets/interior.png")
	fm._int_rects = _json("res://assets/interior.json")
	fm._under_atlas = _tex("res://assets/under.png")
	fm._under_rects = _json("res://assets/under.json")
	fm.city = load("res://deepcity.gd").new()
	fm.add_child(fm.city)
	fm.city.setup(fm)
	fm.city.shown(true)
	fm.city.actors.add_child(fm.hero)
	fm.add_child(fm.cam)
	fm.mounts.out = ""
	print("LW start; society=", fm.society.recruited, " lumen NPCs ", fm.lumen.NPCS.size())

func _tex(p: String) -> Texture2D:
	var im := Image.load_from_file(ProjectSettings.globalize_path(p))
	return ImageTexture.create_from_image(im)

func _json(p: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(p))

func _process(delta: float) -> bool:
	f += 1
	fm.play._menu_open = false
	fm.city.step(0.05)
	match stage:
		0:
			fm._lc_houses()
			fm.day_n += 0
			stage = 1
			f = 0
		1:
			if f == 3:
				fm.day_t = 0.9995
			if f > 6:
				fm.day_t = 0.001
				fm.day_n += 1
				fm._lc_clock_check()
				stage = 2
				f = 0
		2:
			if fm._lc_quests():
				fm._lc("moonstag: the stag is in the stable", fm.mounts.has("stag"))
				for fl in ["pike", "reeve_friend", "encore", "glowjar", "lampfree", "lift", "goodtenant", "bearer"]:
					fm._lc("quest reward flag '%s'" % fl, fm.lumen.flags.has(fl))
				stage = 3
		3:
			fm._lc_companions()
			stage = 4
		4:
			fm._lc_save()
			stage = 5
		5:
			fm.play._menu_open = false
			fm.lumen.talk("garrow")
			var rr: String = fm._lc_pick("Ride the Great Lift")
			fm._lc("Garrow offers the Great Lift once the cog is cast, and it carries you up", rr == "ok" and not fm._in_city, "row " + rr)
			fm.lumen.flags.erase("lift")
			fm.play._menu_open = false
			fm.lumen.talk("garrow")
			var shut := true
			for o in fm.play._menu:
				if str(o[0]).findn("Ride the Great Lift") >= 0:
					shut = false
			fm._lc("without the cog the Lift is stuck (no ride offered)", shut)
			stage = 6
		6:
			print("LW DONE pass=%d fail=%d" % [fm._lc_pass, fm._lc_fail])
			return true
	return false
