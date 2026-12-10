extends RefCounted
## Claude, 2026-12-10: sockets and gems.
##   * a piece of gear has sockets by its rarity: Magic 0-1, Rare 1, Epic 1-2, Legendary 2 (a Common piece has none).
##     Gear from before this has them too: the count comes from the piece itself, the same every time
##   * gems fall from elites, chiefs and bosses (and, rarely, anything). Seven kinds, one for each power; three grades:
##     Chipped, Clear, Flawless
##   * at camp's anvil (Y): SET a gem in a worn piece, PRISE the gems back out (1 ore each, nothing is lost), and FUSE
##     three of a kind into one of the next grade
## Owned by play.gd (play.gems). loot.gd adds a piece's gems to its powers (total, describe); forage.gd's anvil has
## the menus. Saved as "gems"; a piece keeps its own gems in it["gems"] = [[kind, grade], ...].

const KINDS := ["dmg", "critx", "crit", "hp", "harm", "ember", "gold"]
const NAME := {"dmg": "Cinder Ruby", "critx": "Gloam Amethyst", "crit": "Lantern Topaz", "hp": "Hearth Garnet",
	"harm": "Warden's Jet", "ember": "Ash Opal", "gold": "Fool's Citrine"}
const COL := {"dmg": Color(1.0, 0.35, 0.3), "critx": Color(0.75, 0.45, 1.0), "crit": Color(1.0, 0.85, 0.35),
	"hp": Color(0.95, 0.45, 0.5), "harm": Color(0.6, 0.65, 0.75), "ember": Color(1.0, 0.7, 0.45), "gold": Color(0.95, 0.95, 0.4)}
const GRADE := ["Chipped", "Clear", "Flawless"]
const POWER := {"dmg": [0.03, 0.06, 0.10], "critx": [0.06, 0.12, 0.20], "crit": [0.008, 0.015, 0.025], "hp": [12.0, 28.0, 50.0],
	"harm": [0.012, 0.022, 0.035], "ember": [0.03, 0.06, 0.10], "gold": [0.05, 0.10, 0.18]}

var play
var combat
var have := {}                         # "kind:grade" -> how many lie loose in the pouch
var found := 0


func setup(p) -> void:
	play = p
	combat = p.combat


func save_state() -> Dictionary:
	return {"have": have, "found": found}


func load_state(d) -> void:
	have.clear()
	if typeof(d) != TYPE_DICTIONARY:
		return
	found = int(d.get("found", 0))
	var h = d.get("have", {})
	if typeof(h) == TYPE_DICTIONARY:
		for k in h:
			if int(h[k]) > 0 and _ok(str(k)):
				have[str(k)] = int(h[k])


func _ok(key: String) -> bool:
	var b := key.split(":")
	return b.size() == 2 and b[0] in KINDS and int(b[1]) >= 0 and int(b[1]) <= 2


static func key_of(kind: String, grade: int) -> String:
	return "%s:%d" % [kind, grade]


func title(kind: String, grade: int) -> String:
	return "%s %s" % [GRADE[clampi(grade, 0, 2)], NAME[kind]]


func words(kind: String, grade: int) -> String:
	var v := float(POWER[kind][clampi(grade, 0, 2)])
	match kind:
		"dmg": return "+%d%% damage" % int(round(v * 100.0))
		"hp": return "+%d health" % int(v)
		"crit": return "+%.1f%% crit" % (v * 100.0)
		"critx": return "+%d%% crit dmg" % int(round(v * 100.0))
		"harm": return "-%.1f%% harm" % (v * 100.0)
		"ember": return "+%d%% Ember" % int(round(v * 100.0))
		"gold": return "+%d%% gold" % int(round(v * 100.0))
	return ""


func count() -> int:
	var n := 0
	for k in have:
		n += int(have[k])
	return n


# ------------------------------------------------------------------------------------------------ sockets
## how many sockets a piece has: by its rarity, and (where rarity leaves a choice) by the piece itself
func sockets(it: Dictionary) -> int:
	if it.has("sock"):
		return int(it["sock"])
	var r := int(it.get("r", 0))
	var h := absi(hash(str(it.get("name", "")) + str(int(it.get("lv", 1))) + str(int(it.get("value", 0)))))
	var n := 0
	match r:
		1: n = h % 2
		2: n = 1
		3: n = 1 + h % 2
		4: n = 2
	it["sock"] = n
	return n


