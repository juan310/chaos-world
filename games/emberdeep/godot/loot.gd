extends RefCounted
## Claude, 2026-12-07: loot to carry and wear, and the market that buys and sells it.
##   * foes drop gear now and then (elites often, chiefs and bosses always): a weapon, an armour or a charm, in five
##     rarities - Common, Magic, Rare, Epic and Legendary (the named uniques). It goes straight into the bag (40 places)
##     with a beam of its colour where it fell
##   * each piece has its main power (a weapon: damage, an armour: health, a charm: critical chance) and one more
##     power for each step of rarity (critical damage, less harm, Ember, gold found...)
##   * the bag (I, or Bag on a phone): wear a piece, or drop it. The market (walk up to a stall in any town) buys what
##     you carry and sells gear of its region's level, new stock every ten minutes
## Owned by play.gd (play.loot); its menus go through play's menu (the "call" action runs a Callable).

const RARITY := ["Common", "Magic", "Rare", "Epic", "Legendary"]
const RCOL := [Color(0.9, 0.88, 0.84), Color(0.45, 0.68, 1.0), Color(1.0, 0.85, 0.3), Color(0.82, 0.45, 1.0), Color(1.0, 0.55, 0.15)]
const RMULT := [1.0, 1.3, 1.65, 2.1, 2.7]
const BAG_MAX := 40                   # Claude, 2026-12-09: places in the bag (8 x 5); what you can carry is by WEIGHT
## Claude, 2026-12-09: every piece weighs something; the bag holds CARRY_BASE, +10 for each point of Pack, +1 for each
## point of Might. Worn pieces weigh nothing. A piece too heavy to pick up is sold on the spot, as a full bag did.
const CARRY_BASE := 60.0
const WEIGHT := {"weapon": 4.0, "armour": 6.0, "charm": 1.0}
const HEAVY := {"mace": 2.0, "glaive": 2.0, "axe": 1.0, "warpick": 1.0, "plate": 3.0, "cuirass": 2.0, "hauberk": 1.0}
const SLOTS := ["weapon", "helmet", "armour", "arms", "waist", "legs", "charm","cloak"]
const LIGHT := ["helmet","arms","waist","legs"]
const DRAW := ["weapon","armour","charm","weapon","armour","charm","helmet","arms","waist","legs"]
const MAIN := {"cloak":"hp","weapon": "dmg", "armour": "hp", "helmet":"hp", "arms":"hp", "legs":"hp", "waist":"hp", "charm": "crit"}
const EXTRA := ["critx", "harm", "ember", "gold", "dmg", "crit", "hp"]
const WORD := {"dmg": "Cruel", "crit": "Keen", "critx": "Brutal", "hp": "Stout", "harm": "Warded", "ember": "Kindled", "gold": "Lucky"}
const OF := ["of the Deep", "of Ash", "of the Gloam", "of Embers", "of the Hollow King", "of the Last Bell", "of Cinders"]
const BASES := {"weapon": ["Sword", "Axe", "Mace", "Glaive", "Falchion", "Warpick"],
	"helmet":["Helm","Coif"], "arms":["Bracers","Gauntlets"], "legs":["Greaves","Sabatons"], "waist":["Girdle","Sash"],
	"armour": ["Hauberk", "Brigandine", "Cuirass", "Mail", "Plate"], "charm": ["Amulet", "Ring", "Talisman", "Locket", "Sigil"]}
## the named ones: their powers at level 10, grown with the level they drop at
const UNIQUES := [
	{"slot": "weapon", "name": "Ashbringer", "aff": {"dmg": 0.30, "critx": 0.40, "ember": 0.10}},
	{"slot": "weapon", "name": "Gloamcleaver", "aff": {"dmg": 0.26, "crit": 0.06, "hp": 30.0}},
	{"slot": "armour", "name": "The Warden's Shroud", "aff": {"hp": 80.0, "harm": 0.12, "ember": 0.08}},
	{"slot": "armour", "name": "Cinderplate", "aff": {"hp": 95.0, "harm": 0.08, "dmg": 0.08}},
	{"slot": "charm", "name": "Sunshard", "aff": {"crit": 0.08, "critx": 0.35, "dmg": 0.10}},
	{"slot": "charm", "name": "Rat King's Signet", "aff": {"gold": 0.40, "crit": 0.04, "hp": 25.0}},
]
## chances of each rarity by where the piece comes from (Common .. Legendary)
const ODDS := {"foe": [70, 24, 5, 1, 0], "elite": [25, 42, 24, 8, 1], "boss": [0, 15, 45, 30, 10], "chest": [40, 35, 18, 6, 1],
	"big": [0, 10, 45, 35, 10], "market": [0, 55, 35, 10, 0], "rift": [10, 40, 35, 13, 2]}

