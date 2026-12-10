extends Node
## Claude, 2026-12-07: the people of Emberdeep's world and your place among them (Sir: "inns in every town with NPCs,
## food, rooms to rent to pass the time; a day and night time; quests, guilds, companions with different
## requirements to join; factions - kings, nobles, a hierarchy you can climb"). Kept easy to read at a glance:
##   * RENOWN: everything you do for the land is remembered - bounties, guild work, dungeons cleared, rifts sealed,
##     dragons slain, places found. The journal shows it.
##   * THE RANKS OF THE REALM: Wanderer -> Freeholder -> Yeoman -> Squire -> Knight -> Baron -> Count -> Duke ->
##     Hand of the Crown -> Ember Monarch. Each asks for renown, a level and a deed (claim your land, clear a
##     dungeon, pay for your arms, build up your land, slay a dragon, lead guilds, light every beacon). You ask to be
##     raised by the lord of any castle or city keep (the throne room); the last two only by the Regent in Last Bell.
##     Each rank brings cheaper prices, and from Knight a stipend paid every dawn, and more land to build on.
##   * THE LORDS: every castle and walled city has its lord (Reeve Halden Thorne of Thornwall Keep, Marshal Oren
##     Kade of Kingsgate, Thane Brakka of Emberhold, the Regent Maelis Ashgrave in Last Bell ...). They give noble
##     tasks that pay in gold and a lot of renown.
##   * FIVE GUILDS to join and rise in, four ranks each with a gift at every rank: the Lamplighters' Guild (a
##     lamplighter in every town tavern), the Bell Order (every chapel's priest), the Ashen Blades (every smith),
##     the Free Tide (a captain in every port tavern) and the Thornwardens (a warden in every village inn). Each has
##     its own kind of work: seal rifts and light beacons, lay the dead to rest and clear crypts, slay named foes and
##     clear dungeons, carry cargo between ports, hunt and walk the wild.
##   * EIGHT COMPANIONS, each waiting somewhere in the world with their own terms: Pip walks with you from the start;
##     Sister Ione (Wick's End chapel) wants you sworn to the Bell Order; Kestrel (Gallowsport) needs her debt paid;
##     Tova (Emberhold's smithy) follows only a Blade-sworn of strength; Ashka (Glasshaven) wants proof you've walked
##     the roads; Briar (Briarhome) waits until the Thornwardens call you Warden; Old Nan (Lanternmoss inn) answers
##     only after dark and never for free; Morrow (Ashwall Castle) kneels only to a Knight. Two walk with you at a
##     time; change who in the Party menu (O).
##   * INNS: every village, town, port and city has one. The innkeeper rents rooms (sleep till morning, midday,
##     evening or midnight - well rested, more experience for a day), serves meals that help for a while (stew
##     mends you as you go, roast boar makes you hit harder, honey cakes teach faster, spiced cider keeps out the
##     cold and fills the Ember), sells potions, gives bounties and rumours. Locals drink and gossip - and talk
##     about where the companions are.
##   * THE UNDERWORLD (Claude, 2026-12-07; people.gd): three secret guilds, met only by night and only by those who
##     know: the Gloam Hands (thieves - a beggar's coin tells you where they meet), the Silent Knives (assassins -
##     for the Hands' best, and never for one of the Bell Order) and the Black Lantern (smugglers by the docks).
##     Their work is done after dark: purses and ledgers, contracts on the realm's worst, contraband to the ports.
##   * THE CLOCK: days are counted; the time and the part of the day show at the top of the screen.