func set_in(it: Dictionary) -> Array:
	var g = it.get("gems", [])
	return g if typeof(g) == TYPE_ARRAY else []


func free_sockets(it: Dictionary) -> int:
	return maxi(0, sockets(it) - set_in(it).size())


## what a piece's gems add to one power (loot.total asks)
func bonus(it: Dictionary, key: String) -> float:
	var v := 0.0
	for g in set_in(it):
		if str(g[0]) == key:
			v += float(POWER[key][clampi(int(g[1]), 0, 2)])
	return v


## the piece's sockets in words, for its line in the bag: "  [Clear Cinder Ruby +6% damage] [empty]"
func describe(it: Dictionary) -> String:
	var n := sockets(it)
	if n <= 0:
		return ""
	var bits: Array = []
	for g in set_in(it):
		bits.append("[%s %s]" % [title(str(g[0]), int(g[1])), words(str(g[0]), int(g[1]))])
	for i in free_sockets(it):
		bits.append("[empty socket]")
	return "  " + " ".join(bits)


## the same, short, for the piece's one line in the bag: "  {Ruby +3%, 1 free}"
func short(it: Dictionary) -> String:
	var n := sockets(it)
	if n <= 0:
		return ""
	var bits: Array = []
	for g in set_in(it):
		var w := words(str(g[0]), int(g[1]))
		bits.append("%s %s" % [str(NAME[str(g[0])]).get_slice(" ", str(NAME[str(g[0])]).get_slice_count(" ") - 1), w.get_slice(" ", 0)])
	var free := free_sockets(it)
	if bits.is_empty():
		return "  {%d socket%s}" % [n, "" if n == 1 else "s"]
	if free > 0:
		bits.append("%d free" % free)
	return "  {" + ", ".join(bits) + "}"


# ------------------------------------------------------------------------------------------------ finding them
func add(kind: String, grade: int, n := 1) -> void:
	var k := key_of(kind, grade)
	have[k] = int(have.get(k, 0)) + n
	if int(have[k]) <= 0:
		have.erase(k)


func _grade_for(lv: int) -> int:
	var roll := randf()
	if lv < 8:
		return 0
	if lv < 18:
		return 1 if roll < 0.25 else 0
	return 2 if roll < 0.15 else (1 if roll < 0.75 else 0)


## a foe falls: bosses and chiefs always carry one, elites one time in four, the rest one in fifty
func on_kill(e) -> void:
	var chief: bool = e.get("boss") == true or e.has_meta("chief")
	var chance := 1.0 if chief else (0.25 if e.get("elite") == true else 0.02)
	if randf() >= chance:
		return
	give(KINDS[randi() % KINDS.size()], _grade_for(int(e.get("level"))), e.global_position)


func give(kind: String, grade: int, at: Vector2) -> void:
	add(kind, grade)
	found += 1
	if combat != null:
		combat.number(at + Vector2(randf_range(-10, 10), -52), "+ %s" % title(kind, grade), COL[kind], grade >= 1)
		combat.burst(at + Vector2(0, -10), COL[kind], 8 + 4 * grade, 12.0, true)
		combat.sfx("coin", 1.5)
	if found == 1 or grade >= 2:
		play._say("A gem: %s (%s). Set it in a socket at camp's anvil (Y)." % [title(kind, grade), words(kind, grade)])


# ------------------------------------------------------------------------------------------------ the anvil's work
func set_gem(it: Dictionary, kind: String, grade: int) -> bool:
	var k := key_of(kind, grade)
	if free_sockets(it) <= 0 or int(have.get(k, 0)) <= 0:
		return false
	add(kind, grade, -1)
	var g := set_in(it).duplicate()
	g.append([kind, grade])
	it["gems"] = g
	play.loot.apply()
	return true


## the gems come back out whole; false if the piece holds none or there is not the ore (1 each)
func prise(it: Dictionary) -> bool:
	var g := set_in(it)
	if g.is_empty() or int(play.forage.mats["ore"]) < g.size():
		return false
	play.forage.mats["ore"] -= g.size()
	for x in g:
		add(str(x[0]), int(x[1]))
	it["gems"] = []
	play.loot.apply()
	return true