var play
var combat
var bag: Array = []
var worn := {"weapon": {}, "armour": {}, "charm": {}, "arms":{}, "legs":{}, "waist":{}, "helmet":{}, "cloak":{}}
var found := 0
var _hp_given := 0.0                  # health the worn gear has added to combat.hp_max
var _stock := {}                      # market name -> [ticket, items]
var _pick := {}                       # the item a menu is about


const Sets = preload("res://boss_sets.gd")
const SILK_CHANCE := Sets.CHANCE
const SILK = Sets.DATA["widow"]["items"]
# Retain the original save key for the shared overflow cache.
var silk_cache := []

func set_count(id: String) -> int:
	var n := 0
	for slot in SILK:
		if worn[slot].get("set_id") == id: n+=1
	return n

func silk_count() -> int:
	return set_count("widow")

func silk_piece(slot: String, lv: int) -> Dictionary:
	return Sets.piece("widow",slot,lv)

func roll_silk(lv: int) -> Dictionary:
	return roll_set("widow",lv)

func roll_hunt(id: String, lv: int) -> Dictionary:
	var item := roll_set(id,lv)
	# A third of the remaining 60% gives a relic. Never award both.
	if item.is_empty() and Sets.RELICS.has(id) and randf()<1.0/3.0:
		return Sets.weapon(id,lv)
	return item

func roll_set(id: String, lv: int) -> Dictionary:
	if not Sets.DATA.has(id) or randf() >= Sets.CHANCE: return {}
	var missing := SILK.keys()
	var owned := worn.values()+bag+silk_cache
	if play != null and play.main != null and play.main.get("base") != null:
		owned.append_array(play.main.base.stash)
	for it in owned:
		if it.get("set_id")==id: missing.erase(it["slot"])
	return Sets.piece(id,(SILK.keys() if missing.is_empty() else missing).pick_random(),lv)

func claim_silk() -> bool:
	if silk_cache.is_empty(): return false
	if not fits(silk_cache[0]):
		play._say("Free a bag slot and enough carry weight first.")
		return false
	bag.append(silk_cache.pop_front())
	return true

func take_off(it: Dictionary) -> bool:
	if it.is_empty() or not is_same(worn[it["slot"]],it): return false
	if not fits(it):
		play._say("No room in the bag for this piece.")
		return false
	worn[it["slot"]]={}
	bag.append(it)
	apply()
	return true

func _remove_bag(it: Dictionary) -> void:
	for i in bag.size():
		if is_same(bag[i],it):
			bag.remove_at(i)
			return

func setup(p) -> void:
	play = p
	combat = p.combat


# ------------------------------------------------------------------------------------------------ making pieces
func _amount(key: String, lv: int, r: int) -> float:
	var m: float = RMULT[r]
	match key:
		"dmg": return (0.03 + 0.004 * lv) * m
		"crit": return (0.01 + 0.0008 * lv) * m
		"critx": return (0.06 + 0.006 * lv) * m
		"hp": return roundf((8.0 + 2.5 * lv) * m)
		"harm": return (0.015 + 0.001 * lv) * m
		"ember": return (0.03 + 0.002 * lv) * m
		"gold": return (0.05 + 0.004 * lv) * m
	return 0.0


func _rarity(src: String) -> int:
	var odds: Array = ODDS.get(src, ODDS["foe"])
	var total := 0
	for o in odds:
		total += int(o)
	var roll := randi() % maxi(1, total)
	for i in odds.size():
		roll -= int(odds[i])
		if roll < 0:
			return i
	return 0