const RANKS := [   # [title, renown, level, deed key, what the deed is, price cut %, stipend each dawn, land bonus tiles]
	["Wanderer", 0, 1, "", "", 0, 0, 0],
	["Freeholder", 0, 1, "claimed", "claim your land at the Homestead", 0, 0, 0],
	["Yeoman", 40, 5, "", "", 5, 0, 0],
	["Squire", 120, 10, "bounties5", "finish 5 bounties", 8, 0, 0],
	["Knight", 300, 18, "arms", "clear a dungeon, then pay 1000 gold for your arms", 10, 40, 2],
	["Baron", 600, 25, "built30", "build 30 pieces on your land, and pay 3000 gold", 12, 120, 4],
	["Count", 1000, 32, "dragon", "slay a dragon or clear 6 dungeons", 15, 250, 6],
	["Duke", 1600, 40, "guilds", "reach the third rank in two guilds", 18, 400, 8],
	["Hand of the Crown", 2500, 45, "beacons", "light 25 beacons", 20, 700, 10],
	["Ember Monarch", 4000, 50, "crown", "every guild's trust and 20000 gold for the crown", 25, 1000, 12],
]
const LORDS := {   # place -> [title, name]
	"Thornwall Keep": ["Reeve", "Halden Thorne"], "Saltgrave Fort": ["Commander", "Vessa Graywater"],
	"Rimecrown Keep": ["Warden", "Ulric Frostmere"], "Kingsgate Castle": ["Marshal", "Oren Kade"],
	"Ashwall Castle": ["Lady", "Seraphine Ashwall"], "The Sunken Palace": ["the Drowned Steward", "Mael"],
	"Last Bell": ["Regent", "Maelis Ashgrave"], "Emberhold": ["Thane", "Brakka Ironsong"],
}
const GUILDS := {
	"lamp": {"name": "Lamplighters' Guild", "agent": "Lamplighter", "where": "a lamplighter in every town tavern",
		"ranks": ["Wick", "Trimmer", "Lampwarden", "Master of Lines"],
		"perks": ["+5% experience at night", "+1 potion carried", "+10% experience at night", "+15% damage at night"],
		"join": [["level", 1]], "work": "seal Gloam rifts, light beacons, hunt shades"},
	"bell": {"name": "Bell Order", "agent": "Priest", "where": "every chapel's priest",
		"ranks": ["Novice", "Ringer", "Knell-keeper", "High Ringer"],
		"perks": ["blessings last twice as long", "+1 potion carried", "potions heal 60%", "a tenth less harm"],
		"join": [["level", 2], ["gold", 25]], "work": "lay the dead to rest, clear crypts"},
	"blades": {"name": "Ashen Blades", "agent": "Smith", "where": "every smith",
		"ranks": ["Recruit", "Blade-sworn", "Captain", "Blademaster"],
		"perks": ["+5% damage", "+10% damage", "+15% damage", "+20% damage, +5% critical chance"],
		"join": [["level", 5]], "work": "slay named foes, clear dungeons, hunt the strong"},
	"tide": {"name": "Free Tide", "agent": "Sea captain", "where": "a captain in every port tavern",
		"ranks": ["Deckhand", "Mate", "Captain", "Commodore"],
		"perks": ["sailing at half price", "+15% gold from foes", "+25% gold from foes", "sailing is free"],
		"join": [["level", 4]], "work": "carry cargo between ports, hunt on the coasts"},
	"thorn": {"name": "Thornwardens", "agent": "Thornwarden", "where": "a warden in every village inn",
		"ranks": ["Sapling", "Warden", "Thorn-reader", "Elder"],
		"perks": ["+5% experience", "+10% experience", "+15% experience", "+20% experience"],
		"join": [["explored", 5]], "work": "hunt beasts, find the wild places, carry herbs"},
	# Claude, 2026-12-07: the underworld - secret guilds, met by night (people.gd), work done after dark
	"hands": {"name": "Gloam Hands", "agent": "Gloam Hand", "where": "a thief in the dark streets of a town, by night", "secret": true,
		"ranks": ["Cutpurse", "Lockpick", "Shadow", "Hand of the Gloam"],
		"perks": ["+10% gold from foes", "everything in the shops 5% cheaper", "+20% gold from foes", "+5% critical chance"],
		"join": [["level", 4], ["night"]], "work": "lift purses and ledgers after dark, and keep the cutthroats off your back"},
	"knives": {"name": "Silent Knives", "agent": "Silent Knife", "where": "a hooded figure in a city or port, by night", "secret": true,
		"ranks": ["Blade in the Dark", "Quiet Hand", "Nightblade", "Master of Knives"],
		"perks": ["+5% critical chance", "+10% damage at night", "+10% critical chance", "+20% damage at night"],
		"join": [["guild", "hands", 1], ["level", 12], ["elites", 3], ["not_guild", "bell"]], "work": "contracts on the realm's worst, done by night"},
	"lantern": {"name": "Black Lantern", "agent": "Smuggler", "where": "a smuggler by the docks of a port, by night", "secret": true,
		"ranks": ["Runner", "Lantern-bearer", "Captain of Shadows", "Lantern Lord"],
		"perks": ["sailing at half price", "+1 potion carried", "everything in the shops 10% cheaper", "sailing is free, +15% gold from foes"],
		"join": [["level", 6], ["gold", 100], ["night"]], "work": "contraband to the ports after dark, past the harbourmasters"},
}
const GUILD_ORDER := ["lamp", "bell", "blades", "tide", "thorn"]
const UNDER_ORDER := ["hands", "knives", "lantern"]
const GUILD_PTS := [0, 3, 7, 12]          # guild work done to reach each rank
const GUILD_LV := [1, 8, 16, 26]          # and the level
const COMPANIONS := {
	"pip": {"name": "Pip Ashwick", "role": "melee", "home": "Wick's End", "at": "tavern", "req": [],
		"hello": "\"Grandma's lamps need lighting all over the land. I'm coming with you!\""},
	"ione": {"name": "Sister Ione", "role": "healer", "home": "Wick's End", "at": "chapel", "req": [["guild", "bell", 0]],
		"hello": "\"Swear yourself to the Bell Order - any priest will hear your vow - and I will walk with you.\""},
	"kestrel": {"name": "Kestrel", "role": "archer", "home": "Gallowsport", "at": "tavern", "req": [["level", 10], ["gold", 400]],
		"hello": "\"I owe the wrong people four hundred crowns. Clear it and my bow is yours.\""},
	"tova": {"name": "Tova Ironsong", "role": "tank", "home": "Emberhold", "at": "smithy", "req": [["level", 16], ["guild", "blades", 1]],
		"hello": "\"An Ironsong follows no weakling. Be Blade-sworn of the Ashen Blades, and strong.\""},
	"ashka": {"name": "Ashka Dunewind", "role": "fast", "home": "Glasshaven", "at": "tavern", "req": [["explored", 20]],
		"hello": "\"Show me you've walked the roads - twenty places seen - and I'll ride with you.\""},
	"briar": {"name": "Briar", "role": "melee", "home": "Briarhome", "at": "tavern", "req": [["guild", "thorn", 1]],
		"hello": "\"...The Thornwardens must call you Warden first.\""},
	"nan": {"name": "Old Nan Greel", "role": "hex", "home": "Lanternmoss", "at": "tavern", "req": [["night"], ["potions", 3], ["gold", 200]],
		"hello": "\"After dark, dearie, with three potions and two hundred gold. Witches don't work for free.\""},
	"morrow": {"name": "Morrow", "role": "tank", "home": "Ashwall Castle", "at": "keep", "req": [["rank", 4], ["level", 24]],
		"hello": "\"...I kneel only to a Knight of the Crown.\""},
	# Claude, 2026-12-10: three more, down in Lumenhollow (lumen.gd places them and knows their terms)
	"brannoch": {"name": "Brannoch Deepdelve", "role": "tank", "home": "Lumenhollow", "at": "the Slurping Eel", "req": [["lumen", "watch", 2], ["gold", 300]],
		"hello": "\"Thirty years I held the Low Gate with this hammer. The Watch pensioned me off with a bowl of noodles. Be Trusted by the Deepwatch, stand me three hundred for my debts here, and I'll hold YOUR gate.\""},
	"sela": {"name": "Sela Windglass", "role": "fast", "home": "Lumenhollow", "at": "Echo Hall", "req": [["lumen_own"], ["mount"]],
		"hello": "\"I have danced every stage under this mountain. I want the sky. Show me you mean to stay - a roof of your own down here - and that you can ride, and I'll run beside you.\""},
	"corvin": {"name": "Corvin Ashlock", "role": "archer", "home": "Lumenhollow", "at": "the Capstool Inn", "req": [["lumen_q", "deserter"]],
		"hello": "\"Keep your voice down. The Watch has a rope with my name on it, and the Captain ties a good knot. Square it with her - I can't - and this crossbow is yours.\""},
}
const COMP_ORDER := ["pip", "ione", "kestrel", "tova", "ashka", "briar", "nan", "morrow", "brannoch", "sela", "corvin"]
const MEALS := [   # [key, name, base price, what it does, minutes]
	["bread", "Bread and broth", 6, "mends a third of your health", 0],
	["stew", "Hearty stew", 18, "mends you as you go, 8 minutes", 8],
	["roast", "Roast boar and ale", 28, "+12% damage, 8 minutes", 8],
	["cakes", "Honey cakes", 24, "+15% experience, 8 minutes", 8],
	["cider", "Spiced cider", 14, "no cold, the Ember fills, 8 minutes", 8],
]
const GOSSIP := [
	"\"The Regent hasn't left Last Bell in years. They say the throne is kept empty for whoever relights the sun.\"",
	"\"Knights get paid every dawn, you know. Must be nice.\"",
	"\"My cousin joined the Ashen Blades. Came back with a scar and a purse full of gold.\"",
	"\"The Bell Order rings for the dead. If you hear it at night, keep your lantern lit.\"",
	"\"A room here, a hot stew, and you'll wake up ready for anything.\"",
	"\"The lamplighters pay well for every rift you seal. Don't ask me how they know.\"",
	"\"Free Tide captains drink in the ports. Half of them are smugglers, the other half worse.\"",
	"\"The Thornwardens won't let you cut a tree in Briarhome without a word to the Elder.\"",
	"\"They say the lords give titles to anyone with enough renown - and enough gold.\"",
	"\"Walls round the castles and the cities. Out here we have a fence and a prayer.\"",
]
const NIGHT_GOSSIP := [
	"\"Late, isn't it? The Gloam gets bolder after midnight.\"",
	"\"Stay for another cup. Nobody walks the roads at this hour if they can help it.\"",
	"\"I saw a rift open past the mill last night. Purple light, and things climbing out.\"",
]

var main
var play
var combat
var renown := 0
var rank := 0
var guilds := {}                         # guild -> rank (0..3) once joined
var gpts := {}                           # guild -> work done
var recruited := {}                      # Claude, 2026-12-09: a new game starts alone; Pip waits at Wick's End's inn
var party: Array = []
var met := {}                            # companions you have spoken to (their place shows in the Party menu)
var meal := ""
var meal_t := 0.0
var rested_t := 0.0
var undead := 0
var elites := 0
var _seen := {}                          # counters already turned into renown
var _pot_given := 0
var _last_time := -1.0
var _menu_at := Vector2.ZERO
var _regen_acc := 0.0
var secrets := {}                        # Claude, 2026-12-07: what you have learned (the beggar's word: "hands")
var folk_work := {}                      # the townsfolk's small favours already done ("place|role#day")


func setup(m) -> void:
	main = m
	play = m.play
	combat = m.combat
	combat.killed.connect(_on_killed)
	_seen = _counters()
	_last_time = main.day_n + main.day_t


