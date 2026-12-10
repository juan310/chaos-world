extends Node
## Claude, 2026-12-10: pets (Sir: "more new pets"). One small creature walks with you everywhere - the open world, rooms,
## dungeons, the streets of Solmere - and each helps in its own way:
##   * every pet has a GIFT that is always on while it is out (a little more damage, gold, experience, less harm ...)
##     and most have a TRICK it does by itself (the pup nips the foe you fight, the fox's nip burns, the piglet digs
##     up herbs, the monkey shakes extra coins out of the fallen, the drake spits fire, the moth lights the dark);
##   * a pet's BOND grows with every foe that falls while it is out (five steps); each step makes its gift a
##     seventh stronger. A treat (the Menagerie sells them) is worth ten foes;
##   * pets are bought at the Menagerie in Solmere, given by the city's people for work done, or earned from its
##     factions. You keep every pet you have; one is out at a time (the Pets menu: the Menagerie's keeper, or the
##     Party menu).
## The pictures are SightForge's (assets/city.png). Nothing here touches the fight's rules: a pet cannot be hurt and
## never blocks the way.

const BOND_AT := [0, 15, 45, 100, 200]        # foes felled with the pet out, for each step of the bond
const BOND_WORDS := ["New friend", "Warming to you", "Fond", "Devoted", "Inseparable"]
## id -> [name, picture, price at the Menagerie (0: not sold), the gift in words, gift {key: amount}, the trick in words]
const PETS := {
	"pup": ["Biscuit the pup", "p_pup", 120, "+4% damage", {"dmg": 0.04}, "nips the foe you are fighting"],
	"suncat": ["Saffron the sun cat", "p_suncat", 180, "+4% critical chance", {"crit": 0.04}, ""],
	"hare": ["Thistle the hare", "p_hare", 90, "+5% experience", {"xp": 0.05}, ""],
	"piglet": ["Truffle the piglet", "p_piglet", 150, "one more potion on your belt", {"pot": 1}, "digs up a herb now and then in the wild"],
	"tortoise": ["Old Moss the tortoise", "p_tortoise", 200, "5% less harm", {"harm": 0.05}, ""],
	"ferret": ["Nib the ferret", "p_ferret", 220, "+10% gold", {"gold": 0.10}, ""],
	"songbird": ["Lark the songbird", "p_songbird", 160, "the Ember fills by itself, slowly", {"ember": 0.6}, ""],
	"crab": ["Pinch the harbour crab", "p_crab", 110, "4% less harm", {"harm": 0.04}, "pinches the foe you are fighting"],
	"monkey": ["Fig the monkey", "p_monkey", 260, "+6% gold", {"gold": 0.06}, "shakes extra coins out of one foe in six"],
	"moth": ["Glim the lantern moth", "p_moth", 240, "+6% experience by night", {"xp_night": 0.06}, "lights the dark around you"],
	"golem": ["Pebble the clay golem", "p_golem", 300, "carries 15 more weight for you", {"carry": 15.0}, ""],
	"emberfox": ["Ember the fox", "p_emberfox", 0, "+5% damage", {"dmg": 0.05}, "its nip sets the foe alight"],
	"owl": ["Quill the owl", "p_owl", 0, "+8% experience", {"xp": 0.08}, ""],
	"drake": ["Sol the sun drake", "p_drake", 0, "+6% damage, 4% less harm", {"dmg": 0.06, "harm": 0.04}, "spits fire at a foe near you"],
}
const ORDER := ["pup", "hare", "crab", "piglet", "songbird", "suncat", "tortoise", "ferret", "moth", "monkey", "golem",
	"emberfox", "owl", "drake"]
const TREAT_COST := 25

var main
var play
var combat
var hero
var owned := {}                        # id -> foes felled while it was out (its bond)
var out := ""                          # the pet walking with you
var atlas: Texture2D                   # assets/city.png
var rects := {}                        # picture -> [x, y, w, h]
var _spr: Sprite2D
var _trick_t := 4.0
var _dig_t := 70.0
var _bob := 0.0
var _shown := ""


func setup(m) -> void:
	main = m
	play = m.play
	combat = m.combat
	hero = m.hero
	if combat != null:
		combat.killed.connect(_on_killed)


# ------------------------------------------------------------------------------------------------ what a pet gives
func bond(id: String) -> int:
	var n: int = int(owned.get(id, 0))
	var b := 0
	for i in BOND_AT.size():
		if n >= BOND_AT[i]:
			b = i
	return b