func make(lv: int, src: String, slot := "", force_r := -1) -> Dictionary:
	lv = maxi(1, lv)
	var r := _rarity(src) if force_r < 0 else clampi(force_r, 0, 4)
	if slot == "":
		slot = DRAW.pick_random()
	var it := {"slot": slot, "lv": lv, "r": r, "aff": {}}
	if r == 4 and slot not in LIGHT:
		var pool: Array = []
		for u in UNIQUES:
			if u["slot"] == slot:
				pool.append(u)
		var u: Dictionary = pool[randi() % pool.size()]
		it["name"] = u["name"]
		var grow := 1.0 + 0.06 * (lv - 10)
		for k in u["aff"]:
			var v := float(u["aff"][k]) * maxf(0.5, grow)
			it["aff"][k] = roundf(v) if k == "hp" else v
	else:
		var main_key: String = MAIN[slot]
		it["aff"][main_key] = _amount(main_key, lv, r)
		var keys := EXTRA.duplicate()
		keys.erase(main_key)
		keys.shuffle()
		for i in mini(r, 3):
			it["aff"][keys[i]] = _amount(keys[i], lv, r) * 0.8
		var bases: Array = BASES[slot]
		var nm: String = bases[randi() % bases.size()]
		if r >= 1:
			nm = "%s %s" % [WORD[keys[0]], nm]
		if r >= 3:
			nm += " " + OF[randi() % OF.size()]
		it["name"] = nm
	if slot in LIGHT:
		for k in it["aff"]:
			it["aff"][k] *= 0.24
		it["aff"]["hp"]=maxf(1,roundf(it["aff"]["hp"]))
		it["sock"]=1 if r>=3 else 0
	it["value"] = int((8 + 4 * lv) * pow(RMULT[r], 2.0))
	if play != null and play.get("gems") != null:        # Claude, 2026-12-10: its sockets, fixed at its making
		play.gems.sockets(it)
	return it


func describe(it: Dictionary) -> String:
	var bits: Array = []
	var aff: Dictionary = it["aff"]
	for k in ["dmg", "hp", "crit", "critx", "harm", "ember", "gold"]:
		if not aff.has(k):
			continue
		var v := float(aff[k])
		match k:
			"dmg": bits.append("+%d%% damage" % int(round(v * 100.0)))
			"hp": bits.append("+%d health" % int(v))
			"crit": bits.append("+%.1f%% crit" % (v * 100.0))
			"critx": bits.append("+%d%% crit dmg" % int(round(v * 100.0)))
			"harm": bits.append("-%.1f%% harm" % (v * 100.0))
			"ember": bits.append("+%d%% Ember on hit" % int(round(v * 100.0)))
			"gold": bits.append("+%d%% gold" % int(round(v * 100.0)))
	if it.has("seal"): bits.append("Seven Seals %d/7"%seal_count())
	return ", ".join(bits)


func label(it: Dictionary) -> String:
	var gm: String = play.gems.short(it) if play != null and play.get("gems") != null else ""   # Claude, 2026-12-10
	return "%s  Lv %d  -  %s  (wt %d)%s" % [it["name"], int(it["lv"]), describe(it), int(weight(it)), gm]


func colour(it: Dictionary) -> Color:
	return RCOL[clampi(int(it.get("r", 0)), 0, 4)]


# ------------------------------------------------------------------------------------------------ weight
func weight(it: Dictionary) -> float:
	var w: float = WEIGHT.get(str(it.get("slot", "")), 2.0)
	var n := str(it.get("name", "")).to_lower()
	for k in HEAVY:
		if n.find(k) >= 0:
			w += float(HEAVY[k])
			break
	return w


func carried() -> float:
	var w := 0.5 * float(play.potions) if play != null else 0.0
	for it in bag:
		w += weight(it)
	return w


func carry_max() -> float:
	var cl = combat.calling                          # Claude, 2026-12-10: a Sellsword and an Ashbow carry more
	var pet := float(play.main.pets.perks()["carry"]) if play != null and play.main != null and play.main.get("pets") != null else 0.0   # Claude, 2026-12-10: Pebble the golem
	return CARRY_BASE + 10.0 * float(combat.stats.get("pack", 0)) + float(combat.stats.get("might", 0)) + (cl.carry_plus() if cl != null else 0.0) + pet