## a piece leaves your hands (sold, dropped, broken down): its gems stay with you, loose again
func reclaim(it: Dictionary) -> int:
	var g := set_in(it)
	for x in g:
		add(str(x[0]), int(x[1]))
	it["gems"] = []
	return g.size()


func can_fuse(kind: String, grade: int) -> bool:
	return grade < 2 and int(have.get(key_of(kind, grade), 0)) >= 3


func fuse(kind: String, grade: int) -> bool:
	if not can_fuse(kind, grade):
		return false
	add(kind, grade, -3)
	add(kind, grade + 1)
	return true


## after a save is read: whole numbers where they belong
func fix(it: Dictionary) -> void:
	if it.has("sock"):
		it["sock"] = int(it["sock"])
	if it.has("gems"):
		var out: Array = []
		if typeof(it["gems"]) == TYPE_ARRAY:
			for g in it["gems"]:
				if typeof(g) == TYPE_ARRAY and g.size() == 2 and str(g[0]) in KINDS:
					out.append([str(g[0]), clampi(int(g[1]), 0, 2)])
		it["gems"] = out


# ------------------------------------------------------------------------------------------------ menus
func _sorted() -> Array:
	var keys: Array = have.keys()
	keys.sort()
	return keys


func _fx(say: String) -> void:
	play._say(say)
	if combat != null:
		combat.sfx("parry", 1.3)
	play.save_game()


## the gems' own page at the anvil
func menu() -> void:
	var L = play.loot
	var opts: Array = []
	for s in L.SLOTS:
		var it: Dictionary = L.worn[s]
		if it.is_empty():
			continue
		var n := sockets(it)
		opts.append([str(it["name"]) + (describe(it) if n > 0 else "   (no sockets)"), 0, false, "none", null, null, L.colour(it)])
		if free_sockets(it) > 0:
			opts.append(["    Set a gem in it   (%d free)" % free_sockets(it), 0, count() > 0, "call", pick_menu.bind(it)])
		if not set_in(it).is_empty():
			var cost := set_in(it).size()
			var out := func():
				if prise(it):
					_fx("The gems are out of %s." % it["name"])
				menu.call_deferred()
			opts.append(["    Prise its gems out   (%d ore)   they come back whole" % cost, 0, int(play.forage.mats["ore"]) >= cost, "call", out])
	var any := false
	for k in _sorted():
		var b: PackedStringArray = str(k).split(":")
		var kind := b[0]
		var grade := int(b[1])
		if can_fuse(kind, grade):
			any = true
			var act := func():
				if fuse(kind, grade):
					_fx("Three become one: %s (%s)." % [title(kind, grade + 1), words(kind, grade + 1)])
				menu.call_deferred()
			opts.append(["Fuse 3 %s into 1 %s   (you hold %d)" % [title(kind, grade), title(kind, grade + 1), int(have[k])], 0, true, "call", act,
				null, COL[kind]])
	if not any:
		opts.append(["Fuse: three gems of one kind and grade make one of the next grade", 0, false, "none", null])
	opts.append(["Back to the anvil", 0, true, "call", play.forage.anvil_menu])
	play._open("Gems      loose in your pouch: %d      ore %d" % [count(), int(play.forage.mats["ore"])], opts)


func pick_menu(it: Dictionary) -> void:
	var opts: Array = []
	for k in _sorted():
		var b: PackedStringArray = str(k).split(":")
		var kind := b[0]
		var grade := int(b[1])
		var act := func():
			if set_gem(it, kind, grade):
				_fx("%s is set in %s." % [title(kind, grade), it["name"]])
			menu.call_deferred()
		opts.append(["%s   %s   x%d" % [title(kind, grade), words(kind, grade), int(have[k])], 0, true, "call", act, null, COL[kind]])
	if opts.is_empty():
		opts.append(["You hold no gems. Elites, chiefs and bosses carry them.", 0, false, "none", null])
	opts.append(["Back", 0, true, "call", menu])
	play._open("Set a gem in %s" % it["name"], opts)