## the gift of the pet that is out, grown by its bond: {dmg, crit, xp, harm, gold, pot, ember, carry}
func perks() -> Dictionary:
	var p := {"dmg": 0.0, "crit": 0.0, "xp": 0.0, "harm": 0.0, "gold": 0.0, "pot": 0, "ember": 0.0, "carry": 0.0}
	if out == "" or not PETS.has(out):
		return p
	var grow := 1.0 + 0.15 * bond(out)
	var g: Dictionary = PETS[out][4]
	for k in g:
		if k == "pot":
			p["pot"] = int(g[k])
		elif k == "xp_night":
			if main != null and main.is_night():
				p["xp"] += float(g[k]) * grow
		else:
			p[k] += float(g[k]) * grow
	return p


func gift_words(id: String) -> String:
	var P: Array = PETS[id]
	var s := str(P[3])
	if str(P[5]) != "":
		s += "; " + str(P[5])
	return s


func has(id: String) -> bool:
	return owned.has(id)


func give(id: String, how := "") -> void:
	if not PETS.has(id) or owned.has(id):
		return
	owned[id] = 0
	if out == "":
		out = id
	_refresh()
	if play != null:
		play._banner(str(PETS[id][0]).to_upper(), how if how != "" else "a new pet: " + gift_words(id))
		play.tutor.tip("pet")
		play.save_game()


func send_out(id: String) -> void:
	out = id if owned.has(id) else ""
	_refresh()
	if play != null:
		play._say(("%s walks with you: %s." % [PETS[out][0], gift_words(out)]) if out != "" else "Your pets rest at home.")
		play.save_game()


func _refresh() -> void:
	if main != null and main.society != null:
		main.society.apply_perks()


func treat() -> void:
	if out == "":
		return
	owned[out] = int(owned[out]) + 10
	combat.bloom(_spr.global_position if _spr != null else hero.global_position, 26.0, Color(1.0, 0.7, 0.8), 0.5)
	play._say("%s wolfs the treat down. (%s)" % [str(PETS[out][0]).get_slice(" ", 0), BOND_WORDS[bond(out)]])
	_refresh()


func _on_killed(e) -> void:
	if out == "":
		return
	var b0 := bond(out)
	owned[out] = int(owned[out]) + 1
	if bond(out) != b0:
		play._banner(str(PETS[out][0]).to_upper(), "your bond grows: %s (its gift is stronger)" % BOND_WORDS[bond(out)])
		_refresh()
	if out == "monkey" and randi() % 6 == 0 and e is Node2D:
		play.spill(e.global_position, 4 + 2 * int(combat.level), false)
		combat.number(e.global_position + Vector2(0, -50), "Fig finds coins!", Color(1.0, 0.85, 0.35), false)


# ------------------------------------------------------------------------------------------------ the pet itself
func _process(delta: float) -> void:
	if hero == null or atlas == null:
		return
	if out != _shown:
		_show()
	if _spr == null:
		return
	var par: Node = hero.get_parent()
	if par != null and _spr.get_parent() != par:      # the pet goes where the party goes: rooms, dungeons, the city
		if _spr.get_parent() != null:
			_spr.get_parent().remove_child(_spr)
		par.add_child(_spr)
		_spr.global_position = hero.global_position + Vector2(-30, 8)
	var want: Vector2 = hero.global_position + Vector2(-46.0 if not hero_faces_left() else 46.0, 24.0)   # Claude, 2026-12-10: in front of the companions, not behind them
	var d: Vector2 = want - _spr.global_position
	var far := d.length()
	if far > 420.0:
		_spr.global_position = want
	elif far > 6.0:
		var sp := clampf(far * 3.2, 60.0, 330.0)
		_spr.global_position += d.normalized() * minf(far, sp * delta)
		_spr.flip_h = d.x < 0.0
		_bob += delta * (9.0 + sp * 0.03)
	else:
		_bob = 0.0
	_spr.offset.y = -float(_spr.texture.get_height()) - absf(sin(_bob)) * (5.0 if out in ["songbird", "owl", "moth"] else 3.0) \
		- (16.0 if out in ["songbird", "owl", "moth"] else 0.0)
	_ember(delta)
	_tricks(delta)


func hero_faces_left() -> bool:
	return hero.velocity.x < -5.0


func _show() -> void:
	_shown = out
	if _spr != null:
		_spr.queue_free()
		_spr = null
	if out == "" or not rects.has(str(PETS[out][1])):
		return
	var r: Array = rects[str(PETS[out][1])]
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = Rect2(r[0], r[1], r[2], r[3])
	_spr = Sprite2D.new()
	_spr.texture = at
	_spr.centered = false
	_spr.offset = Vector2(-float(r[2]) * 0.5, -float(r[3]))
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## the lantern moth's glow, for the world's light at night (main.gd): [where, radius px, colour, strength] or []
func glow() -> Array:
	if out != "moth" or _spr == null or not is_instance_valid(_spr):
		return []
	return [_spr.global_position + Vector2(0, -26), 150.0, Color(1.0, 0.9, 0.6), 0.8]


