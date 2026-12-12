extends Node2D
## Claude, 2026-12-07: the people of the realm's towns (Sir: "more npcs characters with quest and purposes", "soldiers
## in each city with routes they travel and pace around the cities and some guard gates sometimes they confront
## monsters they wander into the city or close by some guard nobles and kings", "secret factions like underworld
## factions assassins, thieves"):
##   * TOWNSFOLK walk the streets by day, each with a purpose and a piece of work for you (walk up, E to talk):
##     the farmer (wolves at the fold), the merchant (goods to carry; sells potions), the scholar (a lost place to
##     find), the herbalist (cheap draughts; herbs from a shrine), the bard (sings your deeds for a tip), the crier
##     (the news and a WANTED poster), the beggar (a coin buys a whisper), the hunter (the werewolf of the woods),
##     lords and ladies of the court (petitions; two royal guards walk beside each of them)
##   * SOLDIERS: guards walk routes along the streets and stop at the crossings to look about; two stand at every
##     gate of a castle or city; a captain keeps the square and gives the watch's work. Any monster that comes within
##     eight tiles of a guard is met with steel; a guard who falls gets up again after half a minute. By night the
##     dark comes to the gates: now and then a few of the night's kin walk in toward the square.
##   * THE UNDERWORLD, by night, to those who know: a Gloam Hand (thieves) where the beggar said, a Black Lantern
##     smuggler by the docks, the Fence's night market, and a Silent Knife for the Hands' best. Cutthroats wait in
##     the dark streets for a fat purse that no Hand protects.
## The places' streets come from the world builder (towns.py -> emberdeep_world.json "streets" and "boxes"); without
## them the people keep to a ring around the place's middle.

const SIGHT := 8.0                      # tiles: a guard sees a monster this far off
const NEAR := 42.0                      # tiles (past the place's edge): its people come out
const FAR := 60.0                       # and go in again past this
const TALK := 48.0                      # px: close enough to talk
const KINDS := ["city", "town", "port", "village", "castle"]
## name shown, where (kinds of place), when (day / night / any), what they are for (said first when you talk)
const ROLES := {
	"farmer": ["Farmer", ["village", "town"], "day", "I keep the fields outside the walls. Wolves have been at the fold again - three ewes this week."],
	"merchant": ["Merchant", ["town", "city", "port"], "day", "I trade along the roads: draughts, cloth, salt. Always short of a carrier I can trust."],
	"scholar": ["Scholar", ["city", "town"], "day", "I map the old kingdom and its ruins. Half the realm is still blank on my charts."],
	"herbalist": ["Herbalist", ["village", "town"], "day", "I brew healing draughts from herbs that grow by the old shrines. Cheaper than the inn's."],
	"bard": ["Bard", ["town", "city", "port"], "any", "I sing the realm's news in the square - and the deeds of anyone worth a song."],
	"crier": ["Town Crier", ["city", "town", "port"], "day", "Hear ye! The news of the realm, and the faces on the WANTED posters."],
	"beggar": ["Beggar", ["city", "port", "town"], "any", "Nobody looks at a beggar. So a beggar sees everything... and sells it for a coin."],
	"hunter": ["Hunter", ["village", "town"], "day", "I track the beasts of the wild. Something bigger than a wolf hunts these woods by night."],
	"lady": ["Lady of the Court", ["city", "castle"], "day", "The Crown remembers those who serve it. I have petitions, if you have the stomach."],
	"noble": ["Lord of the Court", ["city", "castle"], "day", "The realm is fraying at its edges. A sword in the right place earns a noble's thanks."],
	"captain": ["Captain of the Watch", ["city", "castle", "town", "port"], "any", "My guards walk the streets and hold the gates. When the dark comes in, we meet it."],
	"thief": ["Gloam Hand", ["city", "port", "town"], "night", "The beggar sent you? Then you may know us: the Gloam Hands. Purses, ledgers, locks."],
	"smuggler": ["Black Lantern smuggler", ["port"], "night", "A black lantern means cargo the harbourmaster never sees. Interested?"],
	"fence": ["The Fence", ["city", "port"], "night", "No names, no questions. I buy what you found and sell what fell off a cart."],
	"assassin": ["Silent Knife", ["city", "port"], "night", "The Hands speak well of you. The Silent Knives have work that leaves no witnesses."],
}
const FOLK := {   # who lives in each kind of place (the soldiers come besides)
	"city": ["merchant", "scholar", "bard", "crier", "beggar", "lady", "noble", "captain", "thief", "fence", "assassin"],
	"town": ["farmer", "merchant", "scholar", "herbalist", "bard", "crier", "beggar", "hunter", "captain", "thief"],
	"port": ["merchant", "bard", "crier", "beggar", "captain", "thief", "smuggler", "fence", "assassin"],
	"village": ["farmer", "herbalist", "hunter"],
	"castle": ["lady", "noble", "captain"],
}
const PATROLS := {"city": 5, "town": 2, "port": 2, "village": 1, "castle": 3}
const STANDS := ["crier", "captain", "merchant", "beggar", "bard", "fence", "smuggler", "thief", "assassin"]