func fits(it: Dictionary) -> bool:
	return bag.size() < BAG_MAX and carried() + weight(it) <= carry_max() + 0.001


# ------------------------------------------------------------------------------------------------ finding them
## a fallen foe may leave a piece: a beam of its colour where it fell, and it goes into the bag
func drop_from(e) -> void:
	var src := "boss" if e.boss else ("elite" if (e.elite or e.has_meta("chief")) else "foe")
	var chance := 1.0 if src == "boss" or e.has_meta("chief") else (0.4 if src == "elite" else 0.045)
	if e.has_meta("marked") or str(e.get("kind")) == "mimic":   # Claude, 2026-12-10: a marked foe or a mimic always pays
		chance = 1.0
	if e.has_meta("dread"):
		src = "big"
	if randf() >= chance:
		return
	var it := make(int(e.level), src)
	# Keep item names one line below damage as the three labels rise together.
	var gap:=34.0 / maxf(0.5, combat.cam.zoom.x if combat.cam!=null else 1.0)
	give(it,e.global_position,combat.foe_label_anchor(e)+Vector2(0,gap-10))


func _hunt_item(it: Dictionary) -> bool:
	return it.has("seal") or it.has("unique_hunt") or Sets.DATA.has(it.get("set_id")) or Sets.RELICS.has(it.get("relic_id"))

func give(it: Dictionary, at: Vector2, label_at := Vector2.INF) -> void:
	if label_at==Vector2.INF: label_at=at+Vector2(0,-74)
	var col := colour(it)
	combat.sfx("pickup", 1.0 + 0.12 * int(it["r"]))     # Claude, 2026-12-10: rarer rings higher
	combat.ring(at + Vector2(0, -6), 34.0, col, 0.6, 4.0, 0.2)
	combat.bloom(at + Vector2(0, -40), 46.0 + 10.0 * int(it["r"]), col, 0.9)
	combat.burst(at, col, 10 + 4 * int(it["r"]), 12.0, true)
	if int(it["r"]) >= 3:
		combat.trauma = minf(1.0, combat.trauma + 0.2)
	found += 1
	if not fits(it) and _hunt_item(it):
		silk_cache.append(it)
		play._say("%s saved in Bag > Cache. Make room to collect it." % it["name"])
		return
	if not fits(it):         # too heavy (or no room): the plainest piece is sold on the spot
		var low := -1
		for i in bag.size():
			if _hunt_item(bag[i]): continue
			if low<0 or int(bag[i]["value"]) < int(bag[low]["value"]):
				low = i
		if low>=0 and int(bag[low]["value"]) < int(it["value"]) and carried() - weight(bag[low]) + weight(it) <= carry_max() + 0.001:
			var sold: Dictionary = bag[low]
			bag.remove_at(low)
			_gems_back(sold)
			play.gold += int(sold["value"])
			play._say("Too heavy to carry more - left %s behind for %d gold.   (Pack raises what you can carry: P)" % [sold["name"], int(sold["value"])])
		else:
			play.gold += int(it["value"])
			combat.number(label_at, "%s (+%d gold)" % [it["name"], int(it["value"])], col, false)
			return
	bag.append(it)
	combat.number(label_at, str(it["name"]), col, int(it["r"]) >= 2)
	if int(it["r"]) >= 2:
		play._say("Found %s (%s): %s.   I to look in your bag." % [it["name"], RARITY[int(it["r"])], describe(it)])


# ------------------------------------------------------------------------------------------------ wearing them
func wear(it: Dictionary) -> void:
	var slot: String = it["slot"]
	var old: Dictionary = worn[slot]
	_remove_bag(it)
	if not old.is_empty():
		bag.append(old)
	worn[slot] = it
	apply()
	play._say("You wear %s." % it["name"])


func total(key: String) -> float:
	var v := 0.0
	for s in SLOTS:
		var it: Dictionary = worn[s]
		if not it.is_empty():
			v += float(it["aff"].get(key, 0.0))
			if play != null and play.get("gems") != null:    # Claude, 2026-12-10: what is set in its sockets
				v += play.gems.bonus(it, key)
	return v


## the worn pieces' powers into the fight
func seal_count()->int:
	var seals:={}
	for slot in worn:
		if worn[slot].has("seal"): seals[int(worn[slot].seal)]=true
	return seals.size()