## after the save is read (or a new game): who walks with you, the gifts of your ranks
func ready_up(d) -> void:
	if d is Dictionary:
		load_state(d)
	elif main._film:
		recruited = {"pip": true, "ione": true}     # the films show both, as before
		party = ["pip", "ione"]
	elif play.bounties_done > 0 or combat.level > 1:
		# a game from before this: you had both companions, and your deeds count
		recruited = {"pip": true, "ione": true}
		party = ["pip", "ione"]
		var c := _counters()
		renown = c["bounties"] * 6 + c["cleared"] * 25 + c["rifts"] * 8 + c["dragons"] * 150 + c["explored"] * 2
		if main.base.claimed:
			rank = 1
	_seen = _counters()
	_last_time = main.day_n + main.day_t
	apply_party()
	apply_perks()


# ------------------------------------------------------------------------------------------------ renown
func _counters() -> Dictionary:
	var explored := 0
	for p in play._places:
		if play.visited.has(p[0]) and not (p[1] in ["shrine", "beacon", "start", "homestead"]):
			explored += 1
	return {"bounties": play.bounties_done, "cleared": play.cleared.size(), "rifts": play.rifts, "dragons": play.dragons,
		"explored": explored, "beacons": play.lit.size()}


const RENOWN_FOR := {"bounties": 6, "cleared": 25, "rifts": 8, "dragons": 150, "explored": 2, "beacons": 1}


func add_renown(n: int, why := "") -> void:
	if n <= 0:
		return
	renown += n
	if why != "":
		play._say("+%d renown   (%s)" % [n, why])
	var nx := rank + 1
	if nx < RANKS.size() and renown >= int(RANKS[nx][1]) and renown - n < int(RANKS[nx][1]):
		play._say("Your renown is enough to be raised to %s - ask a lord in any castle or city keep." % RANKS[nx][0])


func _on_killed(e) -> void:
	var kind = e.get("kind")
	if kind != null and str(kind) in ["skel", "shade", "warden", "zombie", "ghoul", "lich", "banshee", "vampire"]:
		undead += 1
	if e.elite:
		elites += 1
		add_renown(3)
	if e.boss:
		add_renown(20, "a great foe slain")


func _process(delta: float) -> void:
	if main == null or play == null:
		return
	# deeds turned into renown
	var c := _counters()
	for k in RENOWN_FOR:
		var d: int = int(c[k]) - int(_seen.get(k, 0))
		if d > 0:
			add_renown(d * int(RENOWN_FOR[k]))
	_seen = c
	# meals and rest wear off
	if meal_t > 0.0:
		meal_t -= delta
		if meal == "stew" and combat.hp < combat.hp_max and combat.hp > 0.0:
			_regen_acc += delta
			if _regen_acc >= 1.0:
				_regen_acc = 0.0
				combat.heal(combat.hp_max * 0.015)
		elif meal == "cider":
			main.hero.chill_t = 0.0
			combat.ember = minf(100.0, combat.ember + 2.0 * delta)
		if meal_t <= 0.0:
			play._say("The %s wears off." % _meal_name(meal).to_lower())
			meal = ""
			apply_perks()
	if rested_t > 0.0:
		rested_t -= delta
		if rested_t <= 0.0:
			apply_perks()
	# the stipend, paid at every dawn
	var now: float = main.day_n + main.day_t
	if _last_time >= 0.0 and now > _last_time:
		var dawns := int(floor(now - 0.25)) - int(floor(_last_time - 0.25))
		if dawns > 0 and int(RANKS[rank][6]) > 0:
			var g: int = int(RANKS[rank][6]) * mini(dawns, 3)
			play.add_gold(g)
			play._say("Dawn: your stipend as %s, %d gold." % [RANKS[rank][0], g])
	_last_time = now
	# night changes some gifts
	if Engine.get_process_frames() % 30 == 0:
		apply_perks()


# ------------------------------------------------------------------------------------------------ gifts
func night() -> bool:
	return main._sky()[1] > 0.5


func apply_perks() -> void:
	if combat == null:
		return
	var xp := 1.0
	var dmg := 0.0
	var harm := 1.0
	var crit := 0.0
	var pot := 0
	var g_lamp: int = guilds.get("lamp", -1)
	var g_bell: int = guilds.get("bell", -1)
	var g_blades: int = guilds.get("blades", -1)
	var g_thorn: int = guilds.get("thorn", -1)
	var g_hands: int = guilds.get("hands", -1)
	var g_knives: int = guilds.get("knives", -1)
	var g_lantern: int = guilds.get("lantern", -1)
	if g_hands >= 3:                           # Claude, 2026-12-07: the underworld's gifts
		crit += 0.05
	if g_knives >= 0:
		crit += 0.10 if g_knives >= 2 else 0.05
		if night() and g_knives >= 1:
			dmg += 0.20 if g_knives >= 3 else 0.10
	if g_lantern >= 1:
		pot += 1
	if g_lamp >= 0 and night():
		xp += 0.10 if g_lamp >= 2 else 0.05
		if g_lamp >= 3:
			dmg += 0.15
	if g_lamp >= 1:
		pot += 1
	if g_bell >= 1:
		pot += 1
	if g_bell >= 3:
		harm *= 0.9
	if g_blades >= 0:
		dmg += float([0.05, 0.10, 0.15, 0.20][g_blades])
		if g_blades >= 3:
			crit += 0.05
	if g_thorn >= 0:
		xp += float([0.05, 0.10, 0.15, 0.20][g_thorn])
	if meal == "roast":
		dmg += 0.12
	elif meal == "cakes":
		xp += 0.15
	if rested_t > 0.0:
		xp += 0.10
	if main.get("solmere") != null:                  # Claude, 2026-12-10: Solmere's friends, and the pet at heel
		var sp: Dictionary = main.city_perks()
		xp += float(sp["xp"])
		dmg += float(sp["dmg"])
		crit += float(sp["crit"])
		harm *= float(sp["harm"])
		pot += int(sp["pot"])
	if main.get("pets") != null:
		var pp: Dictionary = main.pets.perks()
		xp += float(pp["xp"])
		dmg += float(pp["dmg"])
		crit += float(pp["crit"])
		harm *= 1.0 - float(pp["harm"])
		pot += int(pp["pot"])
	if main.get("mounts") != null:                   # Claude, 2026-12-10: the shell beetle's armour, in the saddle
		harm *= 1.0 - float(main.mounts.perks()["harm"])
	combat.soc_xp = xp
	combat.soc_dmg = dmg
	combat.soc_harm = harm
	combat.soc_crit = crit
	if pot != _pot_given:
		play.potion_max += pot - _pot_given
		play.potions = mini(play.potions, play.potion_max)
		_pot_given = pot


func price_mult() -> float:
	var m := 1.0 - float(RANKS[rank][5]) / 100.0
	if int(guilds.get("hands", -1)) >= 1:        # Claude, 2026-12-07: the underworld knows a cheaper price
		m -= 0.05
	if int(guilds.get("lantern", -1)) >= 2:
		m -= 0.10
	if main.get("solmere") != null:                  # Claude, 2026-12-10: the Gilded League's friends pay less
		m -= float(main.city_perks()["price"])
	return maxf(0.5, m)


func gold_mult() -> float:
	var t: int = guilds.get("tide", -1)
	var m := 1.25 if t >= 2 else (1.15 if t >= 1 else 1.0)
	var h: int = guilds.get("hands", -1)
	if h >= 0:
		m += 0.20 if h >= 2 else 0.10
	if int(guilds.get("lantern", -1)) >= 3:
		m += 0.15
	if main.get("solmere") != null:                  # Claude, 2026-12-10
		m += float(main.city_perks()["gold"])
	if main.get("pets") != null:
		m += float(main.pets.perks()["gold"])
	return m


func sail_mult() -> float:
	var t: int = guilds.get("tide", -1)
	var m := 0.0 if t >= 3 else (0.5 if t >= 0 else 1.0)
	var l: int = guilds.get("lantern", -1)
	if l >= 0:
		m = minf(m, 0.0 if l >= 3 else 0.5)
	return m