var main
var play
var combat
var world
var hero
var society
var T := 32.0
var _towns := {}                        # place -> {kind, at, reg, lv, g (street graph), gates, people, foes, night, raid_t}
var _tick := 0.0
var _near_p = null                      # the person you can talk to now
var _purse_t := 150.0
var _shout_t := 0.0


func setup(m) -> void:
	main = m
	play = m.play
	combat = m.combat
	world = m.world
	hero = m.hero
	society = m.society
	T = m.T


## every frame outdoors (main.gd)
func update(delta: float) -> void:
	_tick -= delta
	_shout_t -= delta
	if _tick <= 0.0:
		_tick = 0.5
		_refresh()
	_raids(delta)
	_cutthroats(delta)
	_near_p = null
	if play.menu_open() or main._fallen > 0.0:
		return
	var hp: Vector2 = hero.global_position
	var bd := TALK
	for tn in _towns:
		for p in _towns[tn]["people"]:
			if not is_instance_valid(p) or p.down or not ROLES.has(p.role):
				continue
			var d: float = p.global_position.distance_to(hp)
			if d < bd:
				bd = d
				_near_p = p
	if _near_p != null and main._hint.text == "":
		main._hint.text = "E  Talk to the %s" % str(ROLES[_near_p.role][0]).to_lower()


## E outdoors: talk to whoever is near (true when someone was)
func talk_near() -> bool:
	if _near_p == null or not is_instance_valid(_near_p):
		return false
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and e.state in ["chase", "tell", "attack"] and e.global_position.distance_to(hero.global_position) < 300.0:
			return false                          # a fight: E is the charge again
	_talk(_near_p)
	return true


# ------------------------------------------------------------------------------------------------ the places come alive
func _refresh() -> void:
	var hp: Vector2 = hero.global_position
	for p in play._places:
		if not (str(p[1]) in KINDS):
			continue
		var d: float = hp.distance_to(p[2])
		var nm: String = p[0]
		if d < NEAR * T + float(p[3]) and not _towns.has(nm):
			_populate(p)
		elif _towns.has(nm) and d > FAR * T + float(p[3]):
			_depopulate(nm)
	for nm in _towns:
		var tw: Dictionary = _towns[nm]
		if bool(tw["night"]) != main.is_night():
			tw["night"] = main.is_night()
			_retime(nm)


func _populate(p: Array) -> void:
	var nm: String = p[0]
	var kind: String = p[1]
	var reg: int = int(p[4])
	var tw := {"kind": kind, "at": p[2], "reg": reg, "lv": play._region_level(reg), "people": [], "foes": [],
		"night": main.is_night(), "raid_t": randf_range(30.0, 70.0)}
	tw["g"] = _graph(nm, p[2])
	tw["gates"] = _gates(nm, p[2]) if kind in ["city", "castle"] else []
	_towns[nm] = tw
	for i in int(PATROLS.get(kind, 1)) + (1 if main.is_night() and kind != "village" else 0):
		_spawn(nm, "guard", _node_pos(tw, -1), false)
	for gt in tw["gates"]:
		for side in [-1.0, 1.0]:
			var gp: Vector2 = gt[0] + gt[1].orthogonal() * side * 1.3 * T
			if world.is_blocked(gp):
				gp = gt[0] + gt[1].orthogonal() * side * 0.6 * T
			var g = _spawn(nm, "guard", gp, true)
			if g != null:
				g.face = -gt[1]
	_spawn_folk(nm)


func _spawn_folk(nm: String) -> void:
	var tw: Dictionary = _towns[nm]
	var have := {}
	for p in tw["people"]:
		if is_instance_valid(p):
			have[p.role] = true
	for role in FOLK.get(str(tw["kind"]), []):
		if have.has(role) or not _shows(role, nm):
			continue
		var stand: bool = role in STANDS
		var at: Vector2 = _node_pos(tw, 0 if role in ["crier", "captain", "bard"] else -1)
		if role in ["thief", "fence", "assassin", "smuggler", "beggar"]:
			at = _node_pos(tw, -2)                    # the far end of a street, out of the light
		var who = _spawn(nm, role, at, stand)
		if who == null:
			continue
		if role in ["lady", "noble"]:                 # two royal guards walk beside every noble
			for side in [-1.0, 1.0]:
				var rg = _spawn(nm, "royal", at + Vector2(side * 26.0, 6.0), false)
				if rg != null:
					rg.follow = who
					rg.side = side


## does this person come out now?
func _shows(role: String, _nm: String) -> bool:
	var when: String = ROLES[role][2]
	var night: bool = main.is_night()
	if when == "day" and night:
		return false
	if when == "night" and not night:
		return false
	match role:
		"thief":
			return society.secret("hands") or society.guilds.has("hands")
		"fence":
			return society.guilds.has("hands") or society.guilds.has("lantern")
		"assassin":
			return int(society.guilds.get("hands", -1)) >= 1 or society.guilds.has("knives")
		"smuggler":
			return combat.level >= 6
	return true


## dusk or dawn: the day's folk go in, the night's come out (out of sight)
func _retime(nm: String) -> void:
	var tw: Dictionary = _towns[nm]
	var c: Vector2 = main.cam.global_position
	var view: Vector2 = get_viewport().get_visible_rect().size / main.cam.zoom
	var seen := Rect2(c - view * 0.6, view * 1.2)
	for p in tw["people"].duplicate():
		if not is_instance_valid(p):
			continue
		var r: String = p.role
		if r == "royal":
			continue
		if ROLES.has(r) and not _shows(r, nm) and not seen.has_point(p.global_position):
			for q in tw["people"]:
				if is_instance_valid(q) and q.follow == p:
					q.queue_free()
			p.queue_free()
	tw["people"] = tw["people"].filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
	_spawn_folk(nm)