func apply() -> void:
	for key in ["dmg","crit","critx","ember","harm","gold"]:
		combat.gear[key] = total(key)
	combat.gear["full_set"] = ""
	var seals:=seal_count()
	if seals>=3: combat.gear.ember+=.25
	if seals>=5: combat.gear.dmg+=.20
	if seals==7:
		combat.gear.crit+=.12
		combat.gear.critx+=.55
	for id in Sets.DATA:
		var count := set_count(id)
		if count<2: continue
		var bonus: Dictionary = Sets.DATA[id].bonus
		for key in bonus: combat.gear[key]+=bonus[key]
		if count==5: combat.gear.full_set=id
	var attuned: String=preload("res://knight_fx.gd").element_of(worn.weapon.get("name",""))
	combat.gear["weapon_element"]=attuned
	if attuned=="" and Sets.RELICS.has(combat.gear.full_set): attuned=combat.gear.full_set
	combat.gear["element"]=attuned
	combat.gear.webproof=combat.gear.full_set=="widow"
	if combat.gear.webproof: combat.gear.dmg+=0.10
	combat.gear.harm=minf(0.35,combat.gear.harm)
	var hp := total("hp")
	combat.hp_max += hp - _hp_given
	combat.hp = minf(combat.hp, combat.hp_max)
	_hp_given = hp
	if play != null and play.hero != null and play.hero.has_method("set_weapon"):   # Claude, 2026-12-09: it shows in the hand
		play.hero.set_weapon(worn["weapon"])
		if play.hero.has_method("set_armour"): play.hero.set_armour(worn)


# ------------------------------------------------------------------------------------------------ the bag
func bag_menu(at_market := "") -> void:
	var opts: Array = []
	for s in SLOTS:
		var it: Dictionary = worn[s]
		if not it.is_empty():
			opts.append(["worn  " + label(it), 0, true, "call", item_menu.bind(it, at_market, true), null, colour(it)])
	var sorted := bag.duplicate()
	sorted.sort_custom(func(a, b): return int(a["r"]) * 1000 + int(a["lv"]) > int(b["r"]) * 1000 + int(b["lv"]))
	for it in sorted:
		opts.append([label(it), 0, true, "call", item_menu.bind(it, at_market, false), null, colour(it)])
	if opts.is_empty():
		opts.append(["empty - foes drop gear, and markets sell it", 0, false, "none", null])
	opts.append(["Close", 0, true, "leave", null])
	play._open("Bag  -  carrying %d / %d%s" % [int(ceilf(carried())), int(carry_max()), ("   ·   " + at_market) if at_market != "" else ""], opts)


func _compare(it: Dictionary) -> String:
	var old: Dictionary = worn[it["slot"]]
	if old.is_empty():
		return "nothing worn there"
	var k: String = MAIN[it["slot"]]
	var a := float(it["aff"].get(k, 0.0))
	var b := float(old["aff"].get(k, 0.0))
	if k == "hp":
		return "%+d health against what you wear" % int(a - b)
	return "%+.1f%% %s against what you wear" % [(a - b) * 100.0, "damage" if k == "dmg" else "crit"]


func item_menu(it: Dictionary, at_market: String, is_worn: bool) -> void:
	var opts: Array = []
	opts.append([label(it), 0, false, "none", null, null, colour(it)])
	if not is_worn:
		opts.append(["Wear it   (%s)" % _compare(it), 0, true, "call", _do.bind("wear", it, at_market)])
	if at_market != "":
		opts.append(["Sell it for %d gold" % int(it["value"]), 0, true, "call", _do.bind("sell", it, at_market)])
	elif not is_worn:
		if play.get("forage") != null:               # Claude, 2026-12-10: ore for the anvil (forage.gd)
			opts.append(["Break it down for %d ore" % play.forage.break_ore(it), 0, true, "call", _do.bind("break", it, at_market)])
		opts.append(["Drop it", 0, true, "call", _do.bind("drop", it, at_market)])
	opts.append(["Back", 0, true, "call", bag_menu.bind(at_market)])
	play._open("%s  (%s %s)" % [it["name"], RARITY[int(it["r"])], it["slot"]], opts)