## Claude, 2026-12-07: a secret learned (the beggar's word)
func secret(k: String) -> bool:
	return secrets.has(k)


func potion_heal() -> float:
	var sol := float(main.city_perks()["heal"]) if main.get("solmere") != null else 0.0   # Claude, 2026-12-10: the Sunguard's field kit
	return (0.60 if guilds.get("bell", -1) >= 2 else 0.45) + sol


func bless_time() -> float:
	var sol := float(main.city_perks()["bless"]) if main.get("solmere") != null else 1.0   # Claude, 2026-12-10: the Dawn Choir's verse
	return (600.0 if guilds.get("bell", -1) >= 0 else 300.0) * sol


func land_bonus() -> float:
	return float(RANKS[rank][7])


func title() -> String:
	return str(RANKS[rank][0])


# ------------------------------------------------------------------------------------------------ requirements
## [met, what it says] for one of a companion's, a guild's or a rank's terms
func req_state(r: Array) -> Array:
	match str(r[0]):
		"level":
			return [combat.level >= int(r[1]), "reach level %d   (you: %d)" % [int(r[1]), combat.level]]
		"gold":
			return [play.gold >= int(r[1]), "%d gold   (you: %d)" % [int(r[1]), play.gold]]
		"potions":
			return [play.potions >= int(r[1]), "bring %d healing potions   (you: %d)" % [int(r[1]), play.potions]]
		"explored":
			var n: int = _counters()["explored"]
			return [n >= int(r[1]), "explore %d places   (you: %d)" % [int(r[1]), n]]
		"night":
			return [night(), "come after dark"]
		"rank":
			return [rank >= int(r[1]), "be a %s of the realm   (you: %s)" % [RANKS[int(r[1])][0], RANKS[rank][0]]]
		"elites":                                # Claude, 2026-12-07: the underworld's terms
			return [elites >= int(r[1]), "slay %d elite foes   (you: %d)" % [int(r[1]), elites]]
		"not_guild":
			var gn: Dictionary = GUILDS[str(r[1])]
			return [not guilds.has(str(r[1])), "not one of the %s" % gn["name"]]
		"guild":
			var g: Dictionary = GUILDS[str(r[1])]
			var have: int = guilds.get(str(r[1]), -1)
			return [have >= int(r[2]), "be %s of the %s   (you: %s)" % [g["ranks"][int(r[2])], g["name"],
				g["ranks"][have] if have >= 0 else "not a member"]]
		"lumen", "lumen_own", "lumen_q":         # Claude, 2026-12-10: Lumenhollow's terms (lumen.gd)
			return main.lumen.req_state(r) if main.get("lumen") != null else [false, "in Lumenhollow"]
		"mount":
			var has_m: bool = main.get("mounts") != null and not main.mounts.owned.is_empty()
			return [has_m, "own a mount (any stable sells them)"]
	return [true, str(r)]


func _pay(reqs: Array) -> void:
	for r in reqs:
		if str(r[0]) == "gold":
			play.gold -= int(r[1])
		elif str(r[0]) == "potions":
			play.potions -= int(r[1])


func _req_rows(reqs: Array) -> Array:
	var out: Array = []
	for r in reqs:
		var st: Array = req_state(r)
		out.append(["   %s  %s" % ["[done]" if st[0] else "[    ]", st[1]], 0, false, "none", null,
			null, Color(0.55, 0.95, 0.55) if st[0] else Color(0.95, 0.6, 0.5)])
	return out


## a long line said as menu rows that fit (the menu cuts a row off at its edge)
func _lines(t: String, col: Color, n := 58) -> Array:
	var out: Array = []
	var cur := ""
	for w in t.split(" "):
		if cur != "" and cur.length() + 1 + w.length() > n:
			out.append([cur, 0, false, "none", null, null, col])
			cur = "   " + w
		else:
			cur = w if cur == "" else cur + " " + w
	if cur != "":
		out.append([cur, 0, false, "none", null, null, col])
	return out


func _all_met(reqs: Array) -> bool:
	for r in reqs:
		if not req_state(r)[0]:
			return false
	return true


func _rank_deed(k: String) -> Array:
	match k:
		"claimed":
			return [main.base.claimed, "claim your land at the Homestead"]
		"bounties5":
			return [play.bounties_done >= 5, "finish 5 bounties   (you: %d)" % play.bounties_done]
		"arms":
			return [play.cleared.size() >= 1 and play.gold >= 1000, "clear a dungeon (you: %d) and pay 1000 gold for your arms" % play.cleared.size()]
		"built30":
			var n: int = main.base.built_count()
			return [n >= 30 and play.gold >= 3000, "build 30 pieces on your land (you: %d) and pay 3000 gold" % n]
		"dragon":
			return [play.dragons >= 1 or play.cleared.size() >= 6, "slay a dragon or clear 6 dungeons   (dragons %d, dungeons %d)" % [play.dragons, play.cleared.size()]]
		"guilds":
			var n := 0
			for g in guilds:
				if int(guilds[g]) >= 2:
					n += 1
			return [n >= 2, "reach the third rank in two guilds   (you: %d)" % n]
		"beacons":
			return [play.lit.size() >= 25, "light 25 beacons   (you: %d)" % play.lit.size()]
		"crown":
			var pub := 0                          # Claude, 2026-12-07: the five open guilds (not the underworld)
			for g in GUILD_ORDER:
				if guilds.has(g):
					pub += 1
			return [pub >= 5 and play.gold >= 20000, "join every guild (you: %d / 5) and pay 20000 gold for the crown" % pub]
	return [true, ""]


# ------------------------------------------------------------------------------------------------ where you are
## the settlement a building's door belongs to -> [name, kind, region]
func place_of(at: Vector2) -> Array:
	if main.get("_in_city") == true:                 # Claude, 2026-12-10: in the Sunlit City
		return ["Solmere", "city", maxi(1, main._region_at(at))]
	var best: Array = ["", "", 1]
	var bd := 1e18
	for p in play._places:
		if not (p[1] in ["town", "city", "port", "village", "castle", "homestead"]):
			continue
		var d: float = at.distance_squared_to(p[2])
		if d < bd and d < pow(p[3] + 40.0 * main.T, 2.0):
			bd = d
			best = [p[0], p[1], p[4]]
	return best


## who else is in a room as you step in: locals at the inn, a guild's agent, a companion waiting on their terms
func guests(room: String, at: Vector2) -> Array:
	var out: Array = []                        # [kind ("local" / "agent" / "comp"), id, use, label]
	var pl := place_of(at)
	var town: String = pl[0]
	var kind: String = pl[1]
	if room == "tavern":
		var n := 2 + (2 if night() else 0)
		for i in n:
			out.append(["local", "k_villager", "gossip", "Talk to the local"])
		var g := "lamp"
		if kind == "port":
			g = "tide"
		elif kind == "village" or town == "Briarhome":
			g = "thorn"
		out.append(["agent", g, "guild:" + g, "Talk to the %s (%s)" % [GUILDS[g]["agent"].to_lower(), GUILDS[g]["name"]]])
	if room == "keep":                          # Claude, 2026-12-07: royal guards flank the throne; the king sits in Last Bell
		if town == "Last Bell":
			out.append(["main", "king", "king", "Speak with King Corvin"])
		out.append(["main", "royal", "", ""])
		out.append(["main", "royal", "", ""])
	for k in COMP_ORDER:
		var c: Dictionary = COMPANIONS[k]
		if recruited.has(k) or str(c["home"]) != town or str(c["at"]) != room:
			continue
		if k == "nan" and not night():
			continue
		out.append(["comp", k, "comp:" + k, "Talk to %s" % c["name"]])
	return out