func _depopulate(nm: String) -> void:
	var tw: Dictionary = _towns[nm]
	for p in tw["people"]:
		if is_instance_valid(p):
			p.queue_free()
	for f in tw["foes"]:
		if is_instance_valid(f) and not f.dead and f.state in ["wander", "return"]:
			f.queue_free()
	_towns.erase(nm)


func _spawn(nm: String, role: String, at: Vector2, stand: bool):
	var mr = main._meta.get(role)
	if mr == null:
		return null
	var tw: Dictionary = _towns[nm]
	var p := Person.new()
	p.P = self
	p.role = role
	p.place = nm
	p.soldier = role in ["guard", "captain", "royal"]
	p.stand = stand
	p.post = at
	p.position = at
	p.g = tw["g"]
	var lv: int = tw["lv"]
	p.hp_max = 70.0 + 14.0 * lv
	p.hp = p.hp_max
	p.dmg = 7.0 + 1.8 * lv
	if role == "royal" or role == "captain":
		p.hp_max *= 1.5
		p.hp = p.hp_max
		p.dmg *= 1.3
	p.speed = 44.0 if p.soldier else 30.0
	world._entities.add_child(p)
	p.make(main._sheet, mr)
	tw["people"].append(p)
	return p


# ------------------------------------------------------------------------------------------------ streets and gates
## the place's streets as a graph: points every ~3 tiles along each street, joined where they meet
func _graph(nm: String, at: Vector2) -> Dictionary:
	var nodes: Array = []
	var adj: Array = []
	var box = main.ed.get("boxes", {}).get(nm)
	if box != null and main.ed.has("streets"):
		var r := Rect2(float(box[0]) * T, float(box[1]) * T, (float(box[2]) - float(box[0])) * T, (float(box[3]) - float(box[1])) * T).grow(T)
		for s in main.ed["streets"]:
			var pts: Array = s.get("points", []) if s is Dictionary else s
			if pts.size() < 2:
				continue
			var a0 := Vector2(float(pts[0][0]), float(pts[0][1])) * T
			var a1 := Vector2(float(pts[-1][0]), float(pts[-1][1])) * T
			if not r.has_point(a0) and not r.has_point(a1):
				continue
			var prev := -1
			for i in pts.size() - 1:
				var a := Vector2(float(pts[i][0]), float(pts[i][1])) * T
				var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1])) * T
				var n := maxi(1, int(a.distance_to(b) / (3.0 * T)))
				for k in n + (1 if i == pts.size() - 2 else 0):
					var q := a.lerp(b, float(k) / float(n))
					if world.is_blocked(q) or not r.has_point(q):
						prev = -1
						continue
					var idx := _node_at(nodes, adj, q)
					if prev >= 0 and prev != idx and not (idx in adj[prev]):
						adj[prev].append(idx)
						adj[idx].append(prev)
					prev = idx
			if nodes.size() > 260:
				break
	if nodes.size() < 4:                          # no streets known: a ring round the middle
		nodes.clear()
		adj.clear()
		for i in 8:
			var a := TAU * i / 8.0
			var q: Vector2 = at + Vector2(cos(a), sin(a) * 0.8) * 5.0 * T
			if world.is_blocked(q):
				q = at + Vector2(cos(a), sin(a) * 0.8) * 2.5 * T
			nodes.append(q)
			adj.append([])
		for i in 8:
			adj[i].append((i + 1) % 8)
			adj[(i + 1) % 8].append(i)
	# the square: the node nearest the middle
	var mid := 0
	var md := 1e18
	for i in nodes.size():
		var d: float = nodes[i].distance_squared_to(at)
		if d < md:
			md = d
			mid = i
	return {"nodes": nodes, "adj": adj, "mid": mid}


func _node_at(nodes: Array, adj: Array, q: Vector2) -> int:
	for i in nodes.size():
		if nodes[i].distance_to(q) < 1.6 * T:
			return i
	nodes.append(q)
	adj.append([])
	return nodes.size() - 1


## a node to stand on: 0 the square, -1 any, -2 a dead end (one way in) far from the square
func _node_pos(tw: Dictionary, which: int) -> Vector2:
	var g: Dictionary = tw["g"]
	var nodes: Array = g["nodes"]
	if nodes.is_empty():
		return tw["at"]
	if which == 0:
		return nodes[int(g["mid"])]
	if which == -2:
		var ends: Array = []
		for i in nodes.size():
			if g["adj"][i].size() <= 1:
				ends.append(i)
		if not ends.is_empty():
			return nodes[ends[randi() % ends.size()]]
	return nodes[randi() % nodes.size()]


