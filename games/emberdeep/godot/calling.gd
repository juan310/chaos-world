extends Node
## Claude, 2026-12-10: the five callings (Sir: "Five callings, hard classes"). A hero picks one calling and owns its
## skills: Sellsword (steel), Emberkin (fire), Lampwright (light), Nightwick (dusk), Ashbow (range). Each has eight
## skills, an ultimate and six passives (design/classes_and_action.md).
##   * a skill point comes with every level. A point learns a skill or raises its rank (5 ranks, +12% each; rank 5
##     also shortens the cooldown). At rank 3 a skill takes one of two twists that change how it works.
##   * four skills sit on Q E R F and the ultimate on C (the Skills page, charscreen.gd, key N).
##   * everyone can block with G; letting a blow land in the first moment of the block is a parry.
## This script holds what each skill is (DEF), what the hero has learnt (rank, twist, slots) and what each skill does
## when the hero's swing fires (fire / tick / landed), plus the things skills leave in the world: burning ground,
## traps, wards (zones), hounds and hawks (Pet), a decoy, a thrown hammer.
## The hero (hero.gd) runs the body's timing from act(id); combat.gd asks this script about every blow given and taken.

const STEEL := Color(1.0, 0.93, 0.78)
const FIRE := Color(1.0, 0.55, 0.18)
const LIGHT := Color(1.0, 0.95, 0.7)
const DUSK := Color(0.72, 0.5, 1.0)
const ASH := Color(0.86, 0.92, 0.72)
const BLOOD := Color(0.9, 0.25, 0.22)
const BASICS := ["a1", "a2", "a3", "h1", "h2", "da", "fin", "guard"]
const ORDER := ["sellsword", "emberkin", "lampwright", "nightwick", "ashbow"]
const PASSIVE_LV := [3, 6, 10, 15, 20, 25]
const GLOAM := ["shade", "banshee", "lich", "warden", "vampire", "ghoul", "zombie", "skel"]
const LEGACY := ["cleave", "charge", "firebolt", "wave"]
const KEYS := ["Q", "E", "R", "F", "C"]

const CALLINGS := {
	"sellsword": {"n": "Sellsword", "of": "steel", "lean": "Might and Vigor", "col": STEEL, "basic": "melee", "weapon": "",
		"d": "Sword, axe or greatblade. Stands in the middle of the fight and stays there.",
		"skills": ["cleave", "charge", "guardup", "sunder", "warcry", "whirlwind", "leap", "ironwill"], "ult": "laststand",
		"pas": [["Scarred", "Being hit gives 8 Ember."], ["Wide finish", "The third blow of the combo reaches further and wider."],
			["Thick hide", "You take a tenth less harm."], ["Quick heft", "Heavy blows charge a third faster."],
			["Strong stomach", "Potions heal a third more."], ["Pack mule", "+20 carry weight."]]},
	"emberkin": {"n": "Emberkin", "of": "fire", "lean": "Spirit", "col": FIRE, "basic": "bolt", "weapon": "staff",
		"d": "A lantern-staff that throws embers. Fragile, far-reaching, sets the screen on fire.",
		"skills": ["firebolt", "wave", "blink", "pyre", "meteor", "embershield", "firewall", "kindle"], "ult": "secondsun",
		"pas": [["Smoulder", "Ember comes back by itself."], ["Fuel", "Burning foes take 15% more harm."],
			["Cinders", "Foes you kill burst into flame."], ["Long reach", "Bolts fly a third further."],
			["Warm heart", "Each kill mends a little health."], ["Free spark", "One Firebolt in five costs nothing."]]},
	"lampwright": {"n": "Lampwright", "of": "light", "lean": "Vigor and Spirit", "col": LIGHT, "basic": "melee", "weapon": "mace",
		"d": "Mace and lantern. Protects, heals, and is the best friend a companion ever had.",
		"skills": ["bell", "mend", "bash", "beam", "wardlamp", "oath", "hammer", "sanctuary"], "ult": "dawnbreak",
		"pas": [["Shield arm", "One blow in eight is turned aside."], ["Shepherd", "Companions hit a fifth harder."],
			["Glow", "Healing also gives Ember."], ["Pilgrim", "Potions also give 20 Ember."],
			["Night watch", "You take 15% less harm at night."], ["Second breath", "Once in a while, a killing blow leaves you standing."]]},
	"nightwick": {"n": "Nightwick", "of": "dusk", "lean": "Agility", "col": DUSK, "basic": "melee", "weapon": "dagger",
		"d": "Daggers in the dark. Fast, hidden, deadly from behind, dead if caught.",
		"skills": ["shadowstep", "knives", "snuff", "hamstring", "caltrops", "mark", "flurry", "vanish"], "ult": "eclipse",
		"pas": [["Keen", "+5% critical chance."], ["Backstab", "Blows from behind do 30% more."],
			["Twin dash", "The dash is ready twice as soon."], ["Close shave", "A perfect dodge readies the dash and gives 20 Ember."],
			["Lingering", "Bleeding and poison last half again as long."], ["Dusk-foot", "Faster at night and under the ground."]]},
	"ashbow": {"n": "Ashbow", "of": "range", "lean": "Agility and Pack", "col": ASH, "basic": "arrow", "weapon": "bow",
		"d": "A bow, traps and a hound at heel. Kills things before they arrive, and carries the most.",
		"skills": ["aimed", "volley", "rollshot", "trap", "hound", "firearrow", "hawk", "barrage"], "ult": "stormash",
		"pas": [["Far sight", "Shots hit harder the further they fly."], ["Deep quiver", "+15 carry weight."],
			["Retrieve", "Each kill gives 6 Ember."], ["Kennel", "The hound bites harder and stays longer when you kill."],
			["Road-runner", "Faster on roads."], ["Quick hands", "Traps arm at once; you shoot faster."]]},
}