# ------------------------------------------------------------------------------------------------ talking
## a use in a room this file looks after (main.gd hands them here)
func use(u: String, at: Vector2) -> bool:
	_menu_at = at
	if u == "gossip":
		var lines: Array = (NIGHT_GOSSIP + GOSSIP) if night() else GOSSIP
		var hint := _companion_hint()
		if hint != "" and randf() < 0.4:
			play._say(hint)
		else:
			play._say(lines[randi() % lines.size()])
		return true
	if u == "lord":
		lord_menu(at)
		return true
	if u == "king":
		king_menu(at)
		return true
	if u.begins_with("guild:"):
		guild_menu(u.substr(6), at)
		return true
	if u.begins_with("comp:"):
		companion_menu(u.substr(5))
		return true
	return false


func _companion_hint() -> String:
	for k in COMP_ORDER:
		if recruited.has(k):
			continue
		var c: Dictionary = COMPANIONS[k]
		met[k] = true
		var where: String = {"tavern": "the inn", "chapel": "the chapel", "smithy": "the smithy", "keep": "the castle's hall"}.get(str(c["at"]), str(c["at"]))
		return "\"Looking for company on the road? %s waits at %s in %s.\"   (Party menu: O)" % [c["name"], where, c["home"]]
	return ""


# ------------------------------------------------------------------------------------------------ the inn
func inn_menu(at: Vector2) -> void:
	_menu_at = at
	var pl := place_of(at)
	var lv: int = play._region_level(int(pl[2]))
	var room := int(round((10 + lv) * price_mult()))
	var opts: Array = [
		["Rent a room ...", 0, true, "call", func(): _rooms(room)],
		["Order food ...", 0, true, "call", func(): _food(lv)],
		["Take a bounty", 0, play.bounties.size() < play.MAX_BOUNTIES, "bounties", null],
		["Buy a healing potion", int(round(play.POTION_COST * price_mult())), play.potions < play.potion_max, "potion", null],
		["Hear a rumour", play.RUMOUR_COST, true, "rumour", null],
		["Leave", 0, true, "leave", null]]
	if main.get("mounts") != null and main.mounts.ready_art():   # Claude, 2026-12-10: every inn keeps a stable
		opts.insert(2, ["The stable: mounts for sale ...", 0, true, "call",
			func(): main.mounts.stable("world", price_mult(), "The inn's stable", func(): inn_menu(_menu_at)), null, Color(0.95, 0.85, 0.65)])
	play._open(("The innkeeper of %s" % pl[0]) if pl[0] != "" else "The innkeeper", opts)


func _rooms(cost: int) -> void:
	var opts: Array = []
	for t in [["Sleep till morning  (6:00)", 0.25], ["Sleep till midday  (12:00)", 0.5], ["Sleep till evening  (18:00)", 0.75],
			["Sleep till midnight  (0:00)", 0.0]]:
		var to: float = t[1]
		opts.append([t[0], cost, true, "call", func(): _sleep_to(to)])
	opts.append(["Back", 0, true, "call", func(): inn_menu(_menu_at)])
	play._open("A room for the night", opts)


func _sleep_to(t: float) -> void:
	combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 1.4)
	combat.hp = combat.hp_max
	combat.ember = 100.0
	main.hero.chill_t = 0.0
	main.pass_time_to(t)
	rested_t = 900.0
	apply_perks()
	play._say("You sleep in a warm bed and wake at %s, well rested (+10%% experience for a day). Over breakfast: %s" % [
		main.clock_text(), main._rumour()])
	play.save_game()


func _food(lv: int) -> void:
	var opts: Array = []
	for m in MEALS:
		var k: String = m[0]
		var c := int(round((float(m[2]) + lv * 0.5) * price_mult()))
		opts.append(["%s  -  %s" % [m[1], m[3]], c, true, "call", func(): _eat(k)])
	opts.append(["Back", 0, true, "call", func(): inn_menu(_menu_at)])
	play._open("The kitchen  (one meal's good at a time)", opts)


func _eat(k: String) -> void:
	var m: Array = []
	for x in MEALS:
		if x[0] == k:
			m = x
	if m.is_empty():
		return
	if k == "bread":
		combat.heal(combat.hp_max * 0.35)
	else:
		meal = k
		meal_t = float(m[4]) * 60.0
		combat.heal(combat.hp_max * 0.15)
	combat.bloom(main.hero.global_position + Vector2(0, -24), 50.0, Color(1.0, 0.8, 0.5), 0.5)
	apply_perks()
	play._say("%s: %s." % [m[1], m[3]])


func _meal_name(k: String) -> String:
	for x in MEALS:
		if x[0] == k:
			return str(x[1])
	return k


# ------------------------------------------------------------------------------------------------ lords and ranks
func lord_menu(at: Vector2) -> void:
	_menu_at = at
	var pl := place_of(at)
	var who: Array = LORDS.get(pl[0], ["the Steward", "of " + str(pl[0])])
	var lname := "%s %s" % [who[0], who[1]]
	var opts: Array = []
	opts.append(["You are %s of the realm   ·   renown %d" % [RANKS[rank][0], renown], 0, false, "none", null, null, Color(1.0, 0.85, 0.5)])
	var nx := rank + 1
	if nx < RANKS.size():
		var r: Array = RANKS[nx]
		var capital: bool = nx >= 8
		var here_ok: bool = (not capital) or pl[0] == "Last Bell"
		var ok_ren: bool = renown >= int(r[1])
		var ok_lv: bool = combat.level >= int(r[2])
		var deed: Array = _rank_deed(str(r[3]))
		opts.append(["Next: %s   (%s)" % [r[0], _rank_gifts(nx)], 0, false, "none", null, null, Color(0.9, 0.9, 1.0)])
		opts.append(["   %s  renown %d   (you: %d)" % ["[done]" if ok_ren else "[    ]", int(r[1]), renown], 0, false, "none", null, null,
			Color(0.55, 0.95, 0.55) if ok_ren else Color(0.95, 0.6, 0.5)])
		opts.append(["   %s  level %d   (you: %d)" % ["[done]" if ok_lv else "[    ]", int(r[2]), combat.level], 0, false, "none", null, null,
			Color(0.55, 0.95, 0.55) if ok_lv else Color(0.95, 0.6, 0.5)])
		if str(deed[1]) != "":
			opts.append(["   %s  %s" % ["[done]" if deed[0] else "[    ]", deed[1]], 0, false, "none", null, null,
				Color(0.55, 0.95, 0.55) if deed[0] else Color(0.95, 0.6, 0.5)])
		if not here_ok:
			opts.append(["   only the Regent in Last Bell can raise you now", 0, false, "none", null, null, Color(0.95, 0.6, 0.5)])
		opts.append(["Kneel and ask to be raised to %s" % r[0], 0, ok_ren and ok_lv and deed[0] and here_ok, "call", func(): _raise(nx, lname)])
	opts.append(["Ask for a noble task", 0, play.bounties.size() < play.MAX_BOUNTIES, "call", func(): _noble_task(lname)])
	opts.append(["Leave", 0, true, "leave", null])
	play._open(lname, opts)


func _rank_gifts(i: int) -> String:
	var r: Array = RANKS[i]
	var bits: Array = []
	if int(r[5]) > 0:
		bits.append("prices -%d%%" % int(r[5]))
	if int(r[6]) > 0:
		bits.append("%d gold each dawn" % int(r[6]))
	if int(r[7]) > 0:
		bits.append("+%d tiles of land" % int(r[7]))
	return ", ".join(bits) if not bits.is_empty() else "your land, your name"