## where the roads come in through the walls: [point inside the gate, the way out]
func _gates(nm: String, at: Vector2) -> Array:
	var out: Array = []
	var box = main.ed.get("boxes", {}).get(nm)
	if box == null:
		return out
	var r := Rect2(float(box[0]) * T, float(box[1]) * T, (float(box[2]) - float(box[0])) * T, (float(box[3]) - float(box[1])) * T)
	var lines: Array = []
	for s in main.ed.get("roads", []):
		lines.append(s.get("points", []) if s is Dictionary else s)
	for s in main.ed.get("streets", []):
		lines.append(s.get("points", []) if s is Dictionary else s)
	for pts in lines:
		if not (pts is Array) or pts.size() < 2:
			continue
		for i in pts.size() - 1:
			if not (pts[i] is Array) or not (pts[i + 1] is Array):
				continue
			var a := Vector2(float(pts[i][0]), float(pts[i][1])) * T
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1])) * T
			var ia := r.has_point(a)
			var ib := r.has_point(b)
			if ia == ib:
				continue
			var inside := a if ia else b
			var outside := b if ia else a
			var cross := inside
			for k in 12:                          # step out to the box's edge
				var mid := inside.lerp(outside, 0.5)
				if r.has_point(mid):
					inside = mid
				else:
					outside = mid
				cross = inside
			var way := (outside - inside).normalized()
			var spot := cross - way * 1.5 * T
			for k in 6:
				if not world.is_blocked(spot):
					break
				spot -= way * 0.8 * T
			if world.is_blocked(spot):
				continue
			var dup := false
			for o in out:
				if o[0].distance_to(spot) < 6.0 * T:
					dup = true
			if not dup:
				out.append([spot, way])
			if out.size() >= 4:
				return out
	return out


# ------------------------------------------------------------------------------------------------ monsters and the watch
## a monster a guard can see (not a boss, not a dragon)
func monster_near(at: Vector2, r: float):
	var best = null
	var bd := r
	for e in combat.enemies:
		if not is_instance_valid(e) or e.dead or e.boss or not ("foe" in e) or e.has_meta("asleep"):   # Claude, 2026-12-10: hunt.gd
			continue
		var d: float = e.global_position.distance_to(at)
		if d < bd:
			bd = d
			best = e
	return best


func shout(p) -> void:
	if _shout_t > 0.0:
		return
	_shout_t = 8.0
	combat.number(p.global_position + Vector2(0, -78), ["To arms!", "Monster!", "Hold the line!", "For the realm!"][randi() % 4],
		Color(0.7, 0.85, 1.0), false)


## by night the dark comes to the gates: two or three of the night's kin walk in toward the square
func _raids(delta: float) -> void:
	if not main.is_night():
		return
	for nm in _towns:
		var tw: Dictionary = _towns[nm]
		if str(tw["kind"]) == "village" and randf() < 0.5:
			continue
		tw["raid_t"] = float(tw["raid_t"]) - delta * main.wick.raid_rate(nm)
		if float(tw["raid_t"]) > 0.0:
			continue
		tw["raid_t"] = randf_range(110.0, 190.0)
		tw["foes"] = tw["foes"].filter(func(f): return is_instance_valid(f) and not f.dead)
		if tw["foes"].size() >= 3 or randf() > 0.6:
			continue
		var gates: Array = tw["gates"]
		var from: Vector2
		if not gates.is_empty():
			var gt: Array = gates[randi() % gates.size()]
			from = gt[0] + gt[1] * 5.0 * T
		else:
			var a := randf() * TAU
			from = tw["at"] + Vector2(cos(a), sin(a)) * 16.0 * T
		if world.is_blocked(from) or from.distance_to(hero.global_position) < 6.0 * T:
			continue
		var n := 2 + randi() % 2
		var names: Array = []
		for k in n:
			var kind: String = main._kind_for(int(tw["reg"]), randi() % 3, true)
			if main.is_elite_kind(kind):
				kind = "zombie" if randf() < 0.5 else "ghoul"
			var pos: Vector2 = from + Vector2(randf_range(-40, 40), randf_range(-30, 30))
			if world.is_blocked(pos):
				pos = from
			var cr = main._spawn_enemy(kind, pos, int(tw["lv"]))
			cr.home = tw["at"]
			cr.calm()                                 # it walks in toward the square
			tw["foes"].append(cr)
			if not (kind in names):
				names.append(kind)
		if hero.global_position.distance_to(tw["at"]) < 40.0 * T:
			play._say("The night comes to %s: %s at the gates! The watch turns out." % [nm, _plural(names)])


func _plural(kinds: Array) -> String:
	var out: Array = []
	for k in kinds:
		out.append(str(play.PLURAL.get(k, k + "s")))
	return " and ".join(out)