## n name, lv level to learn, cost Ember, cd seconds, d what it does, tw the two twists, act the body's timing
## (hero.gd: s startup, a active, r recovery, m damage x, reach, arc, kb, stop, lunge; rush = an invulnerable rush,
## free = may walk while it runs (x speed), tick = fires every so often while active, leap = a jump this far,
## pose = how the weapon is held), ic the sign on the button
const DEF := {
	# ---------------------------------------------------------------- the wanderer's old five (and the Sellsword's, the Emberkin's)
	"cleave": {"n": "Cleave", "lv": 1, "cost": 30.0, "cd": 3.5, "d": "A ring of steel around you.",
		"tw": [["Bleeding edge", "The cut bleeds for 4 s."], ["Wide arc", "A bigger ring that throws foes further."]],
		"act": {"s": 0.10, "a": 0.12, "r": 0.26, "m": 1.6, "reach": 86.0, "arc": 360.0, "kb": 220.0, "stop": 6, "lunge": 0.0}, "ic": ["arc", STEEL]},
	"charge": {"n": "Charge", "lv": 1, "cost": 25.0, "cd": 4.5, "d": "A rush through the foe; nothing can hurt you on the way.",
		"tw": [["Trample", "Foes you run through are stunned."], ["Second wind", "Each foe hit mends you."]],
		"act": {"s": 0.04, "a": 0.30, "r": 0.18, "m": 1.3, "reach": 30.0, "arc": 360.0, "kb": 260.0, "stop": 5, "lunge": 640.0, "fin": true, "rush": true, "pose": "thrust"}, "ic": ["chev", Color(0.75, 0.9, 1.0)]},
	"firebolt": {"n": "Firebolt", "lv": 1, "cost": 18.0, "cd": 0.9, "d": "A ball of fire that burns what it strikes.",
		"tw": [["Split", "Three bolts in a fan."], ["Pierce", "The bolt flies on through every foe."]],
		"act": {"s": 0.12, "a": 0.02, "r": 0.16, "m": 1.3, "reach": 0.0, "arc": 0.0, "kb": 90.0, "stop": 3, "lunge": 0.0, "pose": "cast"}, "ic": ["orb", FIRE]},
	"wave": {"n": "Flame Wave", "lv": 1, "cost": 40.0, "cd": 6.0, "d": "A ring of fire rolls out from you.",
		"tw": [["Twin wave", "A second ring follows the first."], ["Scorched earth", "The ground burns for 4 s."]],
		"act": {"s": 0.18, "a": 0.35, "r": 0.20, "m": 1.1, "reach": 150.0, "arc": 360.0, "kb": 220.0, "stop": 4, "lunge": 0.0, "fin": true, "pose": "plant",
			"hit": {"fire": true, "burn": 0.25}}, "ic": ["rings", FIRE]},
	"sunflare": {"n": "Sunflare", "lv": 1, "cost": 0.0, "cd": 45.0, "ult": true, "d": "The sun comes down where you stand.",
		"act": {"s": 0.45, "a": 0.10, "r": 0.40, "m": 4.0, "reach": 230.0, "arc": 360.0, "kb": 420.0, "stop": 10, "lunge": 0.0, "fin": true, "pose": "raise", "inv": true,
			"hit": {"fire": true, "poise": 70.0}}, "ic": ["sun", Color(1.0, 0.88, 0.45)]},
	# ---------------------------------------------------------------- Sellsword
	"guardup": {"n": "Guard", "lv": 4, "cost": 0.0, "cd": 0.0, "passive": true, "d": "Always on: your block (G) stops a blow whole and the parry is easier to time.",
		"tw": [["Riposte", "A parry strikes back at once."], ["Bulwark", "You block from every side."]], "ic": ["shield", STEEL]},
	"sunder": {"n": "Sunder", "lv": 8, "cost": 30.0, "cd": 6.0, "d": "An overhead blow that breaks any guard in one hit.",
		"tw": [["Shockwave", "A line of cracked earth runs on from the blow."], ["Execute", "Kills a foe under a fifth of its health."]],
		"act": {"s": 0.28, "a": 0.10, "r": 0.40, "m": 2.6, "reach": 80.0, "arc": 110.0, "kb": 220.0, "stop": 11, "lunge": 70.0, "fin": true,
			"hit": {"poise": 999.0, "crit": 0.15}}, "ic": ["down", STEEL]},
	"warcry": {"n": "War Cry", "lv": 12, "cost": 25.0, "cd": 16.0, "d": "Foes near you hit softer; you and your companions hit harder for 8 s.",
		"tw": [["Taunt", "Every foe turns on you, and stays weak longer."], ["Rally", "The cry also mends you."]],
		"act": {"s": 0.15, "a": 0.08, "r": 0.22, "m": 0.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["horn", Color(1.0, 0.6, 0.4)]},
	"whirlwind": {"n": "Whirlwind", "lv": 16, "cost": 15.0, "cd": 8.0, "d": "Spin and walk. Each turn of the blade costs Ember.",
		"tw": [["Pull", "The spin drags foes in."], ["Ember storm", "The spin burns."]],
		"act": {"s": 0.08, "a": 2.4, "r": 0.20, "m": 0.55, "reach": 0.0, "arc": 360.0, "kb": 90.0, "stop": 2, "lunge": 0.0, "free": 0.85, "tick": 0.24, "pose": "spin"}, "ic": ["spin", STEEL]},
	"leap": {"n": "Leap", "lv": 22, "cost": 30.0, "cd": 9.0, "d": "Jump to a spot and land with a ring that throws foes back.",
		"tw": [["Crater", "The landing leaves burning ground."], ["Twice", "A second leap is free."]],
		"act": {"s": 0.10, "a": 0.34, "r": 0.26, "m": 2.2, "reach": 0.0, "arc": 360.0, "kb": 260.0, "stop": 9, "lunge": 0.0, "leap": 240.0, "fin": true, "pose": "raise"}, "ic": ["jump", STEEL]},
	"ironwill": {"n": "Iron Will", "lv": 28, "cost": 35.0, "cd": 24.0, "d": "6 s: nothing staggers you and harm is halved.",
		"tw": [["Thorns", "Those who strike you are hurt."], ["Fury", "You swing faster too."]],
		"act": {"s": 0.10, "a": 0.05, "r": 0.12, "m": 0.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["star", Color(0.8, 0.85, 0.95)]},
	"laststand": {"n": "Last Stand", "lv": 1, "cost": 0.0, "cd": 60.0, "ult": true, "d": "6 s: you cannot fall, and every kill gives health back.",
		"act": {"s": 0.20, "a": 0.08, "r": 0.20, "m": 0.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise", "inv": true}, "ic": ["sun", Color(1.0, 0.45, 0.35)]},
	# ---------------------------------------------------------------- Emberkin
	"blink": {"n": "Blink", "lv": 4, "cost": 15.0, "cd": 5.0, "d": "Vanish and step out a short way off, leaving a burst of flame.",
		"tw": [["Afterimage", "A decoy stays behind and draws the foe."], ["Long step", "Twice as far."]],
		"act": {"s": 0.05, "a": 0.05, "r": 0.12, "m": 1.0, "reach": 0.0, "arc": 0.0, "kb": 120.0, "stop": 0, "lunge": 0.0, "pose": "cast"}, "ic": ["step", FIRE]},
	"pyre": {"n": "Pyre", "lv": 8, "cost": 25.0, "cd": 10.0, "d": "Plant a burning brand: it lights the dark, and burns and slows what comes near.",
		"tw": [["Tall pyre", "The brand throws bolts by itself."], ["Three brands", "Three, in a fan."]],
		"act": {"s": 0.14, "a": 0.05, "r": 0.18, "m": 0.25, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "plant"}, "ic": ["lamp", FIRE]},
	"meteor": {"n": "Meteor", "lv": 12, "cost": 40.0, "cd": 9.0, "d": "Mark a circle; a falling ember lands there a moment later.",
		"tw": [["Shower", "Five small ones."], ["Molten", "A burning pool stays."]],
		"act": {"s": 0.22, "a": 0.05, "r": 0.25, "m": 3.2, "reach": 0.0, "arc": 0.0, "kb": 200.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["down", FIRE]},
	"embershield": {"n": "Ember Shield", "lv": 16, "cost": 30.0, "cd": 18.0, "d": "A ring of sparks takes the next three blows and burns whoever struck.",
		"tw": [["Burst", "It explodes when the last spark goes."], ["Feed", "Each blow it takes gives Ember."]],
		"act": {"s": 0.10, "a": 0.05, "r": 0.12, "m": 0.6, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["shield", FIRE]},
	"firewall": {"n": "Fire Wall", "lv": 22, "cost": 40.0, "cd": 14.0, "d": "A wall of flame across the way you face.",
		"tw": [["Ring", "A circle of fire around you instead."], ["Walking wall", "The wall rolls forward."]],
		"act": {"s": 0.16, "a": 0.10, "r": 0.20, "m": 0.3, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "plant"}, "ic": ["wall", FIRE]},
	"kindle": {"n": "Kindle", "lv": 28, "cost": 0.0, "cd": 40.0, "d": "8 s: every spell costs nothing and comes back twice as fast.",
		"tw": [["Overheat", "Spells hit a third harder; you smoulder a little."], ["Share", "Your companions' blows burn too."]],
		"act": {"s": 0.10, "a": 0.05, "r": 0.12, "m": 0.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["star", FIRE]},
	"secondsun": {"n": "Second Sun", "lv": 1, "cost": 0.0, "cd": 70.0, "ult": true, "d": "A small sun hangs over the fight for 8 s and burns every foe in its light.",
		"act": {"s": 0.40, "a": 0.10, "r": 0.30, "m": 0.6, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise", "inv": true}, "ic": ["sun", FIRE]},
	# ---------------------------------------------------------------- Lampwright
	"bell": {"n": "Bell Toll", "lv": 1, "cost": 25.0, "cd": 5.0, "d": "A ring of sound: stuns small foes and shakes the guard of big ones.",
		"tw": [["Deep bell", "A longer stun."], ["Echo", "It rings twice."]],
		"act": {"s": 0.14, "a": 0.10, "r": 0.22, "m": 0.9, "reach": 0.0, "arc": 0.0, "kb": 120.0, "stop": 0, "lunge": 0.0, "pose": "plant"}, "ic": ["bell", LIGHT]},
	"mend": {"n": "Mend", "lv": 1, "cost": 30.0, "cd": 9.0, "d": "Heal yourself.",
		"tw": [["Slow glow", "Heals over 6 s, twice as much in all."], ["Cleanse", "Also lifts chill and wards you for 4 s."]],
		"act": {"s": 0.14, "a": 0.05, "r": 0.16, "m": 1.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["cross", Color(0.6, 1.0, 0.65)]},
	"bash": {"n": "Shield Bash", "lv": 4, "cost": 20.0, "cd": 5.0, "d": "A short rush that throws foes back.",
		"tw": [["Pin", "Foes thrown into a wall are hurt and stunned."], ["Reflect", "Sends arrows and bolts back."]],
		"act": {"s": 0.04, "a": 0.20, "r": 0.20, "m": 1.3, "reach": 34.0, "arc": 360.0, "kb": 420.0, "stop": 6, "lunge": 520.0, "rush": true, "pose": "thrust",
			"hit": {"poise": 30.0}}, "ic": ["chev", LIGHT]},
	"beam": {"n": "Beam", "lv": 8, "cost": 20.0, "cd": 9.0, "d": "A cone of light that burns; Gloam things take double.",
		"tw": [["Narrow", "Longer and stronger."], ["Blinding", "Foes in the light miss half their blows."]],
		"act": {"s": 0.12, "a": 1.6, "r": 0.15, "m": 0.5, "reach": 0.0, "arc": 60.0, "kb": 20.0, "stop": 1, "lunge": 0.0, "free": 0.3, "tick": 0.2, "pose": "cast"}, "ic": ["beam", LIGHT]},
	"wardlamp": {"n": "Ward Lamp", "lv": 12, "cost": 30.0, "cd": 16.0, "d": "Set down a lamp: for 6 s foes are thrown out of its circle.",
		"tw": [["Healing lamp", "Its light mends you."], ["Searing lamp", "Its light burns."]],
		"act": {"s": 0.14, "a": 0.05, "r": 0.18, "m": 0.3, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "plant"}, "ic": ["lamp", LIGHT]},
	"oath": {"n": "Oath", "lv": 16, "cost": 30.0, "cd": 28.0, "d": "10 s: you and your companions hit a quarter harder, and you take less harm.",
		"tw": [["Whole party", "Companions hit harder still."], ["Vengeance", "Light strikes whoever hits you."]],
		"act": {"s": 0.12, "a": 0.05, "r": 0.14, "m": 1.5, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["star", LIGHT]},
	"hammer": {"n": "Hammer of Dawn", "lv": 22, "cost": 30.0, "cd": 7.0, "d": "A thrown hammer of light that comes back to the hand.",
		"tw": [["Chain", "It jumps from foe to foe."], ["Ground slam", "It lands and bursts."]],
		"act": {"s": 0.14, "a": 0.05, "r": 0.20, "m": 1.8, "reach": 0.0, "arc": 0.0, "kb": 160.0, "stop": 0, "lunge": 0.0, "pose": "cast"}, "ic": ["hammer", LIGHT]},
	"sanctuary": {"n": "Sanctuary", "lv": 28, "cost": 45.0, "cd": 40.0, "d": "5 s: a circle of light where you cannot fall, and mend.",
		"tw": [["Wide", "A much bigger circle."], ["Wrath", "Foes inside burn."]],
		"act": {"s": 0.16, "a": 0.05, "r": 0.20, "m": 0.3, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "plant"}, "ic": ["dome", LIGHT]},
	"dawnbreak": {"n": "Dawnbreak", "lv": 1, "cost": 0.0, "cd": 75.0, "ult": true, "d": "Full daylight: every foe in sight is stunned and burned, and you are healed.",
		"act": {"s": 0.40, "a": 0.10, "r": 0.30, "m": 1.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise", "inv": true}, "ic": ["sun", LIGHT]},
	# ---------------------------------------------------------------- Nightwick
	"shadowstep": {"n": "Shadowstep", "lv": 1, "cost": 20.0, "cd": 5.0, "d": "Appear behind the nearest foe; your next blow is a sure critical.",
		"tw": [["Chain step", "Step through three foes, cutting each."], ["Smoke", "Leaves a cloud that hides you."]],
		"act": {"s": 0.03, "a": 0.04, "r": 0.10, "m": 1.2, "reach": 0.0, "arc": 0.0, "kb": 40.0, "stop": 0, "lunge": 0.0, "pose": "thrust"}, "ic": ["step", DUSK]},
	"knives": {"n": "Fan of Knives", "lv": 1, "cost": 22.0, "cd": 4.0, "d": "A spray of blades in front of you.",
		"tw": [["Full circle", "All the way round."], ["Venom", "The blades poison."]],
		"act": {"s": 0.08, "a": 0.04, "r": 0.16, "m": 0.5, "reach": 0.0, "arc": 0.0, "kb": 40.0, "stop": 0, "lunge": 0.0, "pose": "cast"}, "ic": ["fan", DUSK]},
	"snuff": {"n": "Snuff", "lv": 4, "cost": 20.0, "cd": 14.0, "d": "Put out your light: foes lose you for 4 s, and your first blow from the dark does triple.",
		"tw": [["Long dark", "Twice as long."], ["Pickpocket", "That first blow shakes gold loose."]],
		"act": {"s": 0.06, "a": 0.04, "r": 0.10, "m": 0.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["moon", DUSK]},
	"hamstring": {"n": "Hamstring", "lv": 8, "cost": 18.0, "cd": 5.0, "d": "A low cut: the foe is slowed and bleeds.",
		"tw": [["Cripple", "It cannot act for 2 s."], ["Spread", "A wide cut that catches those beside it."]],
		"act": {"s": 0.08, "a": 0.08, "r": 0.20, "m": 1.4, "reach": 62.0, "arc": 100.0, "kb": 80.0, "stop": 5, "lunge": 120.0}, "ic": ["arc", BLOOD]},
	"caltrops": {"n": "Caltrops", "lv": 12, "cost": 22.0, "cd": 10.0, "d": "Scatter spikes: foes crossing them are slowed and hurt.",
		"tw": [["Fire caltrops", "They burn."], ["Snare", "The first step roots a foe."]],
		"act": {"s": 0.08, "a": 0.04, "r": 0.16, "m": 0.25, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "cast"}, "ic": ["trap", DUSK]},
	"mark": {"n": "Mark", "lv": 16, "cost": 15.0, "cd": 12.0, "d": "Mark a foe: it takes 40% more harm for 8 s. If it dies the mark jumps.",
		"tw": [["Bounty", "A marked kill drops gold."], ["Doom", "The mark bursts when it ends."]],
		"act": {"s": 0.06, "a": 0.04, "r": 0.10, "m": 3.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "cast"}, "ic": ["mark", Color(1.0, 0.4, 0.8)]},
	"flurry": {"n": "Flurry", "lv": 22, "cost": 35.0, "cd": 9.0, "d": "Six cuts in half a second, passing through the foe unharmed.",
		"tw": [["Ten cuts", "Ten."], ["Sharp", "Each cut is far likelier to be critical."]],
		"act": {"s": 0.05, "a": 0.50, "r": 0.20, "m": 0.55, "reach": 0.0, "arc": 360.0, "kb": 20.0, "stop": 1, "lunge": 330.0, "rush": true, "tick": 0.085, "pose": "spin"}, "ic": ["spin", DUSK]},
	"vanish": {"n": "Vanish", "lv": 28, "cost": 30.0, "cd": 35.0, "d": "Leave the fight: foes forget you, health mends, other skills are ready again.",
		"tw": [["Ambush", "Your next skill is free and does double."], ["Daze", "Foes near you are stunned as you go."]],
		"act": {"s": 0.06, "a": 0.04, "r": 0.10, "m": 0.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["moon", Color(0.6, 0.6, 0.75)]},
	"eclipse": {"n": "Eclipse", "lv": 1, "cost": 0.0, "cd": 70.0, "ult": true, "d": "5 s of darkness: they cannot see you, and every blow is a critical.",
		"act": {"s": 0.30, "a": 0.08, "r": 0.20, "m": 0.0, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise", "inv": true}, "ic": ["moon", DUSK]},
	# ---------------------------------------------------------------- Ashbow
	"aimed": {"n": "Aimed Shot", "lv": 1, "cost": 20.0, "cd": 3.5, "d": "Draw, hold, loose: one hard arrow that flies far.",
		"tw": [["Pierce", "It flies on through every foe."], ["Pin", "It nails the foe to the spot."]],
		"act": {"s": 0.50, "a": 0.04, "r": 0.20, "m": 2.8, "reach": 0.0, "arc": 0.0, "kb": 220.0, "stop": 0, "lunge": 0.0, "pose": "cast"}, "ic": ["arrow", ASH]},
	"volley": {"n": "Volley", "lv": 1, "cost": 24.0, "cd": 4.5, "d": "Five arrows in a fan.",
		"tw": [["Rain", "They fall on a circle instead."], ["Ricochet", "Each arrow skips on to a second foe."]],
		"act": {"s": 0.12, "a": 0.04, "r": 0.18, "m": 0.7, "reach": 0.0, "arc": 0.0, "kb": 60.0, "stop": 0, "lunge": 0.0, "pose": "cast"}, "ic": ["fan", ASH]},
	"rollshot": {"n": "Roll Shot", "lv": 4, "cost": 18.0, "cd": 4.5, "d": "Roll clear, and shoot as you come out of it.",
		"tw": [["Twice", "Two shots."], ["Smoke roll", "You come out of it unseen."]],
		"act": {"s": 0.02, "a": 0.20, "r": 0.16, "m": 1.6, "reach": 0.0, "arc": 0.0, "kb": 120.0, "stop": 0, "lunge": 520.0, "rush": true, "pose": "thrust"}, "ic": ["chev", ASH]},
	"trap": {"n": "Snare Trap", "lv": 8, "cost": 20.0, "cd": 8.0, "d": "Set a trap at your feet: the first foe to step in it is rooted.",
		"tw": [["Bear trap", "It bites hard and the wound bleeds."], ["Three traps", "Three, in a fan."]],
		"act": {"s": 0.12, "a": 0.04, "r": 0.16, "m": 0.8, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "plant"}, "ic": ["trap", ASH]},
	"hound": {"n": "Hound", "lv": 12, "cost": 35.0, "cd": 30.0, "d": "Call an ash-hound that fights beside you for 20 s.",
		"tw": [["Pack", "Two smaller hounds."], ["Guard dog", "It stays by you and throws foes back."]],
		"act": {"s": 0.14, "a": 0.05, "r": 0.16, "m": 0.6, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["paw", ASH]},
	"firearrow": {"n": "Fire Arrows", "lv": 16, "cost": 25.0, "cd": 16.0, "d": "Your next five shots burn and burst.",
		"tw": [["Frost arrows", "They chill, then freeze."], ["Storm arrows", "Lightning jumps from the foe they strike."]],
		"act": {"s": 0.08, "a": 0.04, "r": 0.10, "m": 0.6, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["arrow", FIRE]},
	"hawk": {"n": "Hawk", "lv": 22, "cost": 30.0, "cd": 26.0, "d": "A hawk marks every foe in sight and harries the strongest for 12 s.",
		"tw": [["Dive", "One heavy strike instead."], ["Scout", "It also finds the nearest chest."]],
		"act": {"s": 0.12, "a": 0.05, "r": 0.14, "m": 0.5, "reach": 0.0, "arc": 0.0, "kb": 0.0, "stop": 0, "lunge": 0.0, "pose": "raise"}, "ic": ["bird", ASH]},
	"barrage": {"n": "Barrage", "lv": 28, "cost": 30.0, "cd": 16.0, "d": "Plant your feet: three seconds of arrows as fast as the string allows.",
		"tw": [["Walking barrage", "You may walk as you shoot."], ["Explosive tips", "Each arrow bursts."]],
		"act": {"s": 0.10, "a": 3.0, "r": 0.20, "m": 0.45, "reach": 0.0, "arc": 0.0, "kb": 30.0, "stop": 1, "lunge": 0.0, "free": 0.0, "tick": 0.11, "pose": "cast"}, "ic": ["fan", Color(1.0, 0.8, 0.5)]},
	"stormash": {"n": "Storm of Ash", "lv": 1, "cost": 0.0, "cd": 70.0, "ult": true, "d": "Arrows fall across the whole fight for 4 s.",
		"act": {"s": 0.35, "a": 0.10, "r": 0.25, "m": 0.9, "reach": 0.0, "arc": 0.0, "kb": 60.0, "stop": 0, "lunge": 0.0, "pose": "raise", "inv": true}, "ic": ["sun", ASH]},
}

var play
var main
var combat
var hero
# what the hero is and has learnt
var id := ""                           # the calling ("" = none yet: the wanderer's old five)
var sp := 0                            # skill points not spent
var rank := {}                         # skill -> 1..5
var twist := {}                        # skill -> 1 or 2
var slots: Array = ["cleave", "charge", "firebolt", "wave"]
var ult := "sunflare"
var ask_twist := ""                    # a skill at rank 3 waiting for its twist to be chosen
# the fight
var cds := {}                          # skill -> seconds left
var buffs := {}                        # name -> seconds left
var charges := {}                      # name -> how many left
var zones: Array = []
var pets: Array = []
var _layer: Node2D
var _free_next := {}
var _leap_twice := false
var _lantern_was := true
var _dodge_cd := 0.0
var _breath_cd := 0.0
var _guard_cd := 0.0
var _regen := 0.0
var _spin := 0.0
var _bashed: Array = []
var _cinder := false
var _hot := 0.0
var _arrow_kind := 0


func setup(p) -> void:
	play = p
	main = p.main
	combat = p.combat
	hero = p.hero
	combat.calling = self
	for k in DEF:
		cds[k] = 0.0
	var zl := ZoneLayer.new()
	zl.c = self
	zl.z_index = -7
	_layer = zl
	combat.add_child(zl)


# ------------------------------------------------------------------------------------------------ what the hero has learnt
func save_state() -> Dictionary:
	return {"id": id, "sp": sp, "rank": rank, "twist": twist, "slots": slots, "ult": ult}


func load_state(d) -> void:
	if not (d is Dictionary):
		return
	id = str(d.get("id", ""))
	if id != "" and not CALLINGS.has(id):
		id = ""
	sp = int(d.get("sp", 0))
	rank = {}
	twist = {}
	if d.get("rank") is Dictionary:
		for k in d["rank"]:
			if DEF.has(k):
				rank[k] = clampi(int(d["rank"][k]), 1, 5)
	if d.get("twist") is Dictionary:
		for k in d["twist"]:
			if DEF.has(k):
				twist[k] = clampi(int(d["twist"][k]), 1, 2)
	if id != "":
		var sk: Array = CALLINGS[id]["skills"]
		slots = []
		for s in d.get("slots", []):
			slots.append(str(s) if (str(s) in sk and rank.has(str(s)) and not DEF[str(s)].get("passive", false)) else "")
		while slots.size() < 4:
			slots.append("")
		slots = slots.slice(0, 4)
		ult = str(CALLINGS[id]["ult"])
	_look()


## take a calling. The two skills of level 1 come with it; every level so far is a skill point to spend.
func choose(which: String, refund := true) -> void:
	if not CALLINGS.has(which):
		return
	id = which
	var c: Dictionary = CALLINGS[which]
	rank = {}
	twist = {}
	ask_twist = ""
	slots = ["", "", "", ""]
	var n := 0
	for s in c["skills"]:
		if int(DEF[s]["lv"]) <= 1:
			rank[s] = 1
			slots[n] = s
			n += 1
	ult = str(c["ult"])
	if refund:
		sp = maxi(0, int(combat.level) - 1)
	for k in cds:
		cds[k] = 0.0
	_end_all()
	_look()


## the calling's weapon in the hand (a staff, a bow, a dagger, a mace), or what the loot gives
func _look() -> void:
	if play != null and play.loot != null and hero != null:
		hero.set_weapon(play.loot.worn.get("weapon", {}))


func weapon_look(kind: String) -> String:
	if id == "":
		return kind
	var w: String = CALLINGS[id]["weapon"]
	return w if w != "" else kind


func basic() -> String:
	return str(CALLINGS[id]["basic"]) if id != "" else "melee"


func title() -> String:
	return str(CALLINGS[id]["n"]) if id != "" else "Wanderer"


func skills() -> Array:
	return CALLINGS[id]["skills"] if id != "" else LEGACY


func bar() -> Array:
	return [slots[0], slots[1], slots[2], slots[3], ult]


func R(s: String) -> int:
	if id == "":
		return 1 if (s in LEGACY or s == "sunflare") else 0
	if DEF.has(s) and DEF[s].get("ult", false):
		return 1 if s == ult else 0
	return int(rank.get(s, 0))


func tw(s: String) -> int:
	return int(twist.get(s, 0))


## how much stronger a skill is for its rank
func pw(s: String) -> float:
	return 1.0 + 0.12 * float(maxi(0, R(s) - 1))


## passive n (0..5) of calling c is awake
func P(c: String, n: int) -> bool:
	return id == c and combat != null and int(combat.level) >= PASSIVE_LV[n]


func can_learn(s: String) -> String:
	if id == "" or not (s in CALLINGS[id]["skills"]):
		return "Not of your calling"
	if R(s) >= 5:
		return "At its highest rank"
	if int(combat.level) < int(DEF[s]["lv"]):
		return "Needs level %d" % int(DEF[s]["lv"])
	if ask_twist != "":
		return "Choose a twist first"
	if sp <= 0:
		return "No skill points - each level brings one"
	return ""


func learn(s: String) -> bool:
	if can_learn(s) != "":
		return false
	sp -= 1
	rank[s] = R(s) + 1
	if rank[s] == 1 and not DEF[s].get("passive", false):
		for i in 4:                               # a new skill takes the first empty place on the bar
			if slots[i] == "":
				slots[i] = s
				break
	if rank[s] == 3 and DEF[s].has("tw") and not twist.has(s):
		ask_twist = s
	return true


func pick_twist(n: int) -> void:
	if ask_twist == "" or n < 1 or n > 2:
		return
	twist[ask_twist] = n
	ask_twist = ""


## put a learnt skill on Q E R F (0..3); the skill that was there changes places with it
func assign(s: String, slot: int) -> bool:
	if slot < 0 or slot > 3 or R(s) <= 0 or DEF[s].get("passive", false) or DEF[s].get("ult", false):
		return false
	var was: int = slots.find(s)
	var other: String = slots[slot]
	slots[slot] = s
	if was >= 0 and was != slot:
		slots[was] = other
	return true


func spent() -> int:
	var n := 0
	for k in rank:
		n += int(rank[k])
	return n


# ------------------------------------------------------------------------------------------------ cost and cooldown
func cost(s: String) -> float:
	if not DEF.has(s) or DEF[s].get("ult", false):
		return 0.0
	if buffs.has("kindle") or _free_next.get(s, false) or buffs.has("ambush"):
		return 0.0
	return float(DEF[s]["cost"])


func cd_full(s: String) -> float:
	if not DEF.has(s):
		return 1.0
	return maxf(0.2, float(DEF[s]["cd"]) * maxf(0.6, 1.0 - 0.01 * float(combat.stats["spirit"])) * (0.8 if R(s) >= 5 else 1.0))


func cd_left(s: String) -> float:
	return float(cds.get(s, 0.0))


func can_use(s: String) -> bool:
	if s == "" or not DEF.has(s) or R(s) <= 0 or DEF[s].get("passive", false):
		return false
	if cd_left(s) > 0.0:
		return false
	if DEF[s].get("ult", false):
		return combat.sun >= 100.0
	return combat.ember >= cost(s)


func why_not(s: String) -> String:
	if s == "" or not DEF.has(s) or R(s) <= 0:
		return "No skill there (N)"
	if cd_left(s) > 0.0:
		return "Not ready"
	if DEF[s].get("ult", false):
		return "Sun not full"
	return "No Ember"


func spend(s: String) -> void:
	cds[s] = cd_full(s)
	if DEF[s].get("ult", false):
		combat.sun = 0.0
		combat.awaken()
		return
	var c := cost(s)
	if s == "firebolt" and P("emberkin", 5) and randf() < 0.2:
		c = 0.0
		combat.number(hero.global_position + Vector2(0, -78), "free spark", FIRE, false)
	combat.ember -= c
	_free_next.erase(s)


# ------------------------------------------------------------------------------------------------ the body's timing
## the hero's act for a skill, with its rank and twist worked in
func act(s: String) -> Dictionary:
	var d: Dictionary = (DEF[s]["act"] as Dictionary).duplicate(true)
	d["m"] = float(d["m"]) * pw(s)
	var t := tw(s)
	var hit: Dictionary = d.get("hit", {})
	hit["id"] = s
	match s:
		"cleave":
			if t == 1:
				hit["cond"] = {"bleed": [_dot_sec(4.0), 0.15]}
			elif t == 2:
				d["reach"] = float(d["reach"]) * 1.35
				d["kb"] = float(d["kb"]) * 1.4
		"charge":
			if t == 1:
				hit["cond"] = {"stun": [1.2]}
		"hamstring":
			hit["cond"] = {"slow": [4.0, 0.5], "bleed": [_dot_sec(4.0), 0.12]}
			if t == 1:
				hit["cond"]["stun"] = [2.0]
			elif t == 2:
				d["arc"] = 220.0
				d["reach"] = 82.0
		"flurry":
			if t == 1:
				d["a"] = 0.85
		"barrage":
			if t == 1:
				d["free"] = 0.5
	d["hit"] = hit
	if buffs.has("ambush") and not d.has("tick"):
		d["m"] = float(d["m"]) * 2.0
	var k := tempo()
	if k != 1.0:
		d["s"] = float(d["s"]) * k
		d["r"] = float(d["r"]) * k
	return d


## how long the hero's own blows take (Fury and a dagger are quicker, an axe slower)
func tempo() -> float:
	return 0.77 if (buffs.has("ironwill") and tw("ironwill") == 2) else 1.0


func _dot_sec(sec: float) -> float:
	return sec * (1.5 if P("nightwick", 4) else 1.0)


## the plain blows (a1 a2 a3, heavy, dash blow): each weapon swings its own way, and a staff or bow shoots
func basic_act(a: String, base: Dictionary) -> Dictionary:
	var d: Dictionary = base.duplicate(true)
	var hit: Dictionary = {}
	var kind: String = hero.weapon_kind() if hero != null else "sword"
	var k := tempo()
	if basic() != "melee" and a != "fin":
		d["shot"] = true
		d["reach"] = 0.0
		d["lunge"] = 0.0
		if P("ashbow", 5):
			k *= 0.85
	else:
		match kind:
			"axe":                                   # two heavy chops and an overhead
				k *= 1.25
				d["m"] = float(d["m"]) * (1.3 if a != "a3" else 1.45)
				d["kb"] = float(d["kb"]) * 1.2
			"mace":                                  # slow blows that shake a guard; the third stuns
				k *= 1.2
				d["m"] = float(d["m"]) * 1.15
				hit["poise_x"] = 1.7
				if a == "a3":
					hit["cond"] = {"stun": [1.0]}
			"glaive":                                # long thrusts, a sweep to end
				d["reach"] = float(d["reach"]) * 1.32
				if a in ["a1", "a2"]:
					d["arc"] = 64.0
				elif a == "a3":
					d["arc"] = 230.0
			"falchion":                              # fast cuts that bleed
				k *= 0.84
				d["m"] = float(d["m"]) * 0.88
				hit["cond"] = {"bleed": [_dot_sec(3.0), 0.1]}
			"warpick":                               # an armour-breaker
				hit["poise_x"] = 2.2
				hit["pierce_armor"] = true
			"dagger":                                # quick and sharp
				k *= 0.72
				d["m"] = float(d["m"]) * 0.8
				d["reach"] = float(d["reach"]) * 0.9
				hit["crit"] = 0.08
	if a == "a3" and P("sellsword", 1):
		d["reach"] = float(d["reach"]) * 1.25
		d["arc"] = maxf(float(d["arc"]), 220.0)
	if k != 1.0:
		d["s"] = float(d["s"]) * k
		d["a"] = float(d["a"]) * minf(k, 1.0) if d.has("shot") else float(d["a"])
		d["r"] = float(d["r"]) * k
	d["hit"] = hit
	return d


## a staff's ember or a bow's arrow, for a plain blow
func basic_shot(a: String, center: Vector2, aim: Vector2) -> void:
	var m: float = {"a1": 0.85, "a2": 0.85, "a3": 1.5, "da": 1.1, "h1": 2.1, "h2": 3.1}.get(a, 0.85)
	var bow := basic() == "arrow"
	var o := {"mult": m, "kb": 60.0 if m < 1.4 else 200.0, "stop": 3 if m < 1.4 else 7, "poise": 8.0 if m < 1.4 else 30.0, "id": a}
	if a in ["h1", "h2"]:
		o["crit"] = 0.15 if a == "h1" else 0.3
	if bow:
		o["arrow"] = true
		o["pierce"] = a in ["a3", "h1", "h2"]
		o["life"] = 0.9
		_arrow_charge(o)
		combat.streaks(center, aim, 34.0, ASH, 3)
		combat.bolt(center + aim * 14.0, aim, 780.0, 0.0, true, ASH if not o.has("tint") else o["tint"], o)
	else:
		o["fire"] = true
		o["burn"] = 0.2 if m < 1.4 else 0.35
		o["life"] = 0.8 * (1.3 if P("emberkin", 3) else 1.0)
		if a == "h2":
			o["on_hit"] = func(p: Vector2, _d: Vector2): _blast(p, 70.0, 1.2, {"fire": true, "burn": 0.3})
		combat.bloom(center + aim * 18.0, 16.0, FIRE, 0.15)
		combat.bolt(center + aim * 16.0, aim, 500.0, 0.0, true, FIRE, o)
	if a == "a3" and not bow:                     # the third ember splits
		for sgn in [-1.0, 1.0]:
			var o2: Dictionary = o.duplicate()
			o2["mult"] = 0.6
			combat.bolt(center + aim * 16.0, aim.rotated(0.22 * sgn), 500.0, 0.0, true, FIRE, o2)


## Fire / Frost / Storm arrows: the next shots carry it
func _arrow_charge(o: Dictionary) -> void:
	if int(charges.get("arrows", 0)) <= 0:
		return
	charges["arrows"] = int(charges["arrows"]) - 1
	var m := 0.6 * pw("firearrow")
	match _arrow_kind:
		0:
			o["fire"] = true
			o["burn"] = 0.3
			o["tint"] = FIRE
			o["on_hit"] = func(p: Vector2, _d: Vector2): _blast(p, 50.0, m, {"fire": true})
		1:
			o["tint"] = Color(0.7, 0.9, 1.0)
			o["cond"] = {"chill": [3.0]}
		2:
			o["tint"] = Color(0.8, 0.8, 1.0)
			o["cond"] = {"shock": [4.0]}
			o["on_hit"] = func(p: Vector2, _d: Vector2): _chain(p, 2, 150.0, m, {})


# ------------------------------------------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	if combat == null or hero == null:
		return
	var cdk := 2.0 if buffs.has("kindle") else 1.0
	for k in cds:
		if float(cds[k]) > 0.0:
			cds[k] = maxf(0.0, float(cds[k]) - delta * cdk)
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_breath_cd = maxf(0.0, _breath_cd - delta)
	_guard_cd = maxf(0.0, _guard_cd - delta)
	for k in buffs.keys():
		buffs[k] = float(buffs[k]) - delta
		if float(buffs[k]) <= 0.0:
			buffs.erase(k)
			_buff_ended(k)
	if buffs.has("snuff") or buffs.has("eclipse"):
		combat.hidden_t = maxf(combat.hidden_t, 0.2)
	if combat.hp > 0.0:
		_regen += delta
		if _regen >= 0.5:
			_regen -= 0.5
			if P("emberkin", 0):
				combat.ember = minf(100.0, combat.ember + 1.0)
			if buffs.has("hot"):
				combat.heal(combat.hp_max * _hot * 0.5)
			if buffs.has("kindle") and tw("kindle") == 1 and combat.hp > combat.hp_max * 0.05:
				combat.hp -= combat.hp_max * 0.005
	if buffs.has("reflect"):
		var c: Vector2 = hero.global_position + Vector2(0, -24)
		for b in get_tree().get_nodes_in_group("foe_bolts"):
			if is_instance_valid(b) and (b as Node2D).position.distance_to(c) < 60.0:
				_turn_bolt(b)
	_run_zones(delta)
	for i in range(pets.size() - 1, -1, -1):
		if not is_instance_valid(pets[i]):
			pets.remove_at(i)


func buff(n: String, sec: float) -> void:
	buffs[n] = maxf(float(buffs.get(n, 0.0)), sec)


func _buff_ended(n: String) -> void:
	match n:
		"snuff":
			hero.lantern = _lantern_was
		"shield":
			charges["shield"] = 0
		"arrows":
			charges["arrows"] = 0


func _end_all() -> void:
	for k in buffs.keys():
		buffs.erase(k)
		_buff_ended(k)
	charges.clear()
	zones.clear()
	for p in pets:
		if is_instance_valid(p):
			p.queue_free()
	pets.clear()


## how fast the hero walks for the calling's passives
func move_mul(on_road: bool) -> float:
	var m := 1.0
	if P("ashbow", 4) and on_road:
		m *= 1.1
	if P("nightwick", 5) and (main == null or main.get("_dun") != null or _night()):
		m *= 1.12
	return m


func _night() -> bool:
	if main == null:
		return false
	var t: float = float(main.get("day_t")) if main.get("day_t") != null else 0.5
	return t > 0.78 or t < 0.22


func crit_plus() -> float:
	return 0.05 if P("nightwick", 0) else 0.0


func carry_plus() -> float:
	return (20.0 if P("sellsword", 5) else 0.0) + (15.0 if P("ashbow", 1) else 0.0)


func heavy_rate() -> float:
	return 1.3 if P("sellsword", 3) else 1.0


func dash_cd_mul() -> float:
	return 0.5 if P("nightwick", 2) else 1.0


func potion_mul() -> float:
	return 1.3 if P("sellsword", 4) else 1.0


func on_potion() -> void:
	if P("lampwright", 3):
		combat.ember = minf(100.0, combat.ember + 20.0)


# ------------------------------------------------------------------------------------------------ helpers
func _o(mult: float, extra := {}) -> Dictionary:
	var o := {"mult": mult, "kb": 80.0, "stop": 3, "skill": true, "once": {}}
	for k in extra:
		o[k] = extra[k]
	return o


## harm in a circle on the ground
func _hit(at: Vector2, r: float, mult: float, extra := {}) -> int:
	return combat.hit_arc(at + Vector2(0, -8), Vector2.RIGHT, r, 360.0, _o(mult, extra))


## a burst: the picture and the harm
func _blast(at: Vector2, r: float, mult: float, extra := {}) -> void:
	combat.explode(at, FIRE if extra.get("fire", false) else LIGHT, r * 0.6)
	combat.ring(at, r, FIRE if extra.get("fire", false) else LIGHT, 0.3, 5.0, 0.3)
	extra["quiet"] = true
	_hit(at, r, mult, extra)


func _foes(at: Vector2, r: float) -> Array:
	var out: Array = []
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and combat.in_ellipse(at, e.global_position, r + e.radius):
			out.append(e)
	return out


func _nearest(at: Vector2, r: float, dir := Vector2.ZERO, arc := 360.0, skip := {}):
	var best = null
	var bd := r
	for e in combat.enemies:
		if not is_instance_valid(e) or e.dead or skip.has(e):
			continue
		var to: Vector2 = e.global_position - at
		var d := to.length()
		if d >= bd:
			continue
		if arc < 359.0 and dir != Vector2.ZERO and d > 30.0 and absf(rad_to_deg(dir.angle_to(to))) > arc * 0.5:
			continue
		bd = d
		best = e
	return best


func _strongest(at: Vector2, r: float):
	var best = null
	var bh := 0.0
	for e in _foes(at, r):
		if e.hp > bh:
			bh = e.hp
			best = e
	return best


func _blocked(p: Vector2) -> bool:
	return hero.world != null and hero.world.is_blocked(p)


## the furthest free spot along dir, up to dist
func _free_spot(from: Vector2, dir: Vector2, dist: float) -> Vector2:
	var d := dist
	while d > 12.0:
		if not _blocked(from + dir * d):
			return from + dir * d
		d -= 16.0
	return from


func after(sec: float, fn: Callable) -> void:
	get_tree().create_timer(sec, false).timeout.connect(fn)


## lightning that jumps from a spot to the nearest foes
func _chain(at: Vector2, n: int, r: float, mult: float, seen: Dictionary) -> void:
	var from := at
	for i in n:
		var e = _nearest(from, r, Vector2.ZERO, 360.0, seen)
		if e == null:
			return
		seen[e] = true
		var to: Vector2 = e.global_position + Vector2(0, -e.body_h * 0.5)
		combat.streaks(from, (to - from).normalized(), from.distance_to(to), Color(0.8, 0.85, 1.0), 4)
		combat.bloom(to, 24.0, Color(0.8, 0.85, 1.0), 0.2)
		combat.dot(e, combat.hero_damage() * mult, Color(0.8, 0.85, 1.0))
		from = to


func _turn_bolt(b) -> void:
	b.by_hero = true
	b.vel = -b.vel * 1.3
	b.life = 1.2
	b.opts = {"mult": 1.6, "skill": true, "kb": 120.0, "stop": 4}
	b.remove_from_group("foe_bolts")
	combat.sparks(b.position, b.vel.normalized(), LIGHT, 8, 1.0)


func _say(t: String, col: Color) -> void:
	combat.number(hero.global_position + Vector2(0, -86), t, col, true)


func _zone(z: Dictionary) -> Dictionary:
	z["acc"] = 0.0
	z["life"] = float(z["t"])
	if not z.has("every"):
		z["every"] = 0.5
	if not z.has("col"):
		z["col"] = FIRE
	if zones.size() > 60:
		zones.remove_at(0)
	zones.append(z)
	return z


func _fire_zone(at: Vector2, r: float, sec: float, mult: float, slow := false) -> void:
	var o := {"fire": true, "burn": 0.2, "quiet": true, "kb": 0.0, "stop": 0, "stagger": false}
	if slow:
		o["cond"] = {"slow": [1.0, 0.45]}
	_zone({"p": at, "r": r, "t": sec, "kind": "fire", "mult": mult, "opts": o})
	combat.scorch(at, r * 0.8, sec)


# ------------------------------------------------------------------------------------------------ zones on the ground
func _run_zones(delta: float) -> void:
	var hp: Vector2 = hero.global_position
	for i in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		z["t"] = float(z["t"]) - delta
		if float(z["t"]) <= 0.0:
			zones.remove_at(i)
			continue
		if z.has("vel"):
			z["p"] = (z["p"] as Vector2) + (z["vel"] as Vector2) * delta
		if z.get("follow", false):
			z["p"] = hp
		var p: Vector2 = z["p"]
		var r: float = z["r"]
		var kind: String = z["kind"]
		if kind == "smoke" and combat.in_ellipse(p, hp, r):
			combat.hidden_t = maxf(combat.hidden_t, 0.3)
		z["acc"] = float(z["acc"]) + delta
		if float(z["acc"]) < float(z["every"]):
			continue
		z["acc"] = 0.0
		if float(z.get("mult", 0.0)) > 0.0 and kind != "trap":
			_hit(p, r, float(z["mult"]), (z.get("opts", {}) as Dictionary).duplicate())
		match kind:
			"fire":
				combat.flames(p, r * 0.75, 4 if r < 50.0 else 7, FIRE, 0.5)
			"pyre":
				combat.flames(p, r * 0.5, 4, FIRE, 0.5)
				if z.get("shoot", false):
					z["n"] = int(z.get("n", 0)) + 1
					var e = _nearest(p, 260.0)
					if e != null and int(z["n"]) % 2 == 0:
						var from := p + Vector2(0, -40)
						combat.bolt(from, e.global_position + Vector2(0, -e.body_h * 0.4) - from, 460.0, 0.0, true, FIRE,
							{"mult": 0.6 * pw("pyre"), "kb": 40.0, "stop": 1, "fire": true, "burn": 0.2, "skill": true, "quiet": true})
			"ward":
				for e in _foes(p, r):
					var away: Vector2 = (e.global_position - p).normalized()
					e._kb = away * (90.0 if e.boss else 300.0)
					e.afflict("slow", 1.0, 0.5)
				combat.ring(p, r, LIGHT, 0.45, 3.0, 0.85)
				if z.has("heal") and combat.in_ellipse(p, hp, r):
					combat.heal(combat.hp_max * float(z["heal"]))
			"sanct":
				combat.ring(p, r, LIGHT, 0.45, 3.0, 0.9)
				if combat.in_ellipse(p, hp, r):
					combat.heal(combat.hp_max * 0.02)
			"caltrop":
				if z.has("snare"):
					for e in _foes(p, r):
						if not (z["snare"] as Dictionary).has(e):
							z["snare"][e] = true
							e.afflict("root", 2.0)
			"trap":
				if float(z["life"]) - float(z["t"]) < float(z.get("arm", 0.6)):
					continue
				var got = _nearest(p, r + 14.0)
				if got != null:
					got.afflict("root", 3.0)
					combat.ring(p, 40.0, ASH, 0.3, 4.0, 0.3)
					combat.sparks(p + Vector2(0, -10), Vector2.UP, ASH, 10, 1.0)
					combat.number(p + Vector2(0, -40), "SNAP", ASH, false)
					_hit(p, r + 16.0, float(z["mult"]), (z.get("opts", {}) as Dictionary).duplicate())
					zones.remove_at(i)
			"sun":
				combat.rays(p + Vector2(0, -150), 9, 210.0, Color(1.0, 0.8, 0.35), 0.5)
				combat.bloom(p + Vector2(0, -150), 90.0, Color(1.0, 0.7, 0.3), 0.5)
			"ashstorm":
				var fl: Array = _foes(p, r)
				for k in 6:
					var at := p + Vector2(randf_range(-1, 1), randf_range(-0.62, 0.62)) * r * 0.9
					if not fl.is_empty() and randf() < 0.6:
						at = fl[randi() % fl.size()].global_position + Vector2(randf_range(-20, 20), randf_range(-14, 14))
					combat.streaks(at + Vector2(randf_range(-30, 30), -220), Vector2(0.1, 1).normalized(), 220.0, ASH, 3)
					combat.ring(at, 44.0, ASH, 0.25, 3.0, 0.4)
					_hit(at, 60.0, 0.9, {"quiet": true, "kb": 60.0, "stop": 0, "id": "stormash"})
				combat.trauma = minf(1.0, combat.trauma + 0.08)


class ZoneLayer extends Node2D:
	var c

	func _process(_delta: float) -> void:
		queue_redraw()

	func _oval(p: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 25:
			var a := TAU * i / 24.0
			pts.append(p + Vector2(cos(a), sin(a) * 0.62) * r)
		return pts

	func _draw() -> void:
		var now := Time.get_ticks_msec() / 1000.0
		for z in c.zones:
			var p: Vector2 = z["p"]
			var r: float = z["r"]
			var a: float = clampf(float(z["t"]) / 0.6, 0.0, 1.0)
			var col: Color = z["col"]
			var kind: String = z["kind"]
			var pts := _oval(p, r)
			match kind:
				"trap":
					var armed: bool = float(z["life"]) - float(z["t"]) >= float(z.get("arm", 0.6))
					draw_polyline(_oval(p, 16.0), Color(col.r, col.g, col.b, 0.9 * a), 2.0)
					for k in 6:
						var ang := TAU * k / 6.0
						draw_line(p + Vector2(cos(ang), sin(ang) * 0.62) * 16.0, p + Vector2(cos(ang), sin(ang) * 0.62) * (8.0 if armed else 13.0),
							Color(0.9, 0.9, 0.85, a), 2.0)
				"caltrop":
					draw_colored_polygon(pts, Color(0.1, 0.08, 0.12, 0.25 * a))
					var rng := RandomNumberGenerator.new()
					rng.seed = int(p.x * 13.0 + p.y * 7.0)
					for k in 16:
						var q := p + Vector2(rng.randf_range(-1, 1), rng.randf_range(-0.62, 0.62)) * r * 0.85
						draw_line(q + Vector2(-3, 2), q + Vector2(0, -3), Color(col.r, col.g, col.b, a), 1.5)
						draw_line(q + Vector2(3, 2), q + Vector2(0, -3), Color(col.r, col.g, col.b, a), 1.5)
				"smoke":
					for k in 5:
						var q := p + Vector2(cos(now * 0.7 + k * 1.3), sin(now * 0.9 + k * 2.1) * 0.5) * r * 0.45 + Vector2(0, -14)
						draw_circle(q, r * 0.5, Color(0.2, 0.18, 0.26, 0.3 * a))
				"aim":
					var u: float = 1.0 - float(z["t"]) / maxf(float(z["life"]), 0.01)
					draw_polyline(pts, Color(col.r, col.g, col.b, 0.9), 2.0)
					draw_colored_polygon(_oval(p, maxf(3.0, r * u)), Color(col.r, col.g, col.b, 0.25))
				"sun":
					draw_colored_polygon(pts, Color(1.0, 0.7, 0.25, 0.07 * a))
					draw_polyline(pts, Color(1.0, 0.8, 0.4, 0.5 * a), 2.0)
					var sp := p + Vector2(0, -150)
					draw_circle(sp, 30.0 + 3.0 * sin(now * 5.0), Color(1.0, 0.75, 0.3, 0.55 * a))
					draw_circle(sp, 20.0, Color(1.0, 0.95, 0.7, 0.95 * a))
				"ashstorm":
					draw_polyline(pts, Color(col.r, col.g, col.b, 0.35 * a), 2.0)
				_:
					draw_colored_polygon(pts, Color(col.r, col.g, col.b, (0.16 if kind != "fire" else 0.22) * a))
					draw_polyline(pts, Color(col.r, col.g, col.b, 0.75 * a), 2.0)
					if kind in ["ward", "sanct", "pyre"]:        # the lamp or brand itself
						draw_line(p, p + Vector2(0, -34), Color(0.3, 0.22, 0.16, a), 4.0)
						draw_circle(p + Vector2(0, -38), 7.0 + sin(now * 9.0), Color(col.r, col.g, col.b, a))
						draw_circle(p + Vector2(0, -38), 4.0, Color(1, 1, 0.9, a))
		# the Ember Shield's sparks circling the hero
		var n: int = int(c.charges.get("shield", 0))
		if n > 0 and c.hero != null:
			var hp: Vector2 = c.hero.global_position + Vector2(0, -22)
			for k in n:
				var ang := now * 3.2 + TAU * k / 3.0
				var q := hp + Vector2(cos(ang) * 26.0, sin(ang) * 12.0)
				draw_circle(q, 5.0, Color(1.0, 0.55, 0.18, 0.9))
				draw_circle(q, 2.5, Color(1.0, 0.95, 0.7))
		if c.hero != null and (c.buffs.has("ironwill") or c.buffs.has("laststand") or c.buffs.has("oath") or c.buffs.has("warcry") or c.buffs.has("kindle")):
			var bc := Color(0.8, 0.85, 0.95)
			if c.buffs.has("laststand"):
				bc = Color(1.0, 0.35, 0.3)
			elif c.buffs.has("kindle"):
				bc = Color(1.0, 0.55, 0.18)
			elif c.buffs.has("oath"):
				bc = Color(1.0, 0.95, 0.7)
			elif c.buffs.has("warcry"):
				bc = Color(1.0, 0.6, 0.4)
			draw_polyline(_oval(c.hero.global_position, 20.0 + 2.0 * sin(now * 8.0)), Color(bc.r, bc.g, bc.b, 0.8), 2.0)


# ------------------------------------------------------------------------------------------------ a skill begins
## the wind-up: a glow in the skill's colour
func begin(s: String) -> void:
	if not DEF.has(s) or s in ["cleave", "charge", "wave", "sunflare", "firebolt"]:
		return
	var col: Color = DEF[s]["ic"][1]
	var hp: Vector2 = hero.global_position
	var st: float = hero._s
	if DEF[s].get("ult", false):
		combat.bloom(hp + Vector2(0, -26), 70.0, col, st)
		combat.burst(hp + Vector2(0, -10), col, 26, 40.0, true)
		combat.rays(hp + Vector2(0, -40), 9, 60.0, col, st)
	elif st > 0.07:
		combat.bloom(hp + Vector2(0, -26), 26.0, col, st + 0.05)
	if s == "aimed":
		combat.streaks(hp + Vector2(0, -24) + hero._aim * 10.0, -hero._aim, 22.0, ASH, 4)


# ------------------------------------------------------------------------------------------------ a skill fires
## the moment a skill's startup ends (hero.gd calls this once for every skill)
func fire(s: String, center: Vector2, aim: Vector2) -> void:
	var hp: Vector2 = hero.global_position
	var t := tw(s)
	var m: float = float(DEF[s]["act"]["m"]) * pw(s) if DEF.has(s) else 1.0
	if buffs.has("ambush") and DEF.has(s) and not DEF[s].get("ult", false):
		buffs.erase("ambush")
		if not DEF[s]["act"].has("tick"):
			m *= 2.0
		_say("AMBUSH", DUSK)
	match s:
		# ------------------------------------------------------------ Sellsword
		"sunder":
			var at := hp + aim * 50.0
			combat.slash(center, aim, 20.0, 88.0, 130.0, Color(1.0, 0.82, 0.45, 0.95), 0.3)
			combat.ring(at, 56.0, STEEL, 0.3, 6.0, 0.3)
			combat.burst(at, Color(0.75, 0.7, 0.62), 16, 28.0, true)
			combat.trauma = minf(1.0, combat.trauma + 0.3)
			if t == 1:
				var seen := {}
				for i in 5:
					var p := hp + aim * (86.0 + i * 38.0)
					after(0.05 * (i + 1), func():
						combat.explode(p, STEEL, 22.0)
						combat.burst(p, Color(0.7, 0.65, 0.58), 8, 14.0, true)
						combat.hit_arc(p + Vector2(0, -8), aim, 36.0, 360.0, {"mult": 1.6 * pw("sunder"), "kb": 160.0, "stop": 2, "skill": true, "once": seen, "quiet": true}))
		"warcry":
			combat.ring(hp, 200.0, Color(1.0, 0.6, 0.4), 0.5, 8.0, 0.1)
			combat.ring(hp, 120.0, Color(1.0, 0.85, 0.6), 0.35, 4.0, 0.1)
			combat.rays(hp + Vector2(0, -30), 12, 90.0, Color(1.0, 0.6, 0.4), 0.4)
			combat.trauma = minf(1.0, combat.trauma + 0.25)
			_say("WAR CRY", Color(1.0, 0.6, 0.4))
			for e in _foes(hp, 200.0 if t != 1 else 280.0):
				e.afflict("weak", 12.0 if t == 1 else 8.0)
				if t == 1:
					e.foe = null
					e.engage()
			buff("warcry", 8.0)
			if t == 2:
				combat.heal(combat.hp_max * 0.2)
		"leap":
			combat.ring(hp, 40.0, Color(0.75, 0.7, 0.62), 0.3, 5.0, 0.3)
			combat.burst(hp, Color(0.7, 0.65, 0.58), 10, 16.0, true)
		"ironwill":
			buff("ironwill", 6.0)
			combat.ring(hp, 70.0, Color(0.8, 0.85, 0.95), 0.4, 5.0, 0.2)
			combat.bloom(hp + Vector2(0, -24), 50.0, Color(0.8, 0.85, 0.95), 0.4)
			_say("IRON WILL", Color(0.85, 0.9, 1.0))
		"laststand":
			buff("laststand", 6.0)
			combat.screen_flash(Color(1.0, 0.3, 0.25, 0.25), 0.4)
			combat.ring(hp, 160.0, Color(1.0, 0.4, 0.3), 0.6, 10.0, 0.1)
			combat.pillar(hp, 50.0, 300.0, Color(1.0, 0.4, 0.3), 0.7)
			_say("LAST STAND", Color(1.0, 0.45, 0.35))
		# ------------------------------------------------------------ Emberkin
		"firebolt":
			var n := 3 if t == 1 else 1
			var far := 1.3 if P("emberkin", 3) else 1.0
			for i in n:
				var dir := aim.rotated((float(i) - float(n - 1) * 0.5) * 0.2)
				combat.bolt(center + dir * 16.0, dir, 520.0, 0.0, true, FIRE, {"mult": m * (0.7 if n == 3 else 1.0), "kb": 90.0, "stop": 3,
					"burn": 0.3, "fire": true, "poise": 6.0, "skill": true, "pierce": t == 2, "life": 1.4 * far, "id": "firebolt"})
		"wave":
			if t == 1:
				after(0.35, func():
					var q: Vector2 = hero.global_position
					combat.ring(q, 150.0, FIRE, 0.4, 10.0, 0.15)
					combat.flames(q, 150.0, 16, FIRE, 0.5)
					_hit(q, 150.0, 0.7 * pw("wave"), {"fire": true, "burn": 0.25, "kb": 180.0}))
			elif t == 2:
				_fire_zone(hp, 130.0, 4.0, 0.25 * pw("wave"))
		"blink":
			var to := _free_spot(hp, aim, 380.0 if t == 2 else 190.0)
			combat.explode(hp + Vector2(0, -20), FIRE, 34.0)
			combat.flames(hp, 60.0, 10, FIRE, 0.5)
			_hit(hp, 70.0, m, {"fire": true, "burn": 0.3, "kb": 140.0})
			if t == 1:
				_decoy(hp, 4.0)
			hero.warp(to)
			combat._iframes = maxf(combat._iframes, 0.3)
			combat.bloom(to + Vector2(0, -24), 40.0, FIRE, 0.3)
			combat.burst(to, FIRE, 12, 14.0, true)
		"pyre":
			var spots: Array = [hp + aim * 110.0]
			if t == 2:
				spots = [hp + aim * 110.0, hp + aim.rotated(0.75) * 110.0, hp + aim.rotated(-0.75) * 110.0]
			for p in spots:
				_zone({"p": p, "r": 60.0, "t": 8.0, "kind": "pyre", "mult": m, "shoot": t == 1, "col": FIRE,
					"opts": {"fire": true, "burn": 0.2, "quiet": true, "kb": 0.0, "stop": 0, "stagger": false, "cond": {"slow": [1.0, 0.5]}}})
				combat.explode(p + Vector2(0, -20), FIRE, 22.0)
				if main != null and main.has_method("add_light"):
					main.add_light(p, 8.0)
		"meteor":
			var e = _nearest(hp, 320.0, aim, 80.0)
			var target: Vector2 = e.global_position if e != null else hp + aim * 200.0
			if t == 1:
				for i in 5:
					var p := target + Vector2(randf_range(-110, 110), randf_range(-70, 70))
					_zone({"p": p, "r": 50.0, "t": 0.5 + i * 0.15, "kind": "aim", "col": FIRE})
					after(0.5 + i * 0.15, func(): _meteor(p, 50.0, 1.1 * pw("meteor")))
			else:
				_zone({"p": target, "r": 90.0, "t": 0.9, "kind": "aim", "col": FIRE})
				after(0.9, func():
					_meteor(target, 90.0, 3.2 * pw("meteor"))
					if tw("meteor") == 2:
						_fire_zone(target, 80.0, 5.0, 0.3 * pw("meteor")))
		"embershield":
			charges["shield"] = 3
			buff("shield", 20.0)
			combat.ring(hp, 50.0, FIRE, 0.35, 5.0, 0.3)
			combat.burst(hp + Vector2(0, -20), FIRE, 14, 18.0, true)
		"firewall":
			var pts: Array = []
			if t == 1:
				for i in 12:
					pts.append(hp + Vector2.from_angle(TAU * i / 12.0) * Vector2(110.0, 110.0 * 0.62))
			else:
				var mid := hp + aim * 84.0
				var side := aim.orthogonal()
				for i in 7:
					pts.append(mid + side * (float(i) - 3.0) * 40.0)
			for p in pts:
				_fire_zone(p, 30.0, 6.0, m, true)
				if t == 2:
					(zones[zones.size() - 1] as Dictionary)["vel"] = aim * 45.0
			combat.trauma = minf(1.0, combat.trauma + 0.15)
		"kindle":
			buff("kindle", 8.0)
			combat.ring(hp, 80.0, FIRE, 0.45, 6.0, 0.2)
			combat.rays(hp + Vector2(0, -30), 12, 70.0, FIRE, 0.5)
			_say("KINDLED", FIRE)
		"secondsun":
			combat.screen_flash(Color(1.0, 0.8, 0.45, 0.3), 0.5)
			combat.pillar(hp, 60.0, 400.0, Color(1.0, 0.8, 0.4), 0.8)
			_zone({"p": hp, "r": 330.0, "t": 8.0, "kind": "sun", "mult": m, "col": Color(1.0, 0.8, 0.4),
				"opts": {"fire": true, "burn": 0.3, "quiet": true, "kb": 0.0, "stop": 0, "stagger": false, "id": "secondsun"}})
			_say("SECOND SUN", Color(1.0, 0.8, 0.4))
		# ------------------------------------------------------------ Lampwright
		"bell":
			_toll(hp, m, 2.6 if t == 1 else 1.5)
			if t == 2:
				after(0.5, func(): _toll(hero.global_position, 0.6 * pw("bell"), 1.5))
		"mend":
			combat.ring(hp, 60.0, Color(0.6, 1.0, 0.65), 0.45, 4.0, 0.2)
			if t == 1:
				_hot = 0.075 * m
				buff("hot", 6.0)
				combat.heal(combat.hp_max * 0.04)
			else:
				combat.heal(combat.hp_max * 0.22 * m)
				if t == 2:
					hero.chill_t = 0.0
					buff("cleanse", 4.0)
		"bash":
			combat.bloom(center, 44.0, LIGHT, 0.3)
			combat.streaks(hp, aim, 90.0, LIGHT, 8)
			_bashed = []
			if t == 1:
				after(0.34, func():
					for e in _bashed:
						if is_instance_valid(e) and not e.dead and _blocked(e.global_position + aim * 30.0):
							combat.number(e.global_position + Vector2(0, -e.body_h - 22), "PINNED", LIGHT, false)
							combat.dot(e, combat.hero_damage() * 1.5 * pw("bash"), LIGHT)
							if is_instance_valid(e) and not e.dead:
								e.afflict("stun", 1.5))
			elif t == 2:
				buff("reflect", 0.9)
		"wardlamp":
			var z := _zone({"p": hp, "r": 110.0, "t": 6.0, "kind": "ward", "col": LIGHT})
			if t == 1:
				z["heal"] = 0.015
			elif t == 2:
				z["mult"] = m
				z["opts"] = {"fire": true, "burn": 0.2, "quiet": true, "kb": 0.0, "stop": 0, "stagger": false}
			combat.ring(hp, 110.0, LIGHT, 0.4, 6.0, 0.1)
			if main != null and main.has_method("add_light"):
				main.add_light(hp, 6.0)
		"oath":
			buff("oath", 10.0)
			combat.pillar(hp, 40.0, 260.0, LIGHT, 0.6)
			combat.ring(hp, 90.0, LIGHT, 0.45, 5.0, 0.2)
			_say("OATH", LIGHT)
		"hammer":
			var h := Hammer.new()
			h.c = self
			h.position = center
			h.dir = aim
			h.mult = m
			h.mode = t
			combat._fx(h, 43)
		"sanctuary":
			var z2 := _zone({"p": hp, "r": 200.0 if t == 1 else 130.0, "t": 5.0, "kind": "sanct", "col": LIGHT})
			if t == 2:
				z2["mult"] = m
				z2["opts"] = {"fire": true, "burn": 0.2, "quiet": true, "kb": 0.0, "stop": 0, "stagger": false}
			combat.pillar(hp, 60.0, 300.0, LIGHT, 0.6)
			combat.ring(hp, float(z2["r"]), LIGHT, 0.5, 8.0, 0.1)
		"dawnbreak":
			combat.screen_flash(Color(1.0, 0.97, 0.85, 0.6), 0.9)
			combat.pillar(hp, 90.0, 460.0, LIGHT, 0.9)
			combat.rays(hp + Vector2(0, -20), 20, 380.0, LIGHT, 0.9)
			combat.ring(hp, 420.0, LIGHT, 0.8, 14.0, 0.05)
			combat._world_stop(0.15)
			combat.trauma = minf(1.0, combat.trauma + 0.5)
			_say("DAWNBREAK", LIGHT)
			for e in _foes(hp, 520.0):
				e.afflict("stun", 3.0)
				e.burn(combat.hero_damage() * 2.0, 3.0)
				combat.dot(e, combat.hero_damage() * m, LIGHT)
			combat.heal(combat.hp_max)
		# ------------------------------------------------------------ Nightwick
		"shadowstep":
			if t == 2:
				_zone({"p": hp, "r": 80.0, "t": 3.0, "kind": "smoke", "col": DUSK})
				combat.hidden_t = maxf(combat.hidden_t, 1.5)
			if t == 1:
				var seen := {}
				var from := hp
				for i in 3:
					var e = _nearest(from, 300.0, Vector2.ZERO, 360.0, seen)
					if e == null:
						break
					seen[e] = true
					from = e.global_position
					after(0.12 * i, func():
						if is_instance_valid(e) and not e.dead:
							_step_behind(e)
							combat.slash(hero.global_position + Vector2(0, -24), hero._aim, 14.0, 60.0, 120.0, DUSK, 0.18)
							combat.hit_arc(hero.global_position + Vector2(0, -24), hero._aim, 62.0, 200.0, _o(m, {"kb": 40.0, "id": "shadowstep"})))
				if seen.is_empty():
					_puff(hp)
					hero.warp(_free_spot(hp, aim, 140.0))
			else:
				var e2 = _nearest(hp, 300.0, aim, 140.0)
				if e2 == null:
					e2 = _nearest(hp, 300.0)
				if e2 != null:
					_step_behind(e2)
				else:
					_puff(hp)
					hero.warp(_free_spot(hp, aim, 140.0))
			buff("surecrit", 3.0)
		"knives":
			var n := 14 if t == 1 else 7
			for i in n:
				var dir := aim.rotated(TAU * i / n) if t == 1 else aim.rotated((float(i) - 3.0) * 0.2)
				var o := {"mult": m, "kb": 40.0, "stop": 2, "skill": true, "arrow": true, "life": 0.5, "id": "knives"}
				if t == 2:
					o["cond"] = {"poison": [_dot_sec(5.0), 0.16]}
				combat.bolt(center + dir * 12.0, dir, 560.0, 0.0, true, Color(0.5, 0.95, 0.4) if t == 2 else Color(0.85, 0.8, 1.0), o)
			combat.sparks(center, aim, DUSK, 8, 0.8)
		"snuff":
			_lantern_was = hero.lantern
			hero.lantern = false
			var sec := 8.0 if t == 1 else 4.0
			buff("snuff", sec)
			combat.hidden_t = maxf(combat.hidden_t, sec)
			_puff(hp)
			_say("UNSEEN", DUSK)
		"hamstring":
			combat.slash(center + Vector2(0, 12), aim, 14.0, float(hero._ad["reach"]), float(hero._ad["arc"]) + 10.0, BLOOD, 0.2)
		"caltrops":
			var at2 := hp + aim * 80.0
			var o2 := {"quiet": true, "kb": 0.0, "stop": 0, "stagger": false, "cond": {"slow": [1.0, 0.5]}}
			if t == 1:
				o2["fire"] = true
				o2["burn"] = 0.25
			var z3 := _zone({"p": at2, "r": 70.0, "t": 8.0, "kind": "caltrop", "mult": m, "opts": o2, "col": FIRE if t == 1 else Color(0.8, 0.8, 0.85)})
			if t == 2:
				z3["snare"] = {}
			combat.sparks(at2 + Vector2(0, -10), Vector2.UP, Color(0.8, 0.8, 0.85), 12, 0.9)
		"mark":
			var e3 = _nearest(hp, 340.0, aim, 100.0)
			if e3 == null:
				e3 = _nearest(hp, 340.0)
			if e3 != null:
				_mark(e3, 8.0)
		"vanish":
			_puff(hp)
			combat.hidden_t = maxf(combat.hidden_t, 5.0)
			combat.heal(combat.hp_max * 0.25)
			for k in cds:
				if k != "vanish" and not DEF[k].get("ult", false):
					cds[k] = 0.0
			if t == 1:
				buff("ambush", 8.0)
			elif t == 2:
				for e in _foes(hp, 300.0):
					e.afflict("stun", 2.0)
			_say("VANISHED", DUSK)
		"eclipse":
			buff("eclipse", 5.0)
			combat.hidden_t = maxf(combat.hidden_t, 5.0)
			combat.screen_flash(Color(0.04, 0.0, 0.1, 0.62), 5.0)
			combat.ring(hp, 300.0, DUSK, 0.7, 12.0, 0.05)
			_say("ECLIPSE", DUSK)
		# ------------------------------------------------------------ Ashbow
		"aimed":
			var o3 := {"mult": m, "kb": 220.0, "stop": 7, "skill": true, "arrow": true, "life": 1.0, "crit": 0.2, "poise": 40.0, "pierce": t == 1, "size": 14.0, "id": "aimed"}
			if t == 2:
				o3["cond"] = {"root": [2.5]}
			combat.streaks(center, aim, 70.0, ASH, 8)
			combat.bloom(center + aim * 20.0, 26.0, ASH, 0.2)
			combat.bolt(center + aim * 16.0, aim, 900.0, 0.0, true, ASH, o3)
			combat.trauma = minf(1.0, combat.trauma + 0.12)
		"volley":
			if t == 1:
				var e4 = _nearest(hp, 340.0, aim, 80.0)
				var target2: Vector2 = e4.global_position if e4 != null else hp + aim * 200.0
				_zone({"p": target2, "r": 90.0, "t": 0.8, "kind": "aim", "col": ASH})
				for i in 3:
					after(0.3 + 0.22 * i, func():
						for k in 5:
							combat.streaks(target2 + Vector2(randf_range(-70, 70), randf_range(-40, 40) - 200.0), Vector2(0.1, 1).normalized(), 200.0, ASH, 2)
						combat.ring(target2, 90.0, ASH, 0.25, 3.0, 0.5)
						_hit(target2, 90.0, 0.8 * pw("volley"), {"kb": 60.0, "quiet": true, "id": "volley"}))
			else:
				for i in 5:
					var dir := aim.rotated((float(i) - 2.0) * 0.17)
					var o4 := {"mult": m, "kb": 60.0, "stop": 2, "skill": true, "arrow": true, "life": 0.8, "id": "volley"}
					if t == 2:
						o4["on_hit"] = func(p: Vector2, _d: Vector2): _skip(p, 0.5 * pw("volley"))
					combat.bolt(center + dir * 14.0, dir, 760.0, 0.0, true, ASH, o4)
		"trap":
			var spots2: Array = [hp]
			if t == 2:
				spots2 = [hp + aim * 46.0, hp + aim.rotated(1.1) * 50.0, hp + aim.rotated(-1.1) * 50.0]
			for p in spots2:
				var o5 := {"kb": 0.0, "stop": 2, "quiet": true, "id": "trap"}
				if t == 1:
					o5["cond"] = {"bleed": [_dot_sec(5.0), 0.2]}
				_zone({"p": p, "r": 34.0, "t": 40.0, "kind": "trap", "mult": 3.0 * pw("trap") if t == 1 else m, "opts": o5, "col": ASH,
					"arm": 0.0 if P("ashbow", 5) else 0.6, "every": 0.1})
		"hound":
			var n2 := 2 if t == 1 else 1
			for i in n2:
				_pet("wolf", hp + Vector2(30.0 * (i * 2 - 1), 20.0), 20.0, m * (0.67 if t == 1 else 1.0), 0.8 if t == 1 else 1.0, t == 2, false)
			_say("HERE, BOY", ASH)
		"firearrow":
			_arrow_kind = t
			charges["arrows"] = 5
			buff("arrows", 20.0)
			var ac: Color = [FIRE, Color(0.7, 0.9, 1.0), Color(0.8, 0.8, 1.0)][t]
			combat.ring(hp, 46.0, ac, 0.35, 4.0, 0.3)
			combat.burst(hp + Vector2(0, -24), ac, 12, 14.0, true)
		"hawk":
			for e in _foes(hp, 500.0):
				e.afflict("mark", 12.0, 0.2)
			if t == 1:
				var big = _strongest(hp, 500.0)
				if big != null:
					after(0.5, func():
						if is_instance_valid(big) and not big.dead:
							var bp: Vector2 = big.global_position
							combat.streaks(bp + Vector2(-60, -260), Vector2(0.22, 1).normalized(), 260.0, ASH, 8)
							combat.ring(bp, 60.0, ASH, 0.3, 6.0, 0.2)
							combat.trauma = minf(1.0, combat.trauma + 0.3)
							_hit(bp, 50.0, 4.0 * pw("hawk"), {"kb": 200.0, "stop": 6, "poise": 60.0, "id": "hawk"}))
			else:
				_pet("bat", hp + Vector2(0, -10), 12.0, m, 0.9, false, true)
			if t == 2 and play != null and play.has_method("nearest_chest"):
				play.nearest_chest()
			_say("THE HAWK IS UP", ASH)
		"stormash":
			combat.screen_flash(Color(0.8, 0.85, 0.7, 0.2), 0.4)
			_zone({"p": hp, "r": 420.0, "t": 4.0, "kind": "ashstorm", "every": 0.2, "col": ASH})
			_say("STORM OF ASH", ASH)
		"sunflare":
			pass


## each beat of a held skill (hero.gd calls this every `tick` seconds while it is active); false ends it early
func tick(s: String, center: Vector2, aim: Vector2) -> bool:
	var hp: Vector2 = hero.global_position
	var t := tw(s)
	var m: float = float(DEF[s]["act"]["m"]) * pw(s)
	match s:
		"whirlwind":
			if not buffs.has("kindle"):
				if combat.ember < 5.0:
					return false
				combat.ember -= 5.0
			_spin += 2.1
			combat.slash(center, Vector2.from_angle(_spin), 30.0, 86.0, 300.0, STEEL if t != 2 else FIRE, 0.22)
			var o := {"kb": 90.0, "stop": 1, "id": "whirlwind", "shake": 0.05}
			if t == 2:
				o["fire"] = true
				o["burn"] = 0.2
			_hit(hp, 88.0, m, o)
			if t == 1:
				for e in _foes(hp, 180.0):
					if not e.boss:
						e._try_move((hp - e.global_position).normalized() * 26.0)
		"flurry":
			_spin += 2.4
			combat.slash(center, Vector2.from_angle(_spin), 12.0, 62.0, 150.0, DUSK, 0.14)
			_hit(hp, 62.0, m, {"kb": 20.0, "stop": 1, "id": "flurry", "shake": 0.04, "crit": 0.3 if t == 2 else 0.0})
		"beam":
			var reach := 300.0 if t == 1 else 200.0
			var arc := 30.0 if t == 1 else 60.0
			combat.beam(center + aim * 12.0, aim, reach, arc, LIGHT, 0.22)
			combat.bloom(center + aim * 20.0, 26.0, LIGHT, 0.2)
			combat.sparks(center + aim * reach * randf_range(0.4, 0.9), aim, LIGHT, 3, 0.6)
			var o2 := _o(m * (1.5 if t == 1 else 1.0), {"kb": 20.0, "stop": 0, "id": "beam", "light": true, "shake": 0.02, "stagger": false})
			if t == 2:
				o2["cond"] = {"blind": [3.0]}
			combat.hit_arc(center, aim, reach, arc, o2)
		"barrage":
			var dir := aim.rotated(randf_range(-0.09, 0.09))
			var o3 := {"mult": m, "kb": 30.0, "stop": 0, "skill": true, "arrow": true, "life": 0.8, "id": "barrage", "quiet": true}
			if t == 2:
				o3["on_hit"] = func(p: Vector2, _d: Vector2): _blast(p, 40.0, 0.3 * pw("barrage"), {"fire": true})
			_arrow_charge(o3)
			combat.bolt(center + dir * 14.0, dir, 800.0, 0.0, true, ASH if not o3.has("tint") else o3["tint"], o3)
	return true


## the active part of a skill ends (a leap lands, a roll finishes)
func landed(s: String, _center: Vector2, aim: Vector2) -> void:
	var hp: Vector2 = hero.global_position
	var t := tw(s)
	match s:
		"leap":
			combat.ring(hp, 100.0, STEEL, 0.4, 9.0, 0.15)
			combat.burst(hp, Color(0.7, 0.65, 0.58), 22, 50.0, true)
			combat.trauma = minf(1.0, combat.trauma + 0.4)
			_hit(hp, 100.0, float(DEF[s]["act"]["m"]) * pw(s), {"kb": 260.0, "stop": 9, "poise": 40.0, "id": "leap"})
			if t == 1:
				_fire_zone(hp, 80.0, 4.0, 0.3 * pw(s))
			elif t == 2:
				_leap_twice = not _leap_twice
				if _leap_twice:
					cds["leap"] = 0.0
					_free_next["leap"] = true
		"rollshot":
			var n := 2 if t == 1 else 1
			for i in n:
				after(0.02 + 0.1 * i, func():
					var from: Vector2 = hero.global_position + Vector2(0, -24)
					var e = _nearest(hero.global_position, 380.0)
					var dir: Vector2 = (e.global_position + Vector2(0, -e.body_h * 0.4) - from).normalized() if e != null else aim
					var o := {"mult": 1.6 * pw("rollshot"), "kb": 120.0, "stop": 4, "skill": true, "arrow": true, "life": 0.9, "id": "rollshot"}
					_arrow_charge(o)
					combat.streaks(from, dir, 40.0, ASH, 4)
					combat.bolt(from + dir * 14.0, dir, 820.0, 0.0, true, ASH if not o.has("tint") else o["tint"], o))
			if t == 2:
				_puff(hp)
				combat.hidden_t = maxf(combat.hidden_t, 1.5)


func _meteor(p: Vector2, r: float, m: float) -> void:
	combat.pillar(p, r * 0.5, 420.0, FIRE, 0.35)
	combat.explode(p, FIRE, r * 0.7)
	combat.ring(p, r, FIRE, 0.4, 9.0, 0.15)
	combat.flames(p, r * 0.8, 10, FIRE, 0.5)
	combat.scorch(p, r * 0.7, 3.0)
	combat.trauma = minf(1.0, combat.trauma + (0.4 if r > 60.0 else 0.15))
	_hit(p, r, m, {"fire": true, "burn": 0.4, "kb": 200.0, "stop": 5 if r > 60.0 else 1, "poise": 30.0, "id": "meteor"})


func _toll(at: Vector2, m: float, stun: float) -> void:
	combat.ring(at, 120.0, LIGHT, 0.45, 9.0, 0.1)
	combat.ring(at, 80.0, Color(1.0, 0.85, 0.5), 0.35, 4.0, 0.1)
	combat.ring(at, 150.0, Color(1.0, 0.95, 0.7, 0.5), 0.6, 3.0, 0.3)
	combat.trauma = minf(1.0, combat.trauma + 0.2)
	_hit(at, 120.0, m, {"kb": 120.0, "poise": 40.0, "stop": 4, "cond": {"stun": [stun]}, "id": "bell"})


func _puff(at: Vector2) -> void:
	combat.burst(at + Vector2(0, -20), Color(0.3, 0.25, 0.4), 20, 22.0, true)
	combat.bloom(at + Vector2(0, -20), 40.0, Color(0.35, 0.25, 0.5), 0.3)


func _step_behind(e) -> void:
	var hp: Vector2 = hero.global_position
	var d: Vector2 = (e.global_position - hp).normalized()
	if d == Vector2.ZERO:
		d = Vector2.RIGHT
	var to: Vector2 = e.global_position + d * (e.radius + 26.0)
	if _blocked(to):
		to = e.global_position - d * (e.radius + 26.0)
		d = -d
	_puff(hp)
	hero.warp(to)
	hero.face(-d)
	_puff(to)
	combat._iframes = maxf(combat._iframes, 0.25)


func _mark(e, sec: float) -> void:
	e.afflict("mark", sec, 0.4)
	combat.ring(e.global_position + Vector2(0, -e.body_h * 0.5), 34.0, Color(1.0, 0.4, 0.8), 0.4, 3.0, 1.6)
	combat.number(e.global_position + Vector2(0, -e.body_h - 20), "MARKED", Color(1.0, 0.4, 0.8), false)


## a mark runs out, or its bearer dies: it bursts (Doom), pays (Bounty) and jumps on
func mark_ended(e, died: bool) -> void:
	if R("mark") <= 0 or not is_instance_valid(e):
		return
	var at: Vector2 = e.global_position
	if tw("mark") == 2:
		combat.explode(at + Vector2(0, -16), Color(1.0, 0.4, 0.8), 40.0)
		combat.ring(at, 70.0, Color(1.0, 0.4, 0.8), 0.35, 6.0, 0.2)
		after(0.01, func(): _hit(at, 70.0, 3.0 * pw("mark"), {"kb": 120.0, "quiet": true, "id": "mark"}))
	if died:
		if tw("mark") == 1 and play != null and play.has_method("spill"):
			play.spill(at, 8 + 3 * int(combat.level), false)
		after(0.05, func():
			var n = _nearest(at, 220.0)
			if n != null and not n.has_cond("mark"):
				_mark(n, 6.0))


## an arrow skips from the foe it struck to another
func _skip(p: Vector2, m: float) -> void:
	var seen := {}
	var first = _nearest(p, 30.0)
	if first != null:
		seen[first] = true
	var e = _nearest(p, 170.0, Vector2.ZERO, 360.0, seen)
	if e == null:
		return
	var dir: Vector2 = (e.global_position + Vector2(0, -e.body_h * 0.4) - p).normalized()
	combat.bolt(p + dir * 14.0, dir, 760.0, 0.0, true, ASH, {"mult": m, "kb": 40.0, "stop": 1, "skill": true, "arrow": true, "life": 0.4, "quiet": true})


# ------------------------------------------------------------------------------------------------ every blow given
func sure_crit(_e, opts: Dictionary) -> bool:
	if buffs.has("eclipse"):
		return true
	if buffs.has("surecrit") and not opts.get("quiet", false):
		buffs.erase("surecrit")
		return true
	return false


func dmg_mult(e, opts: Dictionary) -> float:
	var m := 1.0
	if opts.get("ally", false):                    # a companion's or a pet's blow
		if buffs.has("warcry"):
			m *= 1.5
		if buffs.has("oath"):
			m *= 1.4 if tw("oath") == 1 else 1.25
		if P("lampwright", 1):
			m *= 1.2
		if buffs.has("kindle") and tw("kindle") == 2:
			opts["burn"] = 0.3
			opts["fire"] = true
		return m
	if opts.has("poise_x"):
		opts["poise"] = float(opts.get("poise", 8.0)) * float(opts["poise_x"])
	if buffs.has("warcry"):
		m *= 1.15
	if buffs.has("oath"):
		m *= 1.25
	if opts.get("skill", false) and buffs.has("kindle") and tw("kindle") == 1:
		m *= 1.35
	if buffs.has("snuff") and not opts.get("quiet", false):     # the first blow out of the dark
		m *= 3.0
		buffs.erase("snuff")
		_buff_ended("snuff")
		combat.hidden_t = 0.0
		combat.number(e.global_position + Vector2(0, -e.body_h - 30), "FROM THE DARK", DUSK, true)
		if tw("snuff") == 2 and play != null and play.has_method("spill"):
			play.spill(e.global_position, 10 + 2 * int(combat.level), false)
	if opts.get("light", false) and e.kind in GLOAM:
		m *= 2.0
	if P("emberkin", 1) and e._burn_t > 0.0:
		m *= 1.15
	if P("nightwick", 1) and _behind(e):
		m *= 1.3
	if opts.get("pierce_armor", false) and e.K.has("armor"):
		m /= maxf(0.2, float(e.K["armor"]))
	return m


func _behind(e) -> bool:
	if e.get("_spr") == null or e._spr == null:
		return false
	var f := Vector2(-1.0 if e._spr.flip_h else 1.0, 0.0)
	return (hero.global_position - e.global_position).dot(f) < -6.0


## how much harder a shot hits for how far it has flown (the Ashbow's Far sight)
func range_mult(b) -> float:
	if not P("ashbow", 0):
		return 1.0
	return 1.0 + clampf(hero.global_position.distance_to(b.position) / 20.0 * 0.01, 0.0, 0.25)


func on_hit(e, dmg: float, opts: Dictionary, killed: bool, _crit: bool, _dir: Vector2) -> void:
	var s: String = str(opts.get("id", ""))
	if s == "charge" and tw("charge") == 2:
		combat.heal(combat.hp_max * 0.04)
	elif s == "sunder" and tw("sunder") == 2 and not killed and e.hp < e.hp_max * 0.2:
		combat.number(e.global_position + Vector2(0, -e.body_h - 30), "EXECUTED", STEEL, true)
		combat.dot(e, dmg if e.boss else e.hp + 1.0, STEEL)
	elif s == "bash" and not killed:
		_bashed.append(e)
	if not killed and e.has_cond("shock") and not opts.get("chain", false) and not opts.get("quiet", false):
		var seen := {e: true}
		_chain(e.global_position + Vector2(0, -e.body_h * 0.5), 1, 130.0, 0.0, seen)
		for o in seen:
			if o != e and is_instance_valid(o) and not o.dead:
				combat.dot(o, dmg * 0.3, Color(0.8, 0.85, 1.0))


func on_kill(e) -> void:
	if buffs.has("laststand"):
		combat.heal(combat.hp_max * 0.12)
	if P("emberkin", 4):
		combat.heal(combat.hp_max * 0.01)
	if P("ashbow", 2):
		combat.ember = minf(100.0, combat.ember + 6.0)
	if P("ashbow", 3):
		for p in pets:
			if is_instance_valid(p) and not p.hawk:
				p.life += 2.0
	if P("emberkin", 2) and not _cinder:
		_cinder = true
		var at: Vector2 = e.global_position
		after(0.05, func():
			_blast(at, 60.0, 0.6, {"fire": true, "burn": 0.2})
			_cinder = false)
	if e.has_method("has_cond") and e.has_cond("mark"):
		mark_ended(e, true)


func on_streak(n: int, _add: int) -> void:
	if n > 0 and n % 10 == 0:
		combat.ember = minf(100.0, combat.ember + 10.0)
		combat.sun = minf(100.0, combat.sun + 3.0)
		combat.number(hero.global_position + Vector2(0, -96), "%d IN A ROW" % n, Color(1.0, 0.85, 0.4), true)


func on_heal(_amount: float) -> void:
	if P("lampwright", 2):
		combat.ember = minf(100.0, combat.ember + 4.0)


# ------------------------------------------------------------------------------------------------ every blow taken
## what is left of a blow after the guard, the shields and the wards (0: nothing got through)
func on_hurt(dmg: float, from: Vector2, by) -> float:
	var hp: Vector2 = hero.global_position
	if P("lampwright", 0) and randf() < 0.125:
		combat.number(hp + Vector2(0, -74), "turned aside", LIGHT, false)
		combat.sparks(hp + Vector2(0, -28), (hp - from).normalized(), LIGHT, 8, 1.0)
		combat._iframes = 0.3
		return 0.0
	if hero.act == "guard" and hero.in_active():
		var to: Vector2 = from - hp
		var front: bool = (R("guardup") > 0 and tw("guardup") == 2) or to.length() < 4.0 or absf(rad_to_deg(hero._aim.angle_to(to))) <= 75.0
		if front:
			var t: float = hero.act_t - hero._s
			if t <= (0.4 if R("guardup") > 0 else 0.26):
				_parry(from, by)
				return 0.0
			combat.number(hp + Vector2(0, -74), "BLOCK", STEEL, false)
			combat.sparks(hp + Vector2(0, -28) + to.normalized() * 14.0, -to.normalized(), STEEL, 8, 1.0)
			combat.ember = minf(100.0, combat.ember + 5.0)
			combat._iframes = 0.25
			dmg *= 0.0 if R("guardup") > 0 else 0.35
			if dmg < 1.0:
				return 0.0
	if int(charges.get("shield", 0)) > 0:
		charges["shield"] = int(charges["shield"]) - 1
		combat.burst(hp + Vector2(0, -24), FIRE, 14, 18.0, true)
		combat.number(hp + Vector2(0, -74), "absorbed", FIRE, false)
		combat._iframes = 0.3
		if by != null and is_instance_valid(by) and by.has_method("burn"):
			by.burn(combat.hero_damage() * 0.6 * pw("embershield"), 2.0)
		if tw("embershield") == 2:
			combat.ember = minf(100.0, combat.ember + 15.0)
		if int(charges["shield"]) <= 0:
			buffs.erase("shield")
			if tw("embershield") == 1:
				_blast(hp, 110.0, 1.8 * pw("embershield"), {"fire": true, "burn": 0.3, "kb": 200.0})
		return 0.0
	if buffs.has("ironwill"):
		dmg *= 0.5
		if tw("ironwill") == 1 and by != null and is_instance_valid(by) and by.has_method("take_hit") and not by.dead:
			combat.dot(by, combat.hero_damage() * 1.2, STEEL)
	if buffs.has("oath"):
		dmg *= 0.85
		if tw("oath") == 2 and by != null and is_instance_valid(by) and by.has_method("take_hit") and not by.dead:
			combat.pillar(by.global_position, 20.0, 240.0, LIGHT, 0.3)
			combat.dot(by, combat.hero_damage() * 1.5 * pw("oath"), LIGHT)
	if buffs.has("cleanse"):
		dmg *= 0.7
	if P("sellsword", 2):
		dmg *= 0.9
	if P("lampwright", 4) and _night():
		dmg *= 0.85
	if P("sellsword", 0):
		combat.ember = minf(100.0, combat.ember + 8.0)
	return dmg


func _parry(from: Vector2, by) -> void:
	var hp: Vector2 = hero.global_position
	var d: Vector2 = (from - hp).normalized()
	_say("PARRY!", Color(1.0, 0.9, 0.5))
	combat.sfx("parry")
	combat.ring(hp + Vector2(0, -24) + d * 16.0, 36.0, Color(1.0, 0.95, 0.7), 0.25, 4.0, 0.2)
	combat.sparks(hp + Vector2(0, -24) + d * 16.0, -d, Color(1.0, 0.95, 0.7), 18, 1.4)
	combat.ember = minf(100.0, combat.ember + 15.0)
	combat.sun = minf(100.0, combat.sun + 4.0)
	combat.trauma = minf(1.0, combat.trauma + 0.2)
	combat._iframes = 0.4
	combat._world_stop(0.06)
	if by != null and is_instance_valid(by):
		if by.get("vel") != null and by.get("by_hero") != null:
			_turn_bolt(by)
		elif by.has_method("break_poise"):
			by.break_poise(70.0)
			by.afflict("stun", 1.4)
	if tw("guardup") == 1:
		combat.slash(hp + Vector2(0, -24), d, 16.0, 80.0, 140.0, Color(1.0, 0.82, 0.45, 0.95), 0.22)
		combat.hit_arc(hp + Vector2(0, -24), d, 82.0, 140.0, _o(2.5 * pw("guardup"), {"kb": 220.0, "stop": 6, "crit": 0.2, "id": "riposte"}))
	hero.parried()


## death is turned away (Last Stand, a Sanctuary, a Lampwright's second breath)
func cheat_death() -> bool:
	if buffs.has("laststand"):
		return true
	for z in zones:
		if z["kind"] == "sanct" and combat.in_ellipse(z["p"], hero.global_position, float(z["r"])):
			return true
	if P("lampwright", 5) and _breath_cd <= 0.0:
		_breath_cd = 120.0
		combat.hp = 1.0
		after(0.05, func(): combat.heal(combat.hp_max * 0.3))
		_say("SECOND BREATH", LIGHT)
		combat.pillar(hero.global_position, 40.0, 260.0, LIGHT, 0.6)
		combat._iframes = 1.2
		return true
	return false


## a blow passed through the hero in the middle of a dash: time slows for a breath and the next blow is a critical
## Claude, 2026-12-10: the dash begins: is a blow about to land? (a foe at the end of its warning or already swinging,
## close enough to reach; or a foe's bolt almost on you) - then it is a perfect dodge, even if you slip clean away
func dash_began() -> void:
	if _dodge_cd > 0.0 or hero == null:
		return
	var hp: Vector2 = hero.global_position
	for e in combat.enemies:
		if not is_instance_valid(e) or e.dead or not e.has_method("_tell_time"):
			continue
		var st := str(e.state)
		if st != "tell" and st != "attack":
			continue
		if st == "tell" and e._tell_time() - e._st > 0.2:
			continue
		var reach: float = float(e.K.get("reach", 40.0)) + float(e.K.get("aoe", 0.0)) * 0.5 + 40.0
		if e.K.has("keep"):
			continue                              # a shooter's warning: its bolt is judged below, when it is near
		if e.global_position.distance_to(hp) <= reach:
			dodged(e.global_position, e)
			return
	for b in get_tree().get_nodes_in_group("foe_bolts"):
		if is_instance_valid(b) and b.global_position.distance_to(hp + Vector2(0, -24)) < 64.0:
			dodged(b.global_position, b)
			return


func dodged(_from: Vector2, _by) -> void:
	if _dodge_cd > 0.0:
		return
	_dodge_cd = 1.2
	if combat.level >= 20:
		combat.ember = minf(100.,combat.ember+10.)
		combat._iframes = maxf(combat._iframes,0.38)
	_say("PERFECT DODGE", Color(0.7, 0.92, 1.0))
	combat.sfx("parry", 1.5, -6.0)
	buff("surecrit", 2.5)
	combat.ember = minf(100.0, combat.ember + 10.0)
	combat.ring(hero.global_position, 60.0, Color(0.7, 0.92, 1.0), 0.4, 3.0, 0.3)
	if P("nightwick", 3):
		hero._dash_cd = 0.0
		combat.ember = minf(100.0, combat.ember + 10.0)
	Engine.time_scale = 0.4
	get_tree().create_timer(0.45, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


## the block (G) may be raised again
func can_guard() -> bool:
	return _guard_cd <= 0.0


func guard_used() -> void:
	_guard_cd = 1.1


# ------------------------------------------------------------------------------------------------ hounds, hawks, decoys
func _pet(sprite: String, at: Vector2, life: float, mult: float, size: float, guard: bool, hawk: bool) -> void:
	var p := Pet.new()
	p.c = self
	p.life = life
	p.mult = mult * (1.3 if P("ashbow", 3) and not hawk else 1.0)
	p.guard = guard
	p.hawk = hawk
	p.position = at
	var par: Node = hero.get_parent()
	par.add_child(p)
	p.build(sprite, size)
	pets.append(p)
	combat.burst(at + Vector2(0, -14), ASH, 14, 16.0, true)


func _decoy(at: Vector2, life: float) -> void:
	var d := Decoy.new()
	d.c = self
	d.life = life
	d.position = at
	hero.get_parent().add_child(d)
	d.build()
	for e in _foes(at, 300.0):
		if not e.boss:
			e.foe = d
			e.engage()


func _sprite(name_: String) -> AtlasTexture:
	if main == null or main.get("_meta") == null or not main._meta.has(name_):
		return null
	var r: Array = main._meta[name_]
	var at := AtlasTexture.new()
	at.atlas = main._sheet
	at.region = Rect2(r[0], r[1], r[2], r[3])
	return at


class Pet extends Node2D:
	var c
	var life := 20.0
	var mult := 0.6
	var guard := false
	var hawk := false
	var _spr: Sprite2D
	var _cd := 0.4
	var _t := 0.0
	var _foe = null

	func build(sprite: String, size: float) -> void:
		_spr = Sprite2D.new()
		var tex: AtlasTexture = c._sprite(sprite)
		if tex != null:
			_spr.texture = tex
			_spr.offset = Vector2(0, -tex.region.size.y * 0.5 - (26.0 if hawk else 0.0))
		_spr.scale = Vector2.ONE * size
		_spr.modulate = Color(1.0, 0.86, 0.62) if hawk else Color(0.86, 0.9, 0.82)
		add_child(_spr)

	func _process(delta: float) -> void:
		_t += delta
		life -= delta
		if life <= 0.0 or c.hero == null:
			c.combat.burst(global_position + Vector2(0, -14), Color(0.86, 0.92, 0.72), 10, 12.0, true)
			queue_free()
			return
		_cd -= delta
		var hp: Vector2 = c.hero.global_position
		if _foe == null or not is_instance_valid(_foe) or _foe.dead:
			_foe = c._strongest(hp, 420.0) if hawk else c._nearest(hp if guard else global_position, 150.0 if guard else 320.0)
		var goal: Vector2 = hp + Vector2(-34, 18)
		var reach := 26.0
		if _foe != null:
			reach += _foe.radius
			goal = _foe.global_position
		var to := goal - global_position
		var spd := 250.0 if hawk else 215.0
		if to.length() > (reach if _foe != null else 14.0):
			var step := to.normalized() * spd * delta
			if hawk or c.hero.world == null or not c.hero.world.is_blocked(global_position + step):
				global_position += step
			if _spr != null:
				_spr.flip_h = to.x < 0.0
		elif _foe != null and _cd <= 0.0:
			_cd = 0.9 if hawk else 0.8
			var dir := (to.normalized() if to.length() > 1.0 else Vector2.RIGHT)
			c.combat.slash(global_position + Vector2(0, -14), dir, 8.0, 30.0, 110.0, Color(0.9, 0.95, 0.8, 0.8), 0.14)
			c.combat.hit_arc(global_position + Vector2(0, -14), dir, reach + 12.0, 200.0, {"mult": mult, "kb": 300.0 if guard else 40.0, "stop": 1,
				"ally": true, "once": {}})
		if hp.distance_to(global_position) > 700.0:
			global_position = hp + Vector2(-30, 20)
		if _spr != null:
			_spr.position.y = sin(_t * 9.0) * (3.0 if hawk else 1.0)
			_spr.modulate.a = clampf(life / 1.0, 0.0, 1.0)


## an afterimage that draws the foe: the monsters' own "fight someone else" rules (critter.gd foe) do the rest
class Decoy extends Node2D:
	var c
	var life := 4.0
	var down := false
	var hp := 3

	func build() -> void:
		var s := Sprite2D.new()
		var tex: AtlasTexture = c._sprite("hero_down")
		if tex != null:
			s.texture = tex
			s.offset = Vector2(0, -tex.region.size.y * 0.5)
		s.modulate = Color(1.0, 0.6, 0.3, 0.7)
		add_child(s)

	func take_blow(_amount: float, _from: Vector2, _by) -> void:
		hp -= 1
		c.combat.burst(global_position + Vector2(0, -20), Color(1.0, 0.55, 0.18), 8, 10.0, true)
		if hp <= 0:
			life = 0.0

	func _process(delta: float) -> void:
		life -= delta
		if life <= 0.0 and not down:
			down = true
			c._blast(global_position, 60.0, 0.8, {"fire": true, "burn": 0.2})
			queue_free()


## the Hammer of Dawn: out along its aim and back to the hand, striking each foe once each way
class Hammer extends Node2D:
	var c
	var dir := Vector2.RIGHT
	var mult := 1.8
	var mode := 0
	var _out := 0.0
	var _back := false
	var _once := {}
	var _t := 0.0

	func _ready() -> void:
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 16.0, Color(1.0, 0.95, 0.7, 0.35))
		draw_rect(Rect2(-3, -12, 6, 24), Color(1.0, 0.92, 0.6))
		draw_rect(Rect2(-10, -15, 20, 10), Color(1.0, 0.98, 0.85))

	func _process(delta: float) -> void:
		_t += delta
		rotation += delta * 18.0
		var hand: Vector2 = c.hero.global_position + Vector2(0, -24)
		var v := dir * 520.0
		if _back:
			var to := hand - position
			if to.length() < 22.0:
				queue_free()
				return
			v = to.normalized() * 620.0
		position += v * delta
		_out += 520.0 * delta
		if int(_t * 30.0) % 2 == 0:
			c.combat.sparks(position, -v.normalized(), Color(1.0, 0.95, 0.7), 2, 0.5)
		var n: int = c.combat.hit_arc(position, v.normalized(), 22.0, 360.0, {"mult": mult, "kb": 160.0, "stop": 3, "skill": true, "once": _once, "id": "hammer"})
		if n > 0 and mode == 1:                    # Chain: it leaps on from foe to foe
			c._chain(position, 4, 200.0, 1.2 * mult / 1.8, _once.duplicate())
			c.combat.bloom(position, 40.0, Color(1.0, 0.95, 0.7), 0.3)
			queue_free()
			return
		if not _back and (_out >= 260.0 or c._blocked(position + Vector2(0, 22))):
			if mode == 2:                           # Ground slam
				c.combat.pillar(position + Vector2(0, 20), 40.0, 260.0, Color(1.0, 0.95, 0.7), 0.4)
				c._blast(position + Vector2(0, 20), 90.0, 2.0 * mult / 1.8, {"kb": 220.0, "poise": 40.0})
				c.combat.trauma = minf(1.0, c.combat.trauma + 0.3)
				queue_free()
				return
			_back = true
			_once = {}
		if _t > 3.0:
			queue_free()


# ------------------------------------------------------------------------------------------------ the sign on a skill's button
func icon(cv: Control, s: String, at: Vector2, lit: bool, scale := 1.0) -> void:
	if s == "" or not DEF.has(s):
		cv.draw_arc(at, 10.0 * scale, 0.0, TAU, 20, Color(0.4, 0.36, 0.34), 1.5)
		return
	var ic: Array = DEF[s]["ic"]
	var col: Color = (ic[1] as Color) * (1.0 if lit else 0.5)
	col.a = 1.0
	var k := scale
	match str(ic[0]):
		"arc":
			cv.draw_arc(at, 15.0 * k, 0.0, TAU * 0.85, 24, col, 4.0 * k)
		"chev":
			for i in 3:
				cv.draw_line(at + Vector2(-14 + i * 9, -9) * k, at + Vector2(-5 + i * 9, 0) * k, col, 3.0 * k)
				cv.draw_line(at + Vector2(-5 + i * 9, 0) * k, at + Vector2(-14 + i * 9, 9) * k, col, 3.0 * k)
		"orb":
			cv.draw_circle(at + Vector2(6, -2) * k, 7.0 * k, col)
			cv.draw_line(at + Vector2(-14, 6) * k, at + Vector2(2, 0) * k, col.lightened(0.3), 3.0 * k)
		"rings":
			cv.draw_arc(at, 8.0 * k, 0.0, TAU, 20, col, 3.0 * k)
			cv.draw_arc(at, 16.0 * k, 0.0, TAU, 28, col.lightened(0.2), 2.0 * k)
		"sun":
			cv.draw_circle(at, 8.0 * k, col)
			for i in 8:
				var a := TAU * i / 8.0
				cv.draw_line(at + Vector2(cos(a), sin(a)) * 11.0 * k, at + Vector2(cos(a), sin(a)) * 18.0 * k, col, 2.0 * k)
		"shield":
			var pts := PackedVector2Array([at + Vector2(-12, -14) * k, at + Vector2(12, -14) * k, at + Vector2(12, 2) * k, at + Vector2(0, 16) * k, at + Vector2(-12, 2) * k])
			cv.draw_colored_polygon(pts, col.darkened(0.45))
			cv.draw_polyline(pts + PackedVector2Array([pts[0]]), col, 2.5 * k)
		"down":
			cv.draw_line(at + Vector2(0, -17) * k, at + Vector2(0, 6) * k, col, 4.0 * k)
			cv.draw_line(at + Vector2(-8, -2) * k, at + Vector2(0, 8) * k, col, 3.0 * k)
			cv.draw_line(at + Vector2(8, -2) * k, at + Vector2(0, 8) * k, col, 3.0 * k)
			cv.draw_arc(at + Vector2(0, 12) * k, 12.0 * k, PI, TAU, 14, col.lightened(0.2), 2.0 * k)
		"horn":
			for i in 3:
				cv.draw_arc(at + Vector2(-12, 0) * k, (8.0 + i * 7.0) * k, -0.7, 0.7, 10, col, 3.0 * k)
		"spin":
			var prev := at
			for i in 28:
				var a2 := i * 0.5
				var p := at + Vector2(cos(a2), sin(a2)) * (1.0 + i * 0.6) * k
				if i > 0:
					cv.draw_line(prev, p, col, 2.5 * k)
				prev = p
		"jump":
			cv.draw_arc(at + Vector2(0, 8) * k, 14.0 * k, PI, TAU, 16, col, 3.0 * k)
			cv.draw_line(at + Vector2(14, 8) * k, at + Vector2(8, 0) * k, col, 3.0 * k)
			cv.draw_line(at + Vector2(14, 8) * k, at + Vector2(19, -1) * k, col, 3.0 * k)
		"star":
			for i in 4:
				var a3 := PI * i / 4.0
				cv.draw_line(at - Vector2(cos(a3), sin(a3)) * 15.0 * k, at + Vector2(cos(a3), sin(a3)) * 15.0 * k, col, 2.5 * k)
			cv.draw_circle(at, 5.0 * k, col.lightened(0.3))
		"step":
			cv.draw_circle(at + Vector2(-11, 6) * k, 4.0 * k, col.darkened(0.3))
			cv.draw_dashed_line(at + Vector2(-8, 4) * k, at + Vector2(8, -6) * k, col, 2.0 * k, 4.0 * k)
			cv.draw_circle(at + Vector2(11, -7) * k, 6.0 * k, col)
		"fan":
			for i in 5:
				var a4 := -PI * 0.5 + (i - 2) * 0.38
				cv.draw_line(at + Vector2(0, 12) * k, at + Vector2(0, 12) * k + Vector2(cos(a4), sin(a4)) * 26.0 * k, col, 2.5 * k)
		"moon":
			cv.draw_circle(at, 13.0 * k, col)
			cv.draw_circle(at + Vector2(6, -4) * k, 11.0 * k, Color(0.07, 0.05, 0.07))
		"trap":
			cv.draw_arc(at, 13.0 * k, 0.0, TAU, 20, col, 2.5 * k)
			for i in 6:
				var a5 := TAU * i / 6.0
				cv.draw_line(at + Vector2(cos(a5), sin(a5)) * 13.0 * k, at + Vector2(cos(a5), sin(a5)) * 6.0 * k, col.lightened(0.3), 2.0 * k)
		"mark":
			cv.draw_arc(at, 12.0 * k, 0.0, TAU, 20, col, 2.5 * k)
			cv.draw_line(at + Vector2(-17, 0) * k, at + Vector2(-6, 0) * k, col, 2.0 * k)
			cv.draw_line(at + Vector2(17, 0) * k, at + Vector2(6, 0) * k, col, 2.0 * k)
			cv.draw_line(at + Vector2(0, -17) * k, at + Vector2(0, -6) * k, col, 2.0 * k)
			cv.draw_line(at + Vector2(0, 17) * k, at + Vector2(0, 6) * k, col, 2.0 * k)
		"paw":
			cv.draw_circle(at + Vector2(0, 5) * k, 8.0 * k, col)
			for i in 4:
				cv.draw_circle(at + Vector2(-11 + i * 7.3, -8 + absf(i - 1.5) * 3.0) * k, 3.5 * k, col)
		"bird":
			cv.draw_line(at + Vector2(-16, -6) * k, at + Vector2(0, 4) * k, col, 3.5 * k)
			cv.draw_line(at + Vector2(16, -6) * k, at + Vector2(0, 4) * k, col, 3.5 * k)
			cv.draw_line(at + Vector2(0, 4) * k, at + Vector2(0, 12) * k, col, 2.5 * k)
		"arrow":
			cv.draw_line(at + Vector2(-15, 10) * k, at + Vector2(13, -10) * k, col, 3.0 * k)
			cv.draw_line(at + Vector2(13, -10) * k, at + Vector2(4, -9) * k, col, 3.0 * k)
			cv.draw_line(at + Vector2(13, -10) * k, at + Vector2(11, -1) * k, col, 3.0 * k)
		"wall":
			for i in 5:
				var h := 10.0 + 6.0 * sin(i * 1.9 + 1.0)
				cv.draw_line(at + Vector2(-14 + i * 7, 12) * k, at + Vector2(-14 + i * 7, 12 - h - 8.0) * k, col, 4.0 * k)
		"bell":
			var bp := PackedVector2Array([at + Vector2(-4, -14) * k, at + Vector2(4, -14) * k, at + Vector2(9, 4) * k, at + Vector2(14, 9) * k, at + Vector2(-14, 9) * k, at + Vector2(-9, 4) * k])
			cv.draw_colored_polygon(bp, col)
			cv.draw_circle(at + Vector2(0, 13) * k, 3.5 * k, col.lightened(0.3))
		"cross":
			cv.draw_rect(Rect2(at + Vector2(-4, -14) * k, Vector2(8, 28) * k), col)
			cv.draw_rect(Rect2(at + Vector2(-14, -4) * k, Vector2(28, 8) * k), col)
		"beam":
			var tp := PackedVector2Array([at + Vector2(-15, 0) * k, at + Vector2(15, -12) * k, at + Vector2(15, 12) * k])
			cv.draw_colored_polygon(tp, Color(col.r, col.g, col.b, 0.55))
			cv.draw_circle(at + Vector2(-13, 0) * k, 5.0 * k, col)
		"lamp":
			cv.draw_line(at + Vector2(0, 16) * k, at + Vector2(0, -2) * k, col.darkened(0.4), 3.5 * k)
			cv.draw_circle(at + Vector2(0, -7) * k, 8.0 * k, col)
			cv.draw_circle(at + Vector2(0, -7) * k, 4.0 * k, Color(1, 1, 0.9))
		"hammer":
			cv.draw_line(at + Vector2(-10, 14) * k, at + Vector2(4, -4) * k, col.darkened(0.3), 4.0 * k)
			cv.draw_set_transform(at + Vector2(6, -7) * k, -0.9, Vector2.ONE)
			cv.draw_rect(Rect2(Vector2(-10, -6) * k, Vector2(20, 12) * k), col)
			cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"dome":
			cv.draw_arc(at + Vector2(0, 10) * k, 16.0 * k, PI, TAU, 18, col, 3.0 * k)
			cv.draw_line(at + Vector2(-16, 10) * k, at + Vector2(16, 10) * k, col, 3.0 * k)
			cv.draw_circle(at + Vector2(0, 4) * k, 3.5 * k, col.lightened(0.3))
		_:
			cv.draw_circle(at, 10.0 * k, col)