func _raise(i: int, lname: String) -> void:
	var k: String = RANKS[i][3]
	if k == "arms":
		play.gold -= 1000
	elif k == "built30":
		play.gold -= 3000
	elif k == "crown":
		play.gold -= 20000
	rank = i
	apply_perks()
	main.base.builder.land_changed()
	combat.ring(main.hero.global_position + Vector2(0, -20), 140.0, Color(1.0, 0.85, 0.4), 0.8, 6.0)
	combat.bloom(main.hero.global_position + Vector2(0, -24), 110.0, Color(1.0, 0.92, 0.6), 0.9)
	var words := "Rise, %s of the Ember Crown." % RANKS[i][0]
	if i == RANKS.size() - 1:
		words = "The bells of Last Bell ring for you. Long live the Ember Monarch."
	play._banner(str(RANKS[i][0]).to_upper(), "%s   (%s)" % [words, _rank_gifts(i)])
	play._say("%s: \"%s\"" % [lname, words])
	play.save_game()


## Claude, 2026-12-07: King Corvin of Last Bell: old and grey, the Regent rules in his name - but a royal decree is
## his to give, to those the realm already knows
func king_menu(at: Vector2) -> void:
	_menu_at = at
	if main.story != null and main.story.event("king"):   # Claude, 2026-12-07: the story's audience comes first
		return
	var opts: Array = []
	opts.append_array(_lines("\"The sun fell, and my kingdom fell with it. The Regent keeps my realm; I keep my memories. " +
		"But I still remember how to reward a true blade.\"", Color(1.0, 0.92, 0.75)))
	var ok: bool = rank >= 3
	opts.append(["   %s  be a Squire of the realm or higher   (you: %s)" % ["[done]" if ok else "[    ]", RANKS[rank][0]], 0, false,
		"none", null, null, Color(0.55, 0.95, 0.55) if ok else Color(0.95, 0.6, 0.5)])
	opts.append(["Ask for a royal decree", 0, ok and play.bounties.size() < play.MAX_BOUNTIES, "call", func(): _decree()])
	opts.append(["Leave", 0, true, "leave", null])
	play._open("King Corvin the Grey", opts)


func _decree() -> void:
	var lv: int = play._region_level(main._region_at(_menu_at))
	var marks := [["lich", "Vaurn the Bone Lich"], ["vampire", "Lady Sanguine"], ["werewolf", "the Ashen Hound"], ["gargoyle", "Old Stoneheart"]]
	var mk: Array = marks[randi() % marks.size()]
	var b: Dictionary = main.people._slay(_menu_at, str(mk[0]), str(mk[1]), lv + 6) if main.people != null else {}
	if b.is_empty():
		play._say("King Corvin: \"Not today. Go, and come back when the realm needs you.\"")
		return
	b["title"] = "Royal decree: %s" % b["title"]
	b["gold"] = int(int(b["gold"]) * 2.0)
	b["guild"] = "noble"
	b["renown"] = 50
	play._add_bounty(b)
	play._say("King Corvin: \"%s has haunted my realm too long. Bring me word of its end.\"" % mk[1])


func _noble_task(lname: String) -> void:
	var b := _make_task("noble", _menu_at)
	if b.is_empty():
		play._say("%s: \"Nothing for you today. Come back when the land needs you.\"" % lname)
		return
	play._add_bounty(b)
	play._say("%s: \"%s\"" % [lname, b.get("words", "See it done.")])


# ------------------------------------------------------------------------------------------------ guilds
func guild_menu(g: String, at: Vector2) -> void:
	_menu_at = at
	var G: Dictionary = GUILDS[g]
	var opts: Array = []
	var r: int = guilds.get(g, -1)
	if r < 0:
		var reqs: Array = G["join"].duplicate()
		if g == "bell" and guilds.has("knives"):     # Claude, 2026-12-07: the Bell will not have a Silent Knife
			reqs.append(["not_guild", "knives"])
		opts.append_array(_lines("The %s: %s" % [G["name"], G["work"]], Color(1.0, 0.85, 0.5)))
		opts.append(["First rank: %s   (%s)" % [G["ranks"][0], G["perks"][0]], 0, false, "none", null, null, Color(0.9, 0.9, 1.0)])
		opts.append_array(_req_rows(reqs))
		opts.append(["Join the %s" % G["name"], 0, _all_met(reqs), "call", func(): _join(g)])
	else:
		var pts: int = gpts.get(g, 0)
		opts.append(["%s of the %s   ·   work done %d" % [G["ranks"][r], G["name"], pts], 0, false, "none", null, null, Color(1.0, 0.85, 0.5)])
		if r + 1 < 4:
			var okp: bool = pts >= GUILD_PTS[r + 1]
			var okl: bool = combat.level >= GUILD_LV[r + 1]
			opts.append(["Next: %s   (%s)" % [G["ranks"][r + 1], G["perks"][r + 1]], 0, false, "none", null, null, Color(0.9, 0.9, 1.0)])
			opts.append(["   %s  guild work done %d   (you: %d)" % ["[done]" if okp else "[    ]", GUILD_PTS[r + 1], pts], 0, false, "none",
				null, null, Color(0.55, 0.95, 0.55) if okp else Color(0.95, 0.6, 0.5)])
			opts.append(["   %s  level %d   (you: %d)" % ["[done]" if okl else "[    ]", GUILD_LV[r + 1], combat.level], 0, false, "none",
				null, null, Color(0.55, 0.95, 0.55) if okl else Color(0.95, 0.6, 0.5)])
			opts.append(["Ask to rise to %s" % G["ranks"][r + 1], 0, okp and okl, "call", func(): _rise(g)])
		opts.append(["Ask for guild work", 0, play.bounties.size() < play.MAX_BOUNTIES, "call", func(): _guild_task(g)])
	opts.append(["Leave", 0, true, "leave", null])
	play._open(G["name"], opts)


func _join(g: String) -> void:
	_pay(GUILDS[g]["join"])
	guilds[g] = 0
	gpts[g] = 0
	apply_perks()
	add_renown(10)
	play._banner("JOINED THE %s" % str(GUILDS[g]["name"]).to_upper(), "%s   ·   %s" % [GUILDS[g]["ranks"][0], GUILDS[g]["perks"][0]])
	play.save_game()


func _rise(g: String) -> void:
	var r: int = int(guilds.get(g, 0)) + 1
	guilds[g] = r
	var reward: int = 150 * r * r
	play.add_gold(reward)
	apply_perks()
	add_renown(20 * r)
	combat.ring(main.hero.global_position + Vector2(0, -20), 110.0, Color(1.0, 0.85, 0.4), 0.7, 5.0)
	play._banner("%s - %s" % [str(GUILDS[g]["name"]).to_upper(), str(GUILDS[g]["ranks"][r]).to_upper()],
		"%s   ·   +%d gold" % [GUILDS[g]["perks"][r], reward])
	play.save_game()


func _guild_task(g: String) -> void:
	var b := _make_task(g, _menu_at)
	if b.is_empty():
		play._say("\"No work just now. Try another town.\"")
		return
	play._add_bounty(b)


## a piece of work for a guild (or a lord): a bounty with the guild's name on it, more gold, guild work and renown
func _make_task(g: String, at: Vector2) -> Dictionary:
	var reg: int = main._region_at(at)
	var lv: int = play._region_level(reg)
	var kinds: Array = []
	match g:
		"lamp":
			kinds = ["rift", "beacon", "hunt_shade"]
		"bell":
			kinds = ["hunt_undead", "clear_crypt"]
		"blades":
			kinds = ["slay", "hunt_many", "clear_dungeon"]
		"tide":
			kinds = ["cargo_port", "hunt"]
		"thorn":
			kinds = ["hunt", "find_wild", "herbs"]
		"noble":
			kinds = ["clear_dungeon", "slay", "rift", "hunt_many"]
		"hands":                                   # Claude, 2026-12-07: the underworld's work, by night
			kinds = ["purse", "ledger"]
		"knives":
			kinds = ["contract"]
		"lantern":
			kinds = ["contraband"]
	kinds.shuffle()
	for k in kinds:
		var b := _task_of(k, at, reg, lv)
		if b.is_empty():
			continue
		b["guild"] = g
		b["gold"] = int(int(b["gold"]) * (1.6 if g == "noble" else 1.3))
		b["renown"] = 30 if g == "noble" else 10
		if g != "noble":
			b["title"] = "%s: %s" % [GUILDS[g]["agent"], b["title"]]
		else:
			b["title"] = "Noble task: %s" % b["title"]
		return b
	return {}