## a dark street, a fat purse and no Hand to vouch for you: cutthroats
func _cutthroats(delta: float) -> void:
	_purse_t -= delta
	if _purse_t > 0.0:
		return
	_purse_t = randf_range(120.0, 220.0)
	var purse_ok: bool = play.gold >= 150 and not society.guilds.has("hands")
	var knife_ok: bool = society.rank >= 5 and not society.guilds.has("knives")
	if not main.is_night() or main.in_fight() or not (purse_ok or knife_ok):
		return
	var here := ""
	for nm in _towns:
		if str(_towns[nm]["kind"]) in ["city", "port", "town"] and hero.global_position.distance_to(_towns[nm]["at"]) < 14.0 * T:
			here = nm
	if here == "" or randf() > 0.45:
		return
	var tw: Dictionary = _towns[here]
	var knife: bool = knife_ok and (not purse_ok or randf() < 0.35)
	for k in (1 if knife else 2):
		var a := randf() * TAU
		var pos: Vector2 = hero.global_position + Vector2(cos(a), sin(a) * 0.7) * 6.0 * T
		for t in 6:
			if not world.is_blocked(pos):
				break
			a += 1.0
			pos = hero.global_position + Vector2(cos(a), sin(a) * 0.7) * 6.0 * T
		if world.is_blocked(pos):
			continue
		var cr = main._spawn_enemy("assassin" if knife else "cutthroat", pos, int(tw["lv"]) + (3 if knife else 0))
		cr.engage()
		tw["foes"].append(cr)
	if knife:
		play._say("A hooded figure steps out of the dark: someone paid the Silent Knives for your head.")
	else:
		play._say("\"Your purse, stranger - or your throat!\"   (cutthroats; the Gloam Hands keep their own safe)")


# ------------------------------------------------------------------------------------------------ talking
func _talk(p) -> void:
	var role: String = p.role
	var nm: String = p.place
	var tw: Dictionary = _towns.get(nm, {})
	var at: Vector2 = p.global_position
	var R: Array = ROLES[role]
	var opts: Array = []
	opts.append_array(society._lines("\"%s\"" % main.wick.greeting(nm,role,R[3]), Color(1.0, 0.92, 0.75)))
	var key := "%s|%s" % [nm, role]
	var open = _open_work(key)
	match role:
		"bard":
			opts.append(["Tip the bard: a song of your deeds", 10, play.gold >= 10, "call", func(): _song(key)])
		"beggar":
			opts.append(["Give a coin and listen", 5, play.gold >= 5, "call", func(): _whisper(nm)])
		"merchant", "herbalist":
			var pc := 15 if role == "herbalist" else 18
			if nm==main.lamps.WICK and main.wick.stage>=1: pc-=5
			opts.append(["Buy a healing draught", pc, play.gold >= pc and play.potions < play.potion_max, "call", func(): _potion(pc)])
			if role == "merchant":
				opts.append(["See the wares (the market)", 0, true, "call", func(): play.market_at(at)])
		"fence":
			opts.append(["Trade with the Fence (the night market)", 0, true, "call", func(): play.market_at(at)])
		"thief":
			opts.append(["The Gloam Hands: who they are, and joining them", 0, true, "call", func(): society.guild_menu("hands", at)])
		"smuggler":
			opts.append(["The Black Lantern: who they are, and joining them", 0, true, "call", func(): society.guild_menu("lantern", at)])
		"assassin":
			opts.append(["The Silent Knives: who they are, and joining them", 0, true, "call", func(): society.guild_menu("knives", at)])
		"captain":
			opts.append_array(society._lines(_watch_news(nm), Color(0.8, 0.9, 1.0)))
	if role in ["farmer", "merchant", "scholar", "herbalist", "crier", "hunter", "lady", "noble", "captain"]:
		if open != null:
			opts.append(["(Your work for them: %s)" % open["title"], 0, false, "none", null, null, Color(0.75, 0.95, 0.6)])
		else:
			opts.append(["Ask for work", 0, play.bounties.size() < play.MAX_BOUNTIES, "call", func(): _work(p, key, tw, at)])
	opts.append(["Leave", 0, true, "leave", null])
	play._open(str(R[0]), opts)


func _open_work(key: String):
	for b in play.bounties:
		if str(b.get("from", "")) == key:
			return b
	return null


func _work(p, key: String, tw: Dictionary, at: Vector2) -> void:
	var role: String = p.role
	var reg: int = tw.get("reg", main._region_at(at))
	var lv: int = play._region_level(reg)
	var b := {}
	var words := ""
	match role:
		"farmer":
			var kind: String = "wolf" if reg in [1, 4, 6] else main._kind_for(reg, 0)
			b = play._hunt(kind, 5, lv)
			b["title"] = "Farmer: hunt 5 %s near the fields" % str(play.PLURAL.get(kind, kind + "s"))
			words = "Five of them and my flock can sleep again. I'll pay what I can."
		"merchant":
			b = _carry(at, ["town", "city", "port"], "goods", "Merchant")
			words = "Mind the crates - and the roads after dark."
		"scholar":
			b = society._task_of("find_wild", at, reg, lv)
			if not b.is_empty():
				b["title"] = "Scholar: %s (for the charts)" % b["title"]
			words = "Walk there, see it with your own eyes, and I'll put your name in the margin."
		"herbalist":
			b = _carry(at, ["shrine", "landmark"], "moonpetal", "Herbalist")
			if not b.is_empty():
				b["title"] = "Herbalist: gather moonpetal at %s" % b["place"]
			words = "Moonpetal grows only where the old gods were prayed to. Bring me some."
		"crier":
			for o in play.offers(at):
				if o["type"] == "slay":
					b = o
			if not b.is_empty():
				b["title"] = "WANTED: %s" % b["title"]
			words = "Dead, mind. The Crown pays for proof."
		"hunter":
			b = _slay(at, "werewolf", "the Grey Hunger", lv + 3)
			words = "It walks on two legs when the moon is up. Silver or steel - just finish it."
		"lady", "noble":
			b = society._make_task("noble", at)
			words = b.get("words", "See it done, and the court will hear your name.")
		"captain":
			var kind2: String = main._kind_for(reg, randi() % 3, true)
			if main.is_elite_kind(kind2):
				kind2 = "zombie"
			b = play._hunt(kind2, 6, lv)
			b["title"] = "Watch: hunt 6 %s (they come by night)" % str(play.PLURAL.get(kind2, kind2 + "s"))
			words = "They come at night. Thin them out and my guards will thank you."
	if b.is_empty():
		play._say("%s: \"Nothing just now - come back another day.\"" % ROLES[role][0])
		return
	b["from"] = key
	b["renown"] = int(b.get("renown", 4))
	play._add_bounty(b)
	if words != "":
		play._say("%s: \"%s\"" % [ROLES[role][0], words])