func _ember(delta: float) -> void:
	var p := perks()
	if float(p["ember"]) > 0.0 and combat != null:
		combat.ember = minf(100.0, combat.ember + float(p["ember"]) * delta)


## what the pet does by itself
func _tricks(delta: float) -> void:
	if combat == null or main == null:
		return
	_trick_t -= delta
	if out in ["pup", "crab", "emberfox", "drake"] and _trick_t <= 0.0:
		var foe = _foe_near(150.0 if out == "drake" else 110.0)
		if foe == null:
			_trick_t = 0.6
		else:
			_trick_t = 4.5 if out == "drake" else 3.0
			var from: Vector2 = _spr.global_position + Vector2(0, -10)
			var dir: Vector2 = (foe.global_position - from).normalized()
			if out == "drake":
				combat.bolt(from, dir, 420.0, 0.0, true, Color(1.0, 0.6, 0.2), {"mult": 0.35 + 0.05 * bond(out), "ally": true, "quiet": true, "burn": 0.2})
			else:
				_spr.global_position = foe.global_position - dir * 18.0
				var o := {"mult": 0.14 + 0.03 * bond(out), "ally": true, "quiet": true}
				if out == "emberfox":
					o["burn"] = 0.12
				combat.hit_arc(_spr.global_position, dir, 34.0, 140.0, o)
	if out == "piglet" and not main.indoors():
		_dig_t -= delta
		if _dig_t <= 0.0:
			_dig_t = randf_range(70.0, 110.0)
			if play.forage != null:
				play.forage.mats["herb"] = int(play.forage.mats.get("herb", 0)) + 1
				combat.number(_spr.global_position + Vector2(0, -34), "+1 herb", Color(0.6, 1.0, 0.5), false)


func _foe_near(r: float):
	var best = null
	var bd := r
	for e in combat.enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		if not (e.state in ["chase", "tell", "attack", "stun", "hurt"]):
			continue
		var d: float = e.global_position.distance_to(hero.global_position)
		if d < bd:
			bd = d
			best = e
	return best


# ------------------------------------------------------------------------------------------------ menus
## your pets: who is out, their gifts and bonds (the Party menu, and the Menagerie's keeper)
func menu(back := Callable()) -> void:
	var opts: Array = []
	if owned.is_empty():
		opts.append(["You have no pet yet. The Menagerie in Solmere sells them;", 0, false, "none", null, null, Color(1.0, 0.92, 0.75)])
		opts.append(["some of the city's people give one for work done.", 0, false, "none", null, null, Color(1.0, 0.92, 0.75)])
	for id in ORDER:
		if not owned.has(id):
			continue
		var mark := "  (walking with you)" if id == out else ""
		opts.append(["%s%s  -  %s  -  %s" % [PETS[id][0], mark, gift_words(id), BOND_WORDS[bond(id)]], 0, id != out, "call",
			func(): send_out(id)])
	if out != "":
		opts.append(["Leave your pet at home", 0, true, "call", func(): send_out("")])
	opts.append(["Back" if back.is_valid() else "Close", 0, true, "call" if back.is_valid() else "leave", back if back.is_valid() else null])
	play._open("Your pets  (%d of %d)" % [owned.size(), PETS.size()], opts)


## the Menagerie's counter: pets for sale, treats, your own
func shop(price_mult: float) -> void:
	var opts: Array = []
	for id in ORDER:
		var cost := int(round(int(PETS[id][2]) * price_mult))
		if cost <= 0 or owned.has(id):
			continue
		opts.append(["%s  -  %s" % [PETS[id][0], gift_words(id)], cost, true, "call", func(): give(id)])
	if out != "":
		opts.append(["A treat for %s  (worth ten foes of bond)" % str(PETS[out][0]).get_slice(" ", 0), TREAT_COST, true, "call",
			func(): treat(); shop(price_mult)])
	opts.append(["Your pets ...", 0, true, "call", func(): menu(func(): shop(price_mult))])
	opts.append(["Leave", 0, true, "leave", null])
	play._open("The Menagerie", opts)


func journal_line() -> String:
	if owned.is_empty():
		return ""
	return "Pets: %d of %d%s" % [owned.size(), PETS.size(), ("   -   %s is with you (%s)" % [PETS[out][0], BOND_WORDS[bond(out)]]) if out != "" else ""]


func save_state() -> Dictionary:
	return {"owned": owned, "out": out}


func load_state(d) -> void:
	owned = {}
	out = ""
	if not (d is Dictionary):                        # a new game, or a save from before the pets
		return
	var o: Dictionary = d.get("owned", {}) if d.get("owned", {}) is Dictionary else {}
	for k in o:
		if PETS.has(str(k)):
			owned[str(k)] = int(o[k])
	out = str(d.get("out", ""))
	if not owned.has(out):
		out = ""