func _task_of(k: String, at: Vector2, reg: int, lv: int) -> Dictionary:
	var T: float = main.T
	match k:
		"hunt", "hunt_many":
			var kind: String = main._kind_for(reg, randi() % 3)
			if kind == "warden":
				kind = "skel"
			var need := (10 + randi() % 5) if k == "hunt_many" else (6 + randi() % 4)
			return play._hunt(kind, need, lv)
		"hunt_shade":
			return play._hunt("shade", 5 + randi() % 3, lv)
		"contract":                                # Claude, 2026-12-07: a Silent Knives contract
			var marks := [["vampire", "Count Vey"], ["werewolf", "the Moon-Eater"], ["lich", "Ossuar the Patient"], ["knight", "Ser Malric"],
				["cutthroat", "Red Jory"], ["ghoul", "the Gravemaw"]]
			var mk: Array = marks[randi() % marks.size()]
			var c: Dictionary = main.people._slay(at, str(mk[0]), str(mk[1]), lv + 4) if main.people != null else {}
			if not c.is_empty():
				c["title"] = "Contract: %s" % c["title"]
				c["gold"] = int(int(c["gold"]) * 1.3)
				c["words"] = "%s. No witnesses, no questions. The coin is waiting." % mk[1]
			return c
		"purse", "ledger", "contraband":
			var want2: Array = {"purse": ["town", "city", "port"], "ledger": ["castle", "city"], "contraband": ["port"]}[k]
			var best2: Array = []
			var bd2 := 1e18
			for p in play._places:
				if not (p[1] in want2) or play._given.has(p[0]):
					continue
				var d2: float = at.distance_to(p[2])
				if d2 < 20.0 * T or d2 > 400.0 * T:
					continue
				if d2 < bd2:
					bd2 = d2
					best2 = p
			if best2.is_empty():
				return {}
			var plv2: int = play._region_level(int(best2[4]))
			var what: String = {"purse": "Lift a fat purse in %s after dark", "ledger": "Steal the steward's ledger in %s by night",
				"contraband": "Run contraband into %s after dark"}[k] % best2[0]
			return {"type": "reach", "night": true, "title": what, "place": best2[0], "target": best2[2],
				"radius": float(best2[3]) + 1.0 * T, "gold": 70 + int(bd2 / T * 0.4) + 12 * plv2, "xp": 30 + 10 * plv2}
		"hunt_undead":
			return play._hunt("skel" if randf() < 0.6 else "shade", 6 + randi() % 4, lv)
		"slay":
			for b in play.offers(at):
				if b["type"] == "slay":
					return b
			return {}
		"rift":
			return {"type": "rift", "title": "Seal a Gloam rift (they open at night)", "base": play.rifts,
				"gold": 60 + 12 * lv, "xp": 50 + 15 * lv}
		"beacon", "find_wild", "clear_crypt", "clear_dungeon", "cargo_port", "herbs":
			var want: Array = []
			match k:
				"beacon":
					want = ["beacon"]
				"find_wild":
					want = ["landmark", "lair", "shrine"]
				"clear_crypt":
					want = ["crypt"]
				"clear_dungeon":
					want = ["dungeon", "crypt"]
				"cargo_port":
					want = ["port"]
				"herbs":
					want = ["village", "town"]
			var best: Array = []
			var bd := 1e18
			for p in play._places:
				if not (p[1] in want) or play._given.has(p[0]):
					continue
				if k == "beacon" and play.visited.has(p[0]):
					continue
				if (k == "clear_crypt" or k == "clear_dungeon") and play.cleared.has(p[0]):
					continue
				if k == "find_wild" and play.visited.has(p[0]):
					continue
				var d: float = at.distance_to(p[2])
				if d < 20.0 * T or d > 400.0 * T:
					continue
				if d < bd:
					bd = d
					best = p
			if best.is_empty():
				return {}
			var plv: int = play._region_level(int(best[4]))
			var far := int(bd / T * 0.4)
			match k:
				"beacon":
					return {"type": "reach", "title": "Light the beacon %s" % best[0], "place": best[0], "target": best[2],
						"radius": 5.0 * T, "gold": 40 + far + 8 * plv, "xp": 30 + 10 * plv}
				"find_wild":
					return {"type": "find", "title": "Find %s" % best[0], "place": best[0], "target": best[2],
						"gold": 40 + far + 10 * plv, "xp": 30 + 10 * plv}
				"cargo_port", "herbs":
					var what := "cargo" if k == "cargo_port" else "herbs"
					return {"type": "reach", "title": "Carry %s to %s" % [what, best[0]], "place": best[0], "target": best[2],
						"radius": best[3] + 2.0 * T, "gold": 50 + far + 8 * plv, "xp": 25 + 8 * plv}
				_:
					return {"type": "clear", "title": "Clear %s (slay its keeper)" % best[0], "place": best[0], "target": best[2],
						"gold": 120 + far + 25 * plv, "xp": 80 + 25 * plv, "words": "Clear %s. Its keeper has troubled us long enough." % best[0]}
	return {}


## a bounty finished (play.gd): guild work and renown
func on_bounty(b: Dictionary) -> void:
	if main.get("solmere") != null:                  # Claude, 2026-12-10: Solmere's factions, the Lodge, its people's errands
		main.solmere.on_bounty(b)
	if main.get("lumen") != null:                    # Claude, 2026-12-10: and Lumenhollow's
		main.lumen.on_bounty(b)
	var g := str(b.get("guild", ""))
	if g != "" and g != "noble" and guilds.has(g):
		gpts[g] = int(gpts.get(g, 0)) + 1
		var r: int = guilds[g]
		if r + 1 < 4 and int(gpts[g]) >= GUILD_PTS[r + 1] and combat.level >= GUILD_LV[r + 1]:
			play._say("The %s will raise you to %s - talk to any %s." % [GUILDS[g]["name"], GUILDS[g]["ranks"][r + 1], GUILDS[g]["agent"].to_lower()])
	if b.has("renown"):
		add_renown(int(b["renown"]), "for the %s" % ("Crown" if g == "noble" else GUILDS[g]["name"] if GUILDS.has(g) else "land"))


# ------------------------------------------------------------------------------------------------ companions
func companion_menu(k: String) -> void:
	var c: Dictionary = COMPANIONS[k]
	met[k] = true
	var opts: Array = []
	opts.append_array(_lines(str(c["hello"]), Color(1.0, 0.92, 0.75)))
	opts.append(["%s  -  %s" % [c["name"], _role_words(str(c["role"]))], 0, false, "none", null, null, Color(0.9, 0.9, 1.0)])
	opts.append_array(_req_rows(c["req"]))
	opts.append(["Ask %s to join you" % str(c["name"]).get_slice(" ", 0), 0, _all_met(c["req"]), "call", func(): _recruit(k)])
	opts.append(["Leave", 0, true, "leave", null])
	play._open(str(c["name"]), opts)


func _role_words(r: String) -> String:
	return {"melee": "fights up close", "healer": "heals you, bolts of light", "archer": "arrows from afar",
		"tank": "heavy blows that throw foes back", "fast": "a quick spear", "hex": "curses that eat at foes"}.get(r, r)


func _recruit(k: String) -> void:
	_pay(COMPANIONS[k]["req"])
	recruited[k] = true
	if party.size() < 2:
		party.append(k)
	apply_party()
	add_renown(5)
	play._banner("%s JOINS YOU" % str(COMPANIONS[k]["name"]).to_upper(),
		"walking with you" if party.has(k) else "waiting for you - change your party with O")
	play.save_game()