func _carry(at: Vector2, kinds: Array, what: String, who: String) -> Dictionary:
	var best: Array = []
	var bd := 1e18
	for p in play._places:
		if not (str(p[1]) in kinds) or play._given.has(p[0]):
			continue
		var d: float = at.distance_to(p[2])
		if d < 25.0 * T or d > 320.0 * T:
			continue
		if d < bd:
			bd = d
			best = p
	if best.is_empty():
		return {}
	var plv: int = play._region_level(int(best[4]))
	return {"type": "reach", "title": "%s: carry %s to %s" % [who, what, best[0]], "place": best[0], "target": best[2],
		"radius": float(best[3]) + 2.0 * T, "gold": 40 + int(bd / T * 0.4) + 8 * plv, "xp": 25 + 8 * plv}


func _slay(at: Vector2, kind: String, nm: String, lv: int) -> Dictionary:
	var best: Array = []
	var bd := 1e18
	for p in play._places:
		if not (str(p[1]) in ["lair", "landmark"]) or play._given.has(p[0]):
			continue
		var d: float = at.distance_to(p[2])
		if d > 20.0 * T and d < bd:
			bd = d
			best = p
	if best.is_empty():
		return {}
	var ft: Vector2i = world._free_tile(Vector2i(int(best[2].x / T), int(best[2].y / T)))
	var tp: Vector2 = (Vector2(ft) + Vector2(0.5, 0.5)) * T if ft.x >= 0 else best[2]
	return {"type": "slay", "title": "Slay %s (a %s, near %s)" % [nm, kind, best[0]], "name": nm, "kind": kind, "level": lv,
		"place": best[0], "target": tp, "gold": 120 + 30 * lv, "xp": 80 + 25 * lv}


func _song(key: String) -> void:                  # (the menu takes the coins)
	var verses := ["\"...and the Ember's bearer walked where no lamp would go...\"",
		"\"...%d foes fell to the blade, and the realm breathed again...\"" % combat.kills,
		"\"...hail the %s, %d deeds to their name, and more to come!\"" % [society.title(), play.bounties_done]]
	play._say("The bard sings: %s" % verses[randi() % verses.size()])
	var today := "%s#%d" % [key, main.day_n]
	if not society.folk_work.has(today):
		society.folk_work[today] = true
		society.add_renown(3, "a song in the square")


func _whisper(_nm: String) -> void:
	if not society.secret("hands"):
		society.secrets["hands"] = true
		play._say("Beggar: \"Come back after dark. Where the street ends and the lamps don't reach, ask for the Gloam Hands.\"")
		play._banner("A SECRET", "The Gloam Hands - thieves - meet in the dark streets of the towns by night")
		return
	var tips := ["\"The Black Lantern's smugglers meet by the docks of any port, after dark.\"",
		"\"The Fence buys anything at night - but only from those the Hands vouch for.\"",
		"\"The Silent Knives take only the Hands' best. Rise among us first.\"",
		"\"Walk the streets at night with a fat purse and no friends, and you'll meet cutthroats.\"",
		"\"Vampires walk the Hollow Capital by night. Werewolves hunt the Thornreach and Hollowpeak.\"",
		"\"Strike a fallen zombie before it gets up again. They always get up again.\""]
	play._say("Beggar: %s" % tips[randi() % tips.size()])


func _potion(_pc: int) -> void:
	play.potions = mini(play.potion_max, play.potions + 1)
	play._say("A healing draught, corked and warm.   (%d / %d)" % [play.potions, play.potion_max])


func _watch_news(nm: String) -> String:
	var tw: Dictionary = _towns.get(nm, {})
	var g := 0
	var down := 0
	for p in tw.get("people", []):
		if is_instance_valid(p) and p.role == "guard":
			g += 1
			if p.down:
				down += 1
	var gates: int = tw.get("gates", []).size()
	var s := "%d guards on the watch" % g
	if gates > 0:
		s += ", %d gates held" % gates
	if down > 0:
		s += ", %d hurt" % down
	return s + ". By night the dead and the beasts come to the walls; my guards meet them, and you are welcome to help."


# ------------------------------------------------------------------------------------------------ the film
func film_reset() -> void:
	for nm in _towns.keys():
		_depopulate(nm)
	_tick = 0.0