func _do(what: String, it: Dictionary, at_market: String) -> void:
	match what:
		"wear":
			wear(it)
		"sell":
			sell(it)
		"drop":
			_remove_bag(it)
			_gems_back(it)
		"break":
			play._say("Broken down: %d ore." % play.forage.break_down(it))
			combat.sfx("parry", 0.8)
	bag_menu(at_market)


## Claude, 2026-12-10: a piece that leaves your hands gives its gems back to the pouch
func _gems_back(it: Dictionary) -> void:
	if play != null and play.get("gems") != null and play.gems.reclaim(it) > 0:
		play._say("Its gems go back in your pouch.")


func sell(it: Dictionary) -> void:
	for s in SLOTS:
		if is_same(worn[s],it):
			worn[s] = {}
			apply()
	_remove_bag(it)
	_gems_back(it)
	play.gold += int(it["value"])
	combat.number(play.hero.global_position + Vector2(0, -60), "+%d gold" % int(it["value"]), play.GOLD, false)


# ------------------------------------------------------------------------------------------------ the market
func _stock_for(market: String, lv: int) -> Array:
	var ticket := int(Time.get_ticks_msec() / 600000)       # new stock every ten minutes of play
	var s: Array = _stock.get(market, [])
	if s.is_empty() or int(s[0]) != ticket:
		var items: Array = []
		for slot in SLOTS:
			if slot=="cloak": continue # The Stillglass Mantle belongs to Ilyra.
			items.append(make(lv, "market", slot))
		items.append(make(lv + 1, "market"))
		items.append(make(lv + 2, "market"))
		s = [ticket, items]
		_stock[market] = s
	return s[1]


func market_menu(market: String, lv: int) -> void:
	var opts: Array = []
	var junk := 0
	for it in bag:
		if int(it["r"]) <= 1:
			junk += int(it["value"])
	opts.append(["Sell every Common and Magic piece   (+%d gold)" % junk, 0, junk > 0, "call", _sell_junk.bind(market, lv)])
	opts.append(["Sell or look at what you carry...", 0, true, "call", bag_menu.bind(market)])
	for it in _stock_for(market, lv):
		var price := int(it["value"]) * 3
		opts.append(["Buy  " + label(it), price, fits(it), "call", _buy.bind(market, lv, it), null, colour(it)])
	opts.append(["Buy a healing potion", play.POTION_COST, play.potions < play.potion_max, "potion", null])
	opts.append(["Leave", 0, true, "leave", null])
	play._open("%s market   (gear of level %d)" % [market, lv], opts)


func _sell_junk(market: String, lv: int) -> void:
	var n := 0
	for it in bag.duplicate():
		if int(it["r"]) <= 1:
			sell(it)
			n += 1
	play._say("Sold %d pieces." % n)
	market_menu(market, lv)


func _buy(market: String, lv: int, it: Dictionary) -> void:
	(_stock[market][1] as Array).erase(it)
	bag.append(it)
	play._say("You buy %s: %s." % [it["name"], describe(it)])
	market_menu(market, lv)


# ------------------------------------------------------------------------------------------------ saving
func save_state() -> Dictionary:
	return {"bag": bag, "worn": worn, "found": found, "silk_cache": silk_cache}


func load_state(d: Dictionary) -> void:
	bag.clear()
	silk_cache.clear()
	for it in d.get("silk_cache", []):
		if it is Dictionary and _hunt_item(it): silk_cache.append(_fix(it))
	for it in d.get("bag", []):
		if it is Dictionary:
			bag.append(_fix(it))
	var w: Dictionary = d.get("worn", {})
	for s in SLOTS:
		worn[s] = _fix(w[s]) if w.get(s) is Dictionary and not (w[s] as Dictionary).is_empty() else {}
	found = int(d.get("found", 0))
	apply()


func _fix(it: Dictionary) -> Dictionary:                  # JSON gives floats back: whole numbers where they belong
	it["lv"] = int(it.get("lv", 1))
	it["r"] = int(it.get("r", 0))
	it["value"] = int(it.get("value", 1))
	if it.has("plus"):
		it["plus"] = int(it["plus"])
	if play != null and play.get("gems") != null:        # Claude, 2026-12-10
		play.gems.fix(it)
	return it