## O: who walks with you (two at a time), and where the others are
func party_menu() -> void:
	var opts: Array = []
	for k in COMP_ORDER:
		var c: Dictionary = COMPANIONS[k]
		if recruited.has(k):
			var on: bool = party.has(k)
			opts.append(["%s %s  -  %s" % ["[with you]" if on else "[resting]", c["name"], _role_words(str(c["role"]))], 0, true,
				"call", func(): _toggle(k), null, Color(0.6, 1.0, 0.6) if on else Color(0.9, 0.88, 0.85)])
		elif met.has(k) or k in ["ione"]:
			var where: String = {"tavern": "the inn", "chapel": "the chapel", "smithy": "the smithy", "keep": "the castle's hall"}.get(str(c["at"]), str(c["at"]))
			opts.append(["[waiting] %s  -  at %s in %s" % [c["name"], where, c["home"]], 0, false, "none", null, null, Color(0.7, 0.68, 0.66)])
	var unknown := 0
	for k in COMP_ORDER:
		if not recruited.has(k) and not met.has(k) and k != "ione":
			unknown += 1
	if unknown > 0:
		opts.append(["%d more to meet - the locals in the inns talk about them" % unknown, 0, false, "none", null, null, Color(0.7, 0.68, 0.66)])
	if main.get("pets") != null:                     # Claude, 2026-12-10: and the pet at your heel
		opts.append(["Pets ...", 0, true, "call", func(): main.pets.menu(party_menu), null, Color(0.8, 0.95, 0.75)])
	if main.get("mounts") != null and main.mounts.ready_art():   # Claude, 2026-12-10: and the beast you ride
		opts.append(["Mounts ...", 0, true, "call", func(): main.mounts.menu(party_menu), null, Color(0.95, 0.85, 0.65)])
	opts.append(["Done", 0, true, "leave", null])
	play._open("Party - two walk with you", opts)


func _toggle(k: String) -> void:
	if party.has(k):
		party.erase(k)
	elif party.size() < 2:
		party.append(k)
	else:
		party[1] = k
	apply_party()
	party_menu()


## the two follower slots (main.pip on the left, main.ione on the right) take the party's faces and ways of fighting
func apply_party() -> void:
	var slots: Array = [main.pip, main.ione]
	for i in 2:
		var f = slots[i]
		if f == null:
			continue
		if i < party.size():
			var k: String = party[i]
			f.set_companion(k, str(COMPANIONS[k]["role"]))
			f.set_away(false)
		else:
			f.set_away(true)


# ------------------------------------------------------------------------------------------------ journal and saving
func journal_lines() -> Array:
	var out: Array = []
	out.append(["THE REALM", Color(1.0, 0.8, 0.45)])
	var nx := rank + 1
	out.append(["   %s   ·   renown %d%s" % [RANKS[rank][0], renown, ("   ·   next: %s at %d renown, level %d" % [RANKS[nx][0],
		int(RANKS[nx][1]), int(RANKS[nx][2])]) if nx < RANKS.size() else ""], Color(1.0, 0.95, 0.85)])
	var gl: Array = []
	for g in GUILD_ORDER:
		if guilds.has(g):
			gl.append("%s %s" % [GUILDS[g]["name"].get_slice(" ", 0), GUILDS[g]["ranks"][int(guilds[g])]])
	out.append(["   guilds: %s" % (", ".join(gl) if not gl.is_empty() else "none yet - a smith, a priest or an inn's guest will take you"),
		Color(1.0, 0.95, 0.85)])
	var ul: Array = []                           # Claude, 2026-12-07: the underworld, once you know of it
	for g in UNDER_ORDER:
		if guilds.has(g):
			ul.append("%s %s" % [GUILDS[g]["name"], GUILDS[g]["ranks"][int(guilds[g])]])
	if not ul.is_empty() or secret("hands"):
		out.append(["   the underworld: %s" % (", ".join(ul) if not ul.is_empty() else "the Gloam Hands meet in the dark streets by night"),
			Color(0.8, 0.7, 0.95)])
	var pl: Array = []
	for k in party:
		pl.append(str(COMPANIONS[k]["name"]).get_slice(" ", 0))
	out.append(["   party: %s   ·   companions %d / %d   (O)" % [", ".join(pl) if not pl.is_empty() else "alone", recruited.size(), COMP_ORDER.size()],
		Color(1.0, 0.95, 0.85)])
	var buffs: Array = []
	if meal != "":
		buffs.append("%s %d min" % [_meal_name(meal).to_lower(), int(ceil(meal_t / 60.0))])
	if rested_t > 0.0:
		buffs.append("well rested")
	if not buffs.is_empty():
		out.append(["   %s" % ", ".join(buffs), Color(0.75, 0.95, 0.6)])
	return out


func save_state() -> Dictionary:
	return {"renown": renown, "rank": rank, "guilds": guilds, "gpts": gpts, "recruited": recruited.keys(), "party": party,
		"met": met.keys(), "meal": meal, "meal_t": meal_t, "rested": rested_t, "undead": undead, "elites": elites,
		"secrets": secrets.keys(), "folk_work": folk_work.keys()}


func load_state(d: Dictionary) -> void:
	renown = int(d.get("renown", 0))
	rank = clampi(int(d.get("rank", 0)), 0, RANKS.size() - 1)
	guilds.clear()
	for g in d.get("guilds", {}):
		if GUILDS.has(str(g)):
			guilds[str(g)] = clampi(int(d["guilds"][g]), 0, 3)
	gpts.clear()
	for g in d.get("gpts", {}):
		gpts[str(g)] = int(d["gpts"][g])
	recruited.clear()
	for k in d.get("recruited", ["pip"]):
		if COMPANIONS.has(str(k)):
			recruited[str(k)] = true
	party.clear()
	for k in d.get("party", ["pip"]):
		if recruited.has(str(k)) and party.size() < 2:
			party.append(str(k))
	met.clear()
	for k in d.get("met", []):
		met[str(k)] = true
	meal = str(d.get("meal", ""))
	meal_t = float(d.get("meal_t", 0.0))
	rested_t = float(d.get("rested", 0.0))
	undead = int(d.get("undead", 0))
	elites = int(d.get("elites", 0))
	secrets.clear()                              # Claude, 2026-12-07
	for k in d.get("secrets", []):
		secrets[str(k)] = true
	folk_work.clear()
	for k in d.get("folk_work", []):
		folk_work[str(k)] = true


# ------------------------------------------------------------------------------------------------ the film
func film(what: String) -> void:
	match what:
		"inn":
			inn_menu(main._room_door[0] if not main._room_door.is_empty() else main.hero.global_position)
		"rooms":
			_rooms(14)
		"food":
			_food(3)
		"lord":
			renown = 160
			combat.level = maxi(combat.level, 12)
			play.bounties_done = maxi(play.bounties_done, 6)
			rank = 2
			lord_menu(main._room_door[0] if not main._room_door.is_empty() else main.hero.global_position)
		"guild":
			guild_menu("bell", main.hero.global_position)
		"party":
			recruited = {"pip": true, "ione": true, "kestrel": true, "tova": true}
			met = {"ashka": true, "nan": true}
			party = ["kestrel", "tova"]
			apply_party()
			party_menu()
		"companion":
			companion_menu("kestrel")
		"king":                                  # Claude, 2026-12-07
			rank = 4
			king_menu(main._room_door[0] if not main._room_door.is_empty() else main.hero.global_position)
		"journal":
			renown = 160
			rank = 2
			guilds = {"bell": 1, "lamp": 0}
			gpts = {"bell": 4, "lamp": 1}
			recruited = {"pip": true, "ione": true, "kestrel": true}
			party = ["pip", "kestrel"]
			meal = "stew"
			meal_t = 300.0
			apply_party()
			apply_perks()
			play._journal = true