## main.gd's film: set the scene once the place's people are out
func film(f: Dictionary) -> void:
	var nm := ""
	var bd := 1e18
	for k in _towns:
		var d: float = hero.global_position.distance_to(_towns[k]["at"])
		if d < bd:
			bd = d
			nm = k
	if nm == "":
		return
	var tw: Dictionary = _towns[nm]
	match str(f["people"]):
		"look":
			hero.global_position = _node_pos(tw, 0) + Vector2(0, 40)
		"noble":
			for p in tw["people"]:
				if is_instance_valid(p) and p.role in ["lady", "noble"]:
					hero.global_position = p.global_position + Vector2(0, 70)
					break
		"gate":
			if not tw["gates"].is_empty():
				hero.global_position = tw["gates"][0][0] - tw["gates"][0][1] * 2.5 * T
		"raid":
			for p in tw["people"]:
				if is_instance_valid(p) and p.role == "guard" and not p.stand:
					hero.global_position = p.global_position + Vector2(0, 9.0 * T)
					for k in 2:
						var cr = main._spawn_enemy(["ghoul", "zombie"][k], p.global_position + Vector2(3.0 * T + k * 30, -20), int(tw["lv"]))
						tw["foes"].append(cr)
					break
		"talk":
			var role: String = f.get("role", "farmer")
			if role == "thief":
				society.secrets["hands"] = true
			if role in ["thief", "smuggler"]:
				_retime(nm)
			for p in tw["people"]:
				if is_instance_valid(p) and p.role == role:
					hero.global_position = p.global_position + Vector2(0, 40)
					_talk(p)
					break


# ------------------------------------------------------------------------------------------------ one person
class Person extends Node2D:
	var P
	var role := ""
	var place := ""
	var soldier := false
	var stand := false
	var post := Vector2.ZERO
	var face := Vector2.ZERO
	var follow = null
	var side := 1.0
	var g: Dictionary = {}
	var hp := 100.0
	var hp_max := 100.0
	var dmg := 10.0
	var speed := 30.0
	var down := false
	var foe = null
	const Walk = preload("res://walk.gd")
	var _spr: Sprite2D
	var _stand: Texture2D
	var _wf: Array = []
	var _tag: Label
	var _flash := 0.0
	var _down_t := 0.0
	var _node := -1
	var _prev := -1
	var _goal := Vector2.ZERO
	var _wait := 0.0
	var _cd := 0.0
	var _scan := 0.0
	var _t := 0.0
	var _moving := false
	var _h := 56.0

	func make(sheet: Texture2D, r: Array) -> void:
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2(r[0], r[1], r[2], r[3])
		_h = float(r[3])
		var sh := Polygon2D.new()
		var pts := PackedVector2Array()
		var w: float = minf(float(r[2]), 40.0) * 0.36
		for i in 16:
			var a := TAU * i / 16.0
			pts.append(Vector2(cos(a) * w, sin(a) * w * 0.36))
		sh.polygon = pts
		sh.color = Color(0, 0, 0, 0.34)
		add_child(sh)
		_spr = Sprite2D.new()
		_spr.texture = at
		_spr.centered = false
		_spr.position = Vector2(-r[2] * 0.5, -r[3] + 2.0).round()
		add_child(_spr)
		_stand = at                                # Claude, 2026-12-09: walk frames, so townsfolk and guards step
		_wf = Walk.frames(sheet, Rect2i(r[0], r[1], r[2], r[3]), "fb")
		_tag = Label.new()
		_tag.text = str(P.ROLES[role][0]) if P.ROLES.has(role) else ("Royal guard" if role == "royal" else "Guard")
		_tag.add_theme_font_size_override("font_size", 22)
		_tag.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55) if P.ROLES.has(role) else Color(0.75, 0.85, 1.0))
		_tag.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.03))
		_tag.add_theme_constant_override("outline_size", 7)
		_tag.size = Vector2(320, 30)
		_tag.position = Vector2(-160, -_h - 30.0) * 2.0
		_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var holder := Node2D.new()
		holder.scale = Vector2(0.5, 0.5)
		holder.z_as_relative = false
		holder.z_index = 45
		holder.add_child(_tag)
		add_child(holder)
		_tag.visible = false
		_goal = position
		_wait = randf() * 2.0
		_t = randf() * 10.0
		_node = -1

	func _process(delta: float) -> void:
		_t += delta
		_flash = maxf(0.0, _flash - delta * 6.0)
		_spr.modulate = Color(1, 1, 1).lerp(Color(1.0, 0.45, 0.4), _flash)
		var hd: float = global_position.distance_to(P.hero.global_position)
		_tag.visible = hd < 150.0 and not down
		if down:
			_down_t -= delta
			if _down_t <= 0.0:
				down = false
				hp = hp_max
				_spr.rotation = 0.0
				_spr.position = Vector2(-_spr.texture.get_size().x * 0.5, -_h + 2.0).round()
				P.combat.number(global_position + Vector2(0, -_h - 16), "back on their feet", Color(0.7, 0.85, 1.0), false)
			return
		_moving = false
		_cd -= delta
		if soldier:
			_scan -= delta
			if foe == null and _scan <= 0.0:
				_scan = 0.4
				var e = P.monster_near(global_position, P.SIGHT * P.T)
				if e != null:
					foe = e
					if e.foe == null and e.hero.global_position.distance_to(e.global_position) > P.SIGHT * P.T * 0.8:
						e.foe = self
					e.engage()
					P.shout(self)
			if foe != null:
				if not is_instance_valid(foe) or foe.dead or global_position.distance_to(_home()) > 16.0 * P.T:
					_let_go()
				else:
					_fight(delta)
					_pose()
					return
		elif P.ROLES.has(role):                       # the townsfolk keep clear of a monster close by
			var m = P.monster_near(global_position, 4.0 * P.T)
			if m != null:
				var away: Vector2 = (global_position - m.global_position).normalized()
				_step(away * speed * 2.2 * delta)
				_spr.flip_h = away.x < 0.0
				_pose()
				return
		if follow != null:
			if not is_instance_valid(follow):
				follow = null
			else:
				var to: Vector2 = follow.global_position + Vector2(side * 26.0, 6.0) - global_position
				if to.length() > 6.0:
					_step(to.normalized() * minf(to.length() * 4.0, speed * 1.4) * delta)
					_spr.flip_h = to.x < 0.0
				else:
					_spr.flip_h = side > 0.0
				_pose()
				return
		if stand:
			var tp := post - global_position
			if tp.length() > 4.0:
				_step(tp.normalized() * speed * delta)
				_spr.flip_h = tp.x < 0.0
			elif face != Vector2.ZERO:
				_spr.flip_h = face.x < 0.0
			elif hd < 90.0:
				_spr.flip_h = P.hero.global_position.x < global_position.x
			_pose()
			return
		_walk(delta)
		_pose()

	func _home() -> Vector2:
		if stand:
			return post
		var nodes: Array = g.get("nodes", [])
		return nodes[_node] if _node >= 0 and _node < nodes.size() else post

	func _walk(delta: float) -> void:
		if _wait > 0.0:
			_wait -= delta
			return
		var to := _goal - global_position
		if to.length() < 4.0:
			_next()
			return
		_step(to.normalized() * speed * delta)
		_spr.flip_h = to.x < 0.0

	func _next() -> void:
		var nodes: Array = g.get("nodes", [])
		if nodes.is_empty():
			_goal = post + Vector2(randf_range(-80, 80), randf_range(-60, 60))
			_wait = randf_range(1.0, 4.0)
			return
		if _node < 0:                                 # first step: the nearest point of the streets
			var bd := 1e18
			for i in nodes.size():
				var d: float = nodes[i].distance_squared_to(global_position)
				if d < bd:
					bd = d
					_node = i
			_goal = nodes[_node]
			return
		var nb: Array = g["adj"][_node].duplicate()
		if nb.size() > 1:
			nb.erase(_prev)
		var nx: int = nb[randi() % nb.size()] if not nb.is_empty() else _node
		_prev = _node
		_node = nx
		_goal = nodes[nx]
		if randf() < (0.22 if soldier else 0.4):
			_wait = randf_range(1.0, 3.0) if soldier else randf_range(2.0, 6.0)

	func _fight(delta: float) -> void:
		var to: Vector2 = foe.global_position - global_position
		var reach: float = 30.0 + float(foe.radius)
		_spr.flip_h = to.x < 0.0
		if to.length() > reach:
			_step(to.normalized() * speed * 1.7 * delta)
		elif _cd <= 0.0:
			_cd = 1.1
			var dir := to.normalized()
			P.combat.slash(global_position + Vector2(0, -26), dir, 10.0, 44.0, 110.0, Color(0.8, 0.88, 1.0, 0.85), 0.18)
			foe.take_hit(dmg, dir, 70.0, true, 0.04)

	func _let_go() -> void:
		if foe != null and is_instance_valid(foe) and foe.foe == self:
			foe.foe = null
		foe = null

	## a monster's blow (critter.gd)
	func take_blow(amount: float, _from: Vector2, _by) -> void:
		if down:
			return
		hp -= amount
		_flash = 1.0
		P.combat.number(global_position + Vector2(0, -_h - 8), str(int(amount)), Color(0.65, 0.8, 1.0), false)
		if hp <= 0.0:
			down = true
			_down_t = 30.0
			_spr.rotation = deg_to_rad(80.0)
			_spr.position = Vector2(_h * 0.5, -_spr.texture.get_size().x * 0.5)
			P.combat.number(global_position + Vector2(0, -_h - 24), "%s falls!" % ("A guard" if role == "guard" else _tag.text), Color(1.0, 0.6, 0.5), false)
			_let_go()

	func _step(v: Vector2) -> void:
		_moving = v.length() > 0.01
		var nxt := global_position + v
		var w = P.world
		if not w.is_blocked(nxt):
			global_position = nxt
		elif not w.is_blocked(global_position + Vector2(v.x, 0)):
			global_position += Vector2(v.x, 0)
		elif not w.is_blocked(global_position + Vector2(0, v.y)):
			global_position += Vector2(0, v.y)

	func _pose() -> void:
		var oy := -_h + 2.0
		var tex: Texture2D = _stand                # Claude, 2026-12-09: stepping feet instead of a hop
		if _moving and not down and _wf.size() >= 4:
			tex = _wf[int(_t * clampf(speed / 6.0, 4.0, 9.0)) % 4]
		if _spr.texture != tex:
			_spr.texture = tex
		_spr.position = Vector2(-_spr.texture.get_size().x * 0.5, oy).round()
