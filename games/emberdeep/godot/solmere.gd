extends Node
## Claude, 2026-12-10: Solmere, the Sunlit City (Sir: "a beautiful large city with new npcs quest inns with rooms and
## floors soldiers barracks the city has to look bright and warm unlike the rest factions missions ... a guild ...
## interesting npcs and quest more new pets"). The one place the ash never reached: its Sun Beacon has burned since
## before the fall. A ship from any port's pier takes you there (and brings you back); city.gd draws its streets.
## This file is what the city KNOWS - it lives all game long, in the city or out of it:
##   * THREE FACTIONS, each with a head who gives missions out in the world (the game's own kinds of work) and a
##     standing that rises with them - Stranger, Known, Trusted, Honoured, Champion - with a lasting gift at each:
##       the Sunguard (Sergeant Maren Ironeye, the barracks): hunts, named foes, dungeons to clear;
##       the Gilded League (Merchant Prince Odo Vantry, the Counting House): cargo, places to find, herbs;
##       the Dawn Choir (Priestess Seren Ilvane, the Temple of Dawn): the undead, crypts, rifts, beacons.
##   * THE WAYFARERS' LODGE (the guildhall): a job board with three contracts at a time from any of them, paid
##     better the higher your compass - Copper, Silver, Gold, Sunsteel - and an agent of each of the realm's five
##     guilds under one roof. The guildmaster's charter upstairs is the Lodge's long quest.
##   * ITS PEOPLE AND THEIR QUESTS: thirteen named people with work that is their own - the hostess's larder, the
##     sergeant's stripes, the recruit's lost helm, the keeper's runaway fox, the child's hide-and-seek, the
##     alchemist's flask, the captain's beacon, the champion's record, the veiled guest's letter ...
##   * THE GILDED HEARTH: an inn of four floors - the cellar and its dice table, the common room, the guest rooms
##     (a bed is yours once rented), the Sun Suite with its bath.
##   * THE BARRACKS: mess hall, bunk room and the commander's office; out in the yard the drill at the dummies
##     (twelve seconds, as much harm as you can) counts for the Sunguard once a day.
## Champion with all three, the Consul receives you in the palace.

## Claude, 2026-12-10: the city's own facts are vars now (they were consts), so a second city - Lumenhollow, lumen.gd -
## can stand on this file and bring its own people, quests and rooms.
var NAME := "Solmere"
var KEY := "sol"                          # the start of its rooms' names
var FARE := 30
const TIERS := ["Stranger", "Known", "Trusted", "Honoured", "Champion"]
const TIER_PTS := [0, 2, 5, 9, 14]
const WARM := Color(1.0, 0.92, 0.75)
const GOOD := Color(0.75, 0.95, 0.6)
const DIM := Color(0.72, 0.7, 0.66)
var FACTIONS := {
	"sun": {"name": "the Sunguard", "short": "Sunguard", "head": "maren", "col": Color(1.0, 0.8, 0.35),
		"kinds": ["hunt_many", "slay", "clear_dungeon", "hunt"],
		"gifts": ["", "Soldier's rations: potions mend a tenth more", "Drilled: +6% damage", "Shield wall: 8% less harm",
			"Captain of the Sun: +6% damage more, +3% critical chance"]},
	"league": {"name": "the Gilded League", "short": "League", "head": "odo", "col": Color(0.85, 0.7, 1.0),
		"kinds": ["cargo_port", "find_wild", "herbs", "hunt"],
		"gifts": ["", "A member's price: everything 5% cheaper", "A share of the trade: +10% gold", "A partner's price: 5% cheaper again",
			"A seat at the table: 60 gold of dividends every dawn"]},
	"dawn": {"name": "the Dawn Choir", "short": "Dawn Choir", "head": "seren", "col": Color(1.0, 0.95, 0.7),
		"kinds": ["hunt_undead", "clear_crypt", "rift", "beacon", "hunt_shade"],
		"gifts": ["", "Morning lessons: +5% experience", "The Choir's flask: one more potion on your belt", "A long blessing: blessings last twice as long",
			"Dawn-touched: +8% experience more, 5% less harm"]},
}
var FACTION_ORDER := ["sun", "league", "dawn"]
const LODGE_RANKS := [[0, "Copper compass"], [4, "Silver compass"], [10, "Gold compass"], [18, "Sunsteel compass"]]
## id -> [name, picture, "c" (assets/city.png) or "s" (the game's sheet), what they say first]
var NPCS := {
	"marigold": ["Marigold Fenn, hostess of the Gilded Hearth", "hostess", "c", "Welcome to the Gilded Hearth, love! Four floors, hot water and the best sun-pie south of anywhere. Sit, sit."],
	"bruno": ["Bruno Halloran, the cook", "cook", "c", "Don't touch the pot. Don't LOOK at the pot. ...You may smell the pot."],
	"veil": ["The Veiled Guest", "veiled", "c", "You walk softly for a sword-arm. Good. I have a letter, and no wish to be seen delivering it."],
	"maren": ["Sergeant Maren Ironeye", "sergeant", "c", "Eyes front. The Sunguard holds this city's walls and the roads beyond them. If you can swing that thing, I have work."],
	"aldric": ["Commander Aldric Vale", "commander", "c", "Forty years I have kept this light burning. The dark beyond the sea is patient. So am I."],
	"tam": ["Recruit Tam Aldery", "recruit", "c", "Oh! Sorry - sir - ma'am - I thought you were the Sergeant. Please don't tell the Sergeant."],
	"wren": ["Guildmaster Aldous Wren", "guildmaster", "c", "Every road on my maps was walked by someone like you first. Sit down. Let us find you a road."],
	"mirelle": ["Mirelle Quill, clerk of the Lodge", "clerk", "c", "Name, calling, next of kin. ...A joke. Mostly. The board is behind you; sign what you take."],
	"pia": ["Pia Thistledown, keeper of the Menagerie", "keeper", "c", "Hello! Mind the crab. Every creature here wants a road to walk and someone to walk it with."],
	"seren": ["Priestess Seren Ilvane", "priestess", "c", "The dawn is not a promise, traveller. It is a labour. The Choir sings it up every morning. Will you carry a verse?"],
	"odo": ["Merchant Prince Odo Vantry", "prince", "c", "Ah, a pair of honest hands! Rare stock. The League moves the realm's bread, and bread needs carrying."],
	"hale": ["Captain Hale Dorn", "sailor", "c", "Forty winters at sea and the best sight is still that Beacon over the harbour wall. Keeps a man honest."],
	"nettle": ["Nettle", "child", "c", "I'm the best hider in Solmere. Nobody ever finds me. Bet you can't either."],
	"fizz": ["Fizz the juggler", "juggler", "c", "Three balls, two hands, one hat for coins! The arithmetic of joy, friend."],
	"embersnap": ["Quillon Embersnap, alchemist", "alchemist", "c", "Stand back from the green one. And the red one. In fact, simply stand back."],
	"varro": ["Varro the Unbroken", "champion", "c", "Twelve seasons on the sand and nobody has put me on my back. The Pit under the arena is where I learned how."],
	"consul": ["Consul Aurelia Sunmere", "lady_sun", "c", "Solmere does not have kings. It has a beacon, and people who keep it lit. I am told you are one of them."],
	"rosa": ["Old Rosa, the palace gardener", "gardener", "c", "Mind the tulips. Sixty years of tulips, and one fox kit can undo the lot before breakfast."],
	"dart": ["Dart the courier", "courier", "c", "Can't stop - well, I can stop a LITTLE. Letters don't run themselves. Although..."],
}
## the long and short of each quest; steps: t = bring / task / talk / find / drill / pit / night / look
var QUESTS := {
	"larder": {"name": "A Full Larder", "giver": "marigold", "pitch": "the kitchen is short of fish and herbs",
		"steps": [
			{"t": "bring", "what": {"fish": 3, "herb": 2}, "ask": "Bruno's sun-pie needs three fresh fish and two herbs, and the boats are late. Any river will do for the fish; herbs grow by the old shrines. Bring them and the first slice is yours.",
				"done": "Oh, you treasure! Take these down... no, take them to Bruno yourself. He likes to glare at whoever caught them."},
			{"t": "talk", "who": "bruno", "row": "Give Bruno the fish (from Marigold)", "done": "Hm. Fresh. Gutted badly, but fresh. ...Sit. Eat. Tell no one I was kind."}],
		"reward": {"gold": 90, "xp": 120, "flag": "sunpie", "pts": {"league": 1}, "words": "Sun-pie is on the Hearth's menu for you now: more harm AND more to learn, for ten minutes."}},
	"stripes": {"name": "Earn Your Stripes", "giver": "maren", "pitch": "prove yourself to the Sunguard",
		"steps": [
			{"t": "drill", "need": 60, "ask": "Words are cheap. The dummies in the yard are not. Twelve seconds, everything you have. Bring me a drill score of sixty or better.",
				"done": "Sixty. My recruits manage forty and a pulled shoulder. Fine. Now something that hits back."},
			{"t": "task", "kinds": ["slay", "hunt_many"], "ask": "There is a name on my wall that has been there too long.", "done": "It is off my wall. One more thing, and it is the hard one."},
			{"t": "pit", "need": 5, "ask": "Under the arena is the Ember Pit. Wave after wave. Stand through five of them - Varro at the arena door will let you down - and come back.",
				"done": "Five waves. Then you stand a line as well as any of mine."}],
		"reward": {"gold": 200, "xp": 300, "pts": {"sun": 3}, "pet": "pup", "words": "And take this one. He failed out of the kennels for being too friendly. Name's Biscuit."}},
	"helm": {"name": "The Lost Helm", "giver": "tam", "pitch": "a recruit has lost his helmet",
		"steps": [
			{"t": "find", "spot": "helm", "hint": "somewhere along the harbour quay", "ask": "I was on harbour watch and I took my helm off for ONE minute to look at a crab and now it's gone and inspection is tomorrow. It's somewhere on the quay. Please.",
				"done": "A helmet, wedged between two crates on the quay, a small crab living in it. You evict the crab."},
			{"t": "talk", "who": "tam", "row": "Give Tam his helmet", "done": "You found it! And it smells of fish! That's fine, everything here smells of fish! Thank you thank you -"}],
		"reward": {"gold": 60, "xp": 90, "pts": {"sun": 1}, "words": "Tam presses his saved-up pay into your hand before you can refuse."}},
	"charter": {"name": "The Sunlit Charter", "giver": "wren", "pitch": "the Lodge's old charter of the three roads", "needs_lodge": true,
		"steps": [
			{"t": "task", "kinds": ["find_wild", "beacon"], "ask": "The Lodge's charter asks three roads of every full member. The first is the Road of Finding: go where the map is blank.",
				"done": "So it IS there. I shall ink it in tonight. The second road is darker."},
			{"t": "task", "kinds": ["clear_dungeon", "clear_crypt"], "ask": "The Road of Depths: something sits in the dark and calls it home. Evict it.", "done": "Good. The third road is the one that matters."},
			{"t": "task", "kinds": ["rift", "hunt_shade", "hunt_undead"], "ask": "The Road of Dawn: push the dark back, even a hand's width. That is all any of us do.", "done": "A hand's width. Yes. Come upstairs and sign."},
			{"t": "talk", "who": "wren", "row": "Sign the Sunlit Charter", "done": "Three roads walked. Your name goes in the book under mine - and Quill here has been waiting for someone worth following."}],
		"reward": {"gold": 400, "xp": 500, "renown": 40, "pet": "owl", "lodge": 3, "words": "Quill the owl settles on your shoulder as if it had always been hers."}},
	"runaway": {"name": "The Runaway", "giver": "pia", "pitch": "a fox kit has slipped its basket",
		"steps": [
			{"t": "talk", "who": "rosa", "row": "Ask about a fox kit in the gardens", "ask": "Ember's got out again! A little fox, tail like a candle. She loves the palace gardens - old Rosa the gardener will have seen her, and will have OPINIONS.",
				"done": "That menace! Dug up a whole bed by the east hedge not an hour gone. Go quiet, mind - she bolts if you stamp."},
			{"t": "find", "spot": "fox", "hint": "by the east hedge of the palace gardens", "done": "A small fox with a flame-tipped tail looks up from a ruined tulip bed, entirely without shame, and trots to your heel."},
			{"t": "talk", "who": "pia", "row": "Bring Ember back to Pia", "done": "Ember! ...Oh. Look at that. She's never followed ANYONE. I think she's picked, and it isn't me."}],
		"reward": {"gold": 40, "xp": 150, "pet": "emberfox", "words": "Ember the fox is yours: her nip sets a foe alight."}},
	"hide": {"name": "Best Hider in Solmere", "giver": "nettle", "pitch": "a game of hide-and-seek",
		"steps": [
			{"t": "find", "spot": "hide1", "hint": "she likes the smell of bread", "ask": "Count to twenty! No peeking! I'm going where it smells the nicest!", "done": "\"AW. How'd you... Again! Somewhere you'd NEVER look!\""},
			{"t": "find", "spot": "hide2", "hint": "where the soldiers leave their tents", "done": "\"The soldiers never see me here! ...One more. This one's impossible.\""},
			{"t": "find", "spot": "hide3", "hint": "as far as the stone goes into the sea", "done": "\"...Okay. You're the second best hider-finder in Solmere. After me.\""},
			{"t": "talk", "who": "nettle", "row": "Claim your prize from Nettle", "done": "A deal's a deal. This was my lucky hare. He's bored of winning."}],
		"reward": {"gold": 0, "xp": 180, "pet": "hare", "words": "Thistle the hare is yours: a little more learned from every fight."}},
	"flask": {"name": "The Sunfire Flask", "giver": "embersnap", "pitch": "an experiment wants ingredients",
		"steps": [
			{"t": "bring", "what": {"herb": 4, "ash": 2}, "ask": "I am ONE distillation from a flask that holds half again what a flask should. Four herbs, two measures of ash from a burnt foe. Do not ask what the ash is for.",
				"done": "Yes. YES. Stand back. Further. ...It didn't explode! It usually explodes!"}],
		"reward": {"gold": 0, "xp": 200, "flag": "flask", "words": "The Sunfire Flask: one more potion on your belt, for good."}},
	"keeper": {"name": "The Beacon's Keeper", "giver": "hale", "pitch": "an old captain cannot climb the stair",
		"steps": [
			{"t": "look", "ask": "My knees won't take the Beacon stair any more. Go up for me after dark, look out past the harbour wall and tell me what you see. Forty years I have watched for a sail that never came back.",
				"done": "From the top of the Sun Beacon, by night: the harbour's lamps, the black water - and far out, very small, one light that answers."},
			{"t": "talk", "who": "hale", "row": "Tell Captain Hale what you saw", "done": "A light. That answers. ...She always said she'd signal. Forty years. Here - my glass. I've no more need to watch."}],
		"reward": {"gold": 150, "xp": 220, "renown": 15, "pts": {"dawn": 1}, "words": "The captain's spyglass shows you the coast: the map fills in around every port."}},
	"record": {"name": "The Champion's Record", "giver": "varro", "pitch": "ten waves of the Ember Pit",
		"steps": [
			{"t": "pit", "need": 10, "ask": "My best in the Pit was ten waves before they carried me out grinning. Match it and I'll call you equal in front of the whole arena.",
				"done": "TEN! SOLMERE! LOOK AT THIS ONE!"}],
		"reward": {"gold": 350, "xp": 400, "renown": 25, "pts": {"sun": 2}, "words": "The arena chants your name. Varro buys the first round, and the second."}},
	"letter": {"name": "A Letter by Night", "giver": "veil", "pitch": "a sealed letter for the palace", "night": true,
		"steps": [
			{"t": "talk", "who": "consul_guard", "row": "Hand over the sealed letter", "ask": "Take this to the guard at the palace doors. Say nothing. Read nothing. You will be paid for the nothing.",
				"done": "The guard reads the seal, goes pale, and vanishes inside. When he returns he will not meet your eye."},
			{"t": "night", "who": "veil", "row": "Tell her it is done", "done": "Then the Consul knows what moves under her city. You have done Solmere a service it will never hear of. Here - a word that opens doors in darker towns than this."}],
		"reward": {"gold": 180, "xp": 200, "secret": "hands", "words": "She whispers where the Gloam Hands meet, in the towns of the mainland."}},
	"late": {"name": "The Late Shipment", "giver": "odo", "pitch": "a cargo that should have sailed",
		"steps": [
			{"t": "task", "kinds": ["cargo_port", "herbs"], "ask": "A cargo of mine sits on the wrong dock while a buyer taps his fingers. Carry it and I shall remember your name, which in this city is worth more than coin. Slightly.",
				"done": "Delivered! The buyer has stopped tapping. Now - a smaller matter, closer to home."},
			{"t": "talk", "who": "hale", "row": "Ask Captain Hale about Odo's debt", "done": "Odo's debt? Hah! Tell that silk purse the Tide forgave it years back. I only kept it on the books to watch him sweat."},
			{"t": "talk", "who": "odo", "row": "Tell Odo the debt is forgiven", "done": "Forgiven? FORGIVEN? I have been sweating for six YEARS - ...Ahem. Splendid news. Splendid."}],
		"reward": {"gold": 260, "xp": 260, "pts": {"league": 2}, "words": "Odo doubles your fee out of sheer relief."}},
	"verse": {"name": "A Verse for the Dead", "giver": "seren", "pitch": "the restless dead beyond the sea",
		"steps": [
			{"t": "task", "kinds": ["hunt_undead", "clear_crypt"], "ask": "Out past our light the dead walk because nobody sang them down. Lay some to rest, and bring back a measure of their ash for the morning rite.",
				"done": "They are quiet. Now the ash, for the rite."},
			{"t": "bring", "what": {"ash": 2}, "who": "seren", "done": "Thank you. At dawn the Choir will sing them a verse. They will have your name in it."}],
		"reward": {"gold": 140, "xp": 260, "pts": {"dawn": 2}, "words": "A lasting blessing: the Choir's song follows you."}},
	"champion": {"name": "Champion of Solmere", "giver": "consul", "pitch": "the city's highest honour", "needs_all": true,
		"steps": [
			{"t": "talk", "who": "consul", "row": "Kneel, and be named Champion of Solmere", "ask": "",
				"done": "Then rise, Champion. This city has one treasure it does not sell: the last of the sun drakes hatched in the Beacon's fire. She has been waiting for a keeper."}],
		"reward": {"gold": 1000, "xp": 1200, "renown": 80, "pet": "drake", "words": "Sol the sun drake unfurls on your arm. All Solmere's bells ring."}},
}
var QUEST_ORDER := ["larder", "stripes", "helm", "charter", "runaway", "hide", "flask", "keeper", "record", "letter", "late", "verse", "champion"]
const MAT_WORDS := {"fish": "fish", "herb": "herbs", "ash": "ash", "ore": "ore", "hide": "hides"}
const DRILL_SEC := 12.0
## the buildings one can go into and their floors. room: the kind the room is furnished as; cols x rows in tiles
var HOUSES := {
	"inn": {"name": "the Gilded Hearth", "first": "hall", "floors": {
		"cellar": {"name": "the cellar of the Gilded Hearth", "w": 14, "d": 6, "floor": "f_sunstone", "wall": "w_sunstone", "nodoor": true},
		"hall": {"name": "the Gilded Hearth", "w": 20, "d": 8, "floor": "f_sunplanks", "wall": "w_plaster"},
		"rooms": {"name": "the guest rooms", "w": 22, "d": 6, "floor": "f_sunplanks", "wall": "w_plaster", "nodoor": true},
		"suite": {"name": "the Sun Suite", "w": 13, "d": 6, "floor": "f_carpet", "wall": "w_plaster", "nodoor": true}}},
	"barracks": {"name": "the Sunguard barracks", "first": "mess", "floors": {
		"mess": {"name": "the barracks' mess hall", "w": 20, "d": 8, "floor": "f_sunstone", "wall": "w_sunstone"},
		"bunks": {"name": "the bunk room", "w": 19, "d": 6, "floor": "f_sunplanks", "wall": "w_sunstone", "nodoor": true},
		"office": {"name": "the commander's office", "w": 13, "d": 6, "floor": "f_carpet", "wall": "w_sunstone", "nodoor": true}}},
	"guild": {"name": "the Wayfarers' Lodge", "first": "hall", "floors": {
		"hall": {"name": "the Wayfarers' Lodge", "w": 20, "d": 8, "floor": "f_marble", "wall": "w_plaster"},
		"study": {"name": "the guildmaster's study", "w": 14, "d": 6, "floor": "f_carpet", "wall": "w_plaster", "nodoor": true}}},
	"temple": {"name": "the Temple of Dawn", "first": "nave", "floors": {
		"nave": {"name": "the Temple of Dawn", "w": 17, "d": 10, "floor": "f_marble", "wall": "w_plaster"}}},
	"menagerie": {"name": "the Menagerie", "first": "shop", "floors": {
		"shop": {"name": "the Menagerie", "w": 14, "d": 6, "floor": "f_sunplanks", "wall": "w_timber"}}},
	"league": {"name": "the League's Counting House", "first": "floor", "floors": {
		"floor": {"name": "the Counting House", "w": 15, "d": 6, "floor": "f_marble", "wall": "w_plaster"}}},
	"alchemist": {"name": "Embersnap's workshop", "first": "shop", "floors": {
		"shop": {"name": "Embersnap's workshop", "w": 12, "d": 6, "floor": "f_sunstone", "wall": "w_sunstone"}}},
	"smith": {"name": "the Golden Anvil", "first": "shop", "floors": {
		"shop": {"name": "the Golden Anvil", "w": 13, "d": 6, "floor": "f_sunstone", "wall": "w_sunstone"}}},
	"market": {"name": "the Sunway Emporium", "first": "shop", "floors": {
		"shop": {"name": "the Sunway Emporium", "w": 13, "d": 6, "floor": "f_sunplanks", "wall": "w_plaster"}}},
	"bakery": {"name": "the Honeycrust bakery", "first": "shop", "floors": {
		"shop": {"name": "the Honeycrust bakery", "w": 12, "d": 6, "floor": "f_sunplanks", "wall": "w_plaster"}}},
	"palace": {"name": "the Palace of the Sun", "first": "hall", "floors": {
		"hall": {"name": "the Palace of the Sun", "w": 21, "d": 9, "floor": "f_marble", "wall": "w_plaster"}}},
	"beacon": {"name": "the Sun Beacon", "first": "top", "floors": {
		"top": {"name": "the Sun Beacon", "w": 9, "d": 6, "floor": "f_sunstone", "wall": "w_sunstone"}}},
	"house": {"name": "a Solmere home", "first": "room", "floors": {
		"room": {"name": "a Solmere home", "w": 11, "d": 6, "floor": "f_sunplanks", "wall": "w_plaster"}}},
}
## what stands in each room: [picture, where, use, light]   (a "k:<npc>" stands by the station whose use is given as "where")
var RECIPES := {
	"inn/cellar": [["i_stairs", "corner", "stairs:hall", ""], ["i_kegs", "back", "", ""], ["i_kegs", "back", "", ""], ["i_barrel", "corner", "", ""],
		["i_roundtable", "center", "sol:dice", "candle"], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""], ["i_crates", "side", "", ""],
		["i_sacks", "side", "", ""], ["i_chest", "corner", "chest", ""], ["i_candles", "side", "", "candle"], ["i_barrel", "side", "", ""]],
	"inn/hall": [["i_bar", "bar", "npc:marigold", "candle"], ["k:marigold", "npc:marigold", "", ""], ["i_kegs", "back", "", ""], ["i_hearth", "back", "npc:bruno", "hearth"],
		["k:bruno", "npc:bruno", "", ""], ["i_stairs", "corner", "stairs:rooms", ""], ["i_stairs", "corner", "stairs:cellar", ""], ["i_stage", "back", "sol:stage", "candle"],
		["i_rug", "rug", "", ""], ["i_roundtable", "center", "", "candle"], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""],
		["i_roundtable", "center", "", "candle"], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""], ["i_roundtable", "center", "", ""],
		["i_stool", "around", "", ""], ["i_longtable", "center", "", "candle"], ["i_bench", "side", "", ""], ["i_shelf", "back", "", ""],
		["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["i_barrel", "corner", "", ""],
		["i_roundtable", "center", "", "candle"], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""], ["i_table", "center", "", ""],
		["i_chair", "around", "", ""], ["i_chair", "around", "", ""], ["i_plant", "side", "", ""], ["i_bench", "side", "", ""]],
	"inn/rooms": [["i_stairs", "corner", "stairs:hall", ""], ["i_stairs", "corner", "stairs:suite", ""],
		["i_divider", "row", "", ""], ["i_bed", "row", "sol:bed", ""], ["gap", "row", "", ""],
		["i_divider", "row", "", ""], ["i_bed", "row", "sol:bed", ""], ["gap", "row", "", ""],
		["i_divider", "row", "", ""], ["i_bed", "row", "sol:bed", ""], ["gap", "row", "", ""],
		["i_divider", "row", "", ""], ["i_bed", "row", "sol:bed", ""], ["gap", "row", "", ""], ["i_divider", "row", "", ""],
		["i_rug", "rug", "", ""], ["i_chest", "side", "chest", ""], ["i_plant", "side", "", ""], ["i_plant", "side", "", ""],
		["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["i_bench", "side", "", ""]],
	"inn/suite": [["i_stairs", "corner", "stairs:rooms", ""], ["i_finebed", "back", "sol:finebed", ""], ["i_bath", "corner", "sol:bath", ""], ["i_hearth", "back", "warm", "hearth"],
		["i_rug", "rug", "", ""], ["i_table", "center", "", "candle"], ["i_chair", "around", "", ""], ["i_bookcase", "back", "", ""],
		["i_telescope", "side", "sol:balcony", ""], ["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"], ["i_chest", "side", "chest", ""]],
	"barracks/mess": [["i_desk", "bar", "npc:maren", "candle"], ["k:maren", "npc:maren", "", ""], ["i_stairs", "corner", "stairs:bunks", ""], ["i_hearth", "back", "warm", "hearth"],
		["i_banner", "back", "", ""], ["i_banner", "back", "", ""], ["i_rack", "back", "", ""], ["i_longtable", "center", "", "candle"], ["i_bench", "side", "", ""],
		["i_longtable", "center", "", "candle"], ["i_armor", "side", "", ""], ["i_armor", "side", "", ""], ["i_barrel", "corner", "", ""], ["i_crates", "corner", "", ""],
		["c_board", "back", "sol:orders", ""], ["i_candles", "side", "", "candle"], ["i_kegs", "back", "", ""]],
	"barracks/bunks": [["i_stairs", "corner", "stairs:mess", ""], ["i_stairs", "corner", "stairs:office", ""], ["i_bunk", "back", "sol:bunk", ""], ["i_bunk", "back", "sol:bunk", ""],
		["i_bunk", "back", "sol:bunk", ""], ["i_bunk", "back", "sol:bunk", ""], ["i_rack", "back", "", ""], ["i_chest", "side", "chest", ""], ["i_armor", "side", "", ""],
		["i_table", "center", "", "candle"], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""], ["i_barrel", "corner", "", ""], ["i_candles", "side", "", "candle"]],
	"barracks/office": [["i_stairs", "corner", "stairs:bunks", ""], ["i_desk", "bar", "npc:aldric", "candle"], ["k:aldric", "npc:aldric", "", ""], ["i_banner", "back", "", ""],
		["i_banner", "back", "", ""], ["i_maptable", "center", "sol:warmap", "candle"], ["i_bookcase", "back", "", ""], ["i_armor", "side", "", ""],
		["i_trophy", "back", "", ""], ["i_rug", "rug", "", ""], ["i_candles", "side", "", "candle"], ["i_chest", "corner", "chest", ""]],
	"guild/hall": [["i_counter", "bar", "npc:mirelle", "candle"], ["k:mirelle", "npc:mirelle", "", ""], ["c_board", "back", "sol:board", ""], ["i_stairs", "corner", "stairs:study", ""],
		["i_hearth", "back", "warm", "hearth"], ["i_trophy", "back", "", ""], ["i_trophy", "back", "", ""], ["i_banner", "back", "", ""], ["i_rug", "rug", "", ""],
		["i_maptable", "center", "", "candle"], ["i_roundtable", "center", "", "candle"], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""],
		["i_bookcase", "back", "", ""], ["i_bench", "side", "", ""], ["i_armor", "side", "", ""], ["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"],
		["i_candles", "side", "", "candle"]],
	"guild/study": [["i_stairs", "corner", "stairs:hall", ""], ["i_desk", "bar", "npc:wren", "candle"], ["k:wren", "npc:wren", "", ""], ["i_bookcase", "back", "", ""],
		["i_bookcase", "back", "", ""], ["i_maptable", "center", "lookout", "candle"], ["i_telescope", "side", "", ""], ["i_trophy", "back", "", ""], ["i_rug", "rug", "", ""],
		["i_chest", "corner", "chest", ""], ["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"]],
	"temple/nave": [["i_altar", "altar", "npc:seren", "altar"], ["k:seren", "npc:seren", "", ""], ["i_banner", "back", "", ""], ["i_banner", "back", "", ""],
		["i_pew", "pews", "", ""], ["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"],
		["i_plant", "corner", "", ""], ["i_plant", "corner", "", ""]],
	"menagerie/shop": [["i_counter", "bar", "npc:pia", "candle"], ["k:pia", "npc:pia", "", ""], ["c_cage", "back", "", ""], ["c_cage", "back", "", ""], ["i_petbed", "side", "", ""],
		["i_petbed", "side", "", ""], ["i_petbed", "center", "", ""], ["i_sacks", "corner", "", ""], ["i_shelf", "back", "", ""], ["i_plant", "corner", "", ""],
		["i_rug", "rug", "", ""], ["i_candles", "side", "", "candle"], ["i_barrel", "corner", "", ""]],
	"league/floor": [["i_counter", "bar", "npc:odo", "candle"], ["k:odo", "npc:odo", "", ""], ["i_bookcase", "back", "", ""], ["i_bookcase", "back", "", ""],
		["i_chest", "side", "", ""], ["i_chest", "side", "", ""], ["i_table", "center", "", "candle"], ["i_chair", "around", "", ""], ["i_chair", "around", "", ""],
		["i_rug", "rug", "", ""], ["i_crates", "corner", "", ""], ["i_sacks", "corner", "", ""], ["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"]],
	"alchemist/shop": [["i_cauldron", "center", "npc:embersnap", "fire"], ["k:embersnap", "npc:embersnap", "", ""], ["i_herbs", "back", "", ""], ["i_shelf", "back", "", ""],
		["i_shelf", "back", "", ""], ["i_bookcase", "back", "", ""], ["i_barrel", "corner", "", ""], ["i_crates", "corner", "", ""], ["i_candles", "side", "", "candle"]],
	"smith/shop": [["i_forge", "back", "", "forge"], ["i_rack", "back", "", ""], ["i_anvil", "center", "sharpen", ""], ["k_smith", "", "", ""], ["i_grindstone", "side", "", ""],
		["i_barrel", "corner", "", ""], ["i_crates", "corner", "", ""], ["i_armor", "side", "", ""], ["i_armor", "side", "", ""]],
	"market/shop": [["i_bar", "bar", "trade", "candle"], ["k_villager", "", "", ""], ["i_shelf", "back", "", ""], ["i_shelf", "back", "", ""], ["i_rug", "rug", "", ""],
		["i_crates", "corner", "", ""], ["i_barrel", "corner", "", ""], ["i_sacks", "side", "", ""], ["i_candles", "side", "", "candle"], ["i_plant", "corner", "", ""]],
	"bakery/shop": [["i_bar", "bar", "sol:bread", "candle"], ["k_villager", "", "", ""], ["i_hearth", "back", "warm", "hearth"], ["i_shelf", "back", "", ""],
		["i_sacks", "corner", "", ""], ["i_sacks", "side", "", ""], ["i_table", "center", "", ""], ["i_barrel", "corner", "", ""], ["i_candles", "side", "", "candle"]],
	"palace/hall": [["i_throne", "throne", "npc:consul", ""], ["k:consul", "npc:consul", "", ""], ["i_banner", "back", "", ""], ["i_banner", "back", "", ""],
		["i_banner", "back", "", ""], ["i_banner", "back", "", ""], ["i_rug", "rug", "", ""], ["i_armor", "side", "", ""], ["i_armor", "side", "", ""],
		["i_plant", "corner", "", ""], ["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"],
		["i_longtable", "center", "", "candle"]],
	"beacon/top": [["i_stairs", "corner", "", ""], ["i_telescope", "side", "sol:beacon", ""], ["i_maptable", "center", "", "candle"], ["i_barrel", "corner", "", ""],
		["i_crates", "corner", "", ""], ["i_candles", "side", "", "candle"]],
	"house/room": [["i_hearth", "back", "warm", "hearth"], ["i_bed", "corner", "", ""], ["i_cupboard", "back", "", ""], ["i_rug", "rug", "", ""], ["i_table", "center", "", ""],
		["i_chair", "around", "", ""], ["i_chair", "around", "", ""], ["i_shelf", "back", "", ""], ["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"],
		["k_villager", "", "talk", ""]],
}
var USE_LABEL := {"sol:dice": "Sit at the dice table", "sol:stage": "The Hearth's little stage", "sol:bed": "A guest bed", "sol:finebed": "The Sun Suite's bed",
	"sol:bath": "The Sun Suite's bath", "sol:balcony": "Look out from the balcony", "sol:orders": "The orders of the day", "sol:bunk": "A soldier's bunk",
	"sol:warmap": "The commander's map", "sol:board": "The Lodge's job board", "sol:bread": "Buy from the baker", "sol:beacon": "Look out from the Beacon",
	"stairs:hall": "Take the stairs to the hall", "stairs:rooms": "Take the stairs to the guest rooms", "stairs:suite": "Take the stairs to the Sun Suite",
	"stairs:cellar": "Take the stairs down to the cellar", "stairs:mess": "Take the stairs down to the mess hall", "stairs:bunks": "Take the stairs to the bunk room",
	"stairs:office": "Take the stairs to the commander's office", "stairs:study": "Take the stairs to the guildmaster's study"}
var HOME_TALK := ["\"Thirty years in Solmere and I still wake up surprised it's warm.\"", "\"The Beacon? My gran lit it once, when the keeper had the flu. Proudest day of her life.\"",
	"\"You've come from across the water? They say it's all ash there. Sit, eat something.\"", "\"If Marigold offers you the sun-pie, you say yes.\"",
	"\"My boy's with the Sunguard. Sergeant Ironeye frightens him more than the dark does.\"", "\"The Lodge board always has work. Mind the ones marked in red ink.\""]

var main
var play
var combat
var society
var visits := 0
var pts := {"sun": 0, "league": 0, "dawn": 0}
var q := {}                              # quest -> the step it is at (not there: not begun; past the last: done)
var flags := {}                          # small things remembered (tasks given, the room rented, the drill, the dice)
var lodge := -1                          # contracts done for the Lodge (-1: not a member)
var board: Array = []                    # the contracts on the board now
var board_day := -1
var house := ""                          # the building and floor the party is in
var floor_id := ""
var run_t := 0.0                         # Dart's letter: seconds left
var _stipend_day := -1
var _perk_t := 5.0


func setup(m) -> void:
	main = m
	play = m.play
	combat = m.combat
	society = m.society


func _process(delta: float) -> void:
	if main == null or play == null:
		return
	if run_t > 0.0:
		run_t -= delta
		if run_t <= 0.0:
			play._say("Too slow - the letter's hour has passed. Dart takes it back with a sigh.")
	_perk_t -= delta
	if _perk_t <= 0.0:                               # the pie, the bath and the juggler wear off
		_perk_t = 5.0
		if flags.has("pie_t") or flags.has("bath_t"):
			if float(flags.get("pie_t", 0.0)) <= _now():
				flags.erase("pie_t")
			if float(flags.get("bath_t", 0.0)) <= _now():
				flags.erase("bath_t")
			if society != null:
				society.apply_perks()
	if tier("league") >= 4 and main.day_n != _stipend_day and main.day_t > 0.25 and main.day_t < 0.3:
		_stipend_day = main.day_n
		play.add_gold(60)
		play._say("The Gilded League's dividends: 60 gold.")


# ------------------------------------------------------------------------------------------------ standing and gifts
func tier(f: String) -> int:
	var t := 0
	for i in TIER_PTS.size():
		if int(pts.get(f, 0)) >= TIER_PTS[i]:
			t = i
	return t


func lodge_rank() -> int:
	var r := 0
	for i in LODGE_RANKS.size():
		if lodge >= int(LODGE_RANKS[i][0]):
			r = i
	return r


## what the city's standing gives, for society.apply_perks and the prices
func perks() -> Dictionary:
	var p := {"dmg": 0.0, "crit": 0.0, "xp": 0.0, "harm": 1.0, "pot": 0, "price": 0.0, "gold": 0.0, "heal": 0.0, "bless": 1.0}
	var s := tier("sun")
	var l := tier("league")
	var d := tier("dawn")
	if s >= 1:
		p["heal"] = 0.05
	if s >= 2:
		p["dmg"] += 0.06
	if s >= 3:
		p["harm"] *= 0.92
	if s >= 4:
		p["dmg"] += 0.06
		p["crit"] += 0.03
	if l >= 1:
		p["price"] += 0.05
	if l >= 2:
		p["gold"] += 0.10
	if l >= 3:
		p["price"] += 0.05
	if d >= 1:
		p["xp"] += 0.05
	if d >= 2:
		p["pot"] += 1
	if d >= 3:
		p["bless"] = 2.0
	if d >= 4:
		p["xp"] += 0.08
		p["harm"] *= 0.95
	if flags.has("flask"):
		p["pot"] += 1
	if float(flags.get("pie_t", 0.0)) > _now():
		p["dmg"] += 0.10
		p["xp"] += 0.10
	if float(flags.get("bath_t", 0.0)) > _now():
		p["xp"] += 0.05
	return p


func _now() -> float:
	return float(main.day_n) + float(main.day_t)     # in days: a tenth of a day is a minute and a half


func add_pts(f: String, n: int) -> void:
	var t0 := tier(f)
	pts[f] = int(pts.get(f, 0)) + n
	var t1 := tier(f)
	if t1 > t0:
		play._banner("%s: %s" % [str(FACTIONS[f]["short"]).to_upper(), TIERS[t1].to_upper()], str(FACTIONS[f]["gifts"][t1]))
		society.add_renown(10 * t1, "from %s" % FACTIONS[f]["name"])
		society.apply_perks()
		if all_champion():
			play._say(_all_words())


func _all_words() -> String:
	return "Champion with all three of Solmere's factions. The Consul will receive you in the palace."


func all_champion() -> bool:
	return tier("sun") >= 4 and tier("league") >= 4 and tier("dawn") >= 4


## a bounty finished (society.on_bounty): a faction's mission, a Lodge contract, a quest's errand
func on_bounty(b: Dictionary) -> void:
	var f := str(b.get("faction", ""))
	if FACTIONS.has(f):
		add_pts(f, 1)
	if b.has("lodge") and lodge >= 0:
		var r0 := lodge_rank()
		lodge += 1
		if lodge_rank() > r0:
			play._banner("THE WAYFARERS' LODGE", "%s: contracts pay %d%% more" % [LODGE_RANKS[lodge_rank()][1], 15 * lodge_rank()])
	var sq := str(b.get("sq", ""))
	if QUESTS.has(sq) and flags.has("t_" + sq):
		flags.erase("t_" + sq)
		_step_done(sq)


# ------------------------------------------------------------------------------------------------ missions
func _world_at() -> Vector2:
	return main.outside_at()


func _make(kinds: Array) -> Dictionary:
	var at := _world_at()
	var reg: int = main._region_at(at)
	var lv: int = play._region_level(reg)
	var ks := kinds.duplicate()
	ks.shuffle()
	for k in ks:
		var b: Dictionary = society._task_of(str(k), at, reg, lv)
		if not b.is_empty():
			return b
	return {}


func _mission(f: String) -> void:
	var b := _make(FACTIONS[f]["kinds"])
	if b.is_empty():
		play._say("\"Nothing I can put a name to today. Ask again tomorrow, or after your next landfall.\"")
		return
	b["faction"] = f
	b["gold"] = int(int(b["gold"]) * 1.35)
	b["renown"] = 8
	b["title"] = "%s: %s" % [FACTIONS[f]["short"], b["title"]]
	play._add_bounty(b)


func _open_mission(f: String) -> Dictionary:
	for b in play.bounties:
		if str(b.get("faction", "")) == f:
			return b
	return {}


func faction_rows(f: String) -> Array:
	var F: Dictionary = FACTIONS[f]
	var t := tier(f)
	var rows: Array = []
	var nxt := ("%d more for %s" % [TIER_PTS[t + 1] - int(pts[f]), TIERS[t + 1]]) if t < 4 else "the highest standing"
	rows.append(["%s  -  your standing: %s  (%s)" % [str(F["name"]).capitalize(), TIERS[t], nxt], 0, false, "none", null, null, F["col"]])
	var open := _open_mission(f)
	if not open.is_empty():
		rows.append(["(Your mission: %s)" % open["title"], 0, false, "none", null, null, GOOD])
	else:
		rows.append(["Ask for a mission", 0, play.bounties.size() < play.MAX_BOUNTIES, "call", func(): _mission(f)])
	rows.append(["What %s gives its friends ..." % F["name"], 0, true, "call", func(): gifts_menu(f)])
	return rows


func gifts_menu(f: String) -> void:
	var F: Dictionary = FACTIONS[f]
	var t := tier(f)
	var opts: Array = []
	for i in range(1, 5):
		opts.append(["%s  %s (%d missions): %s" % ["*" if t >= i else "-", TIERS[i], TIER_PTS[i], F["gifts"][i]], 0, false, "none", null, null, GOOD if t >= i else DIM])
	opts.append(["Back", 0, true, "call", func(): talk(str(F["head"]))])
	play._open("%s  -  %s, %d missions done" % [str(F["name"]).capitalize(), TIERS[t], int(pts[f])], opts)


# ------------------------------------------------------------------------------------------------ the Lodge
func _roll_board() -> void:
	if board_day == main.day_n and not board.is_empty():
		return
	board_day = main.day_n
	board = []
	var pools := [["hunt", "hunt_many", "slay"], ["find_wild", "cargo_port", "herbs", "beacon"], ["clear_dungeon", "clear_crypt", "rift", "hunt_undead"]]
	for pool in pools:
		var b := _make(pool)
		if b.is_empty():
			continue
		b["lodge"] = 1
		b["gold"] = int(int(b["gold"]) * (1.25 + 0.15 * lodge_rank()))
		b["renown"] = 6
		b["title"] = "Lodge contract: %s" % b["title"]
		board.append(b)


func board_menu() -> void:
	var opts: Array = []
	if lodge < 0:
		opts.append_array(society._lines("The board is thick with contracts under the Lodge's brass compass - but only a member's hand may take one down. Mirelle at the counter keeps the book.", WARM))
		opts.append(["Leave", 0, true, "leave", null])
		play._open("The Lodge's job board", opts)
		return
	_roll_board()
	opts.append(["%s  -  %d contracts done%s" % [LODGE_RANKS[lodge_rank()][1], lodge, ("  (%d more for the %s)" % [int(LODGE_RANKS[lodge_rank() + 1][0]) - lodge,
		LODGE_RANKS[lodge_rank() + 1][1]]) if lodge_rank() < 3 else ""], 0, false, "none", null, null, WARM])
	for b in board:
		var bb: Dictionary = b
		opts.append(["%s   (%d gold)" % [bb["title"], int(bb["gold"])], 0, play.bounties.size() < play.MAX_BOUNTIES, "call", func(): _take_contract(bb)])
	if board.is_empty():
		opts.append(["Every contract is taken. New ones go up each morning.", 0, false, "none", null, null, DIM])
	opts.append(["Leave", 0, true, "leave", null])
	play._open("The Lodge's job board", opts)


func _take_contract(b: Dictionary) -> void:
	board.erase(b)
	play._add_bounty(b)


func _join_lodge() -> void:
	lodge = 0
	play._banner("THE WAYFARERS' LODGE", "You sign the book: Copper compass. The job board is yours to read.")
	play.save_game()


# ------------------------------------------------------------------------------------------------ quests
func q_at(id: String) -> int:
	return int(q.get(id, -1))


func q_done(id: String) -> bool:
	return q_at(id) >= (QUESTS[id]["steps"] as Array).size()


func _step(id: String) -> Dictionary:
	var st := q_at(id)
	var steps: Array = QUESTS[id]["steps"]
	return steps[st] if st >= 0 and st < steps.size() else {}


func _who(id: String) -> String:
	var s := _step(id)
	return str(s.get("who", QUESTS[id]["giver"]))


func _can_begin(id: String) -> bool:
	var Q: Dictionary = QUESTS[id]
	if Q.get("needs_lodge", false) and lodge < 0:
		return false
	if Q.get("needs_all", false) and not all_champion():
		return false
	if Q.get("night", false) and not main.is_night():
		return false
	return true


func _mats() -> Dictionary:
	return play.forage.mats if play.forage != null else {}


func _has_all(what: Dictionary) -> bool:
	var m := _mats()
	for k in what:
		if int(m.get(k, 0)) < int(what[k]):
			return false
	return true


func _what_words(what: Dictionary) -> String:
	var parts: Array = []
	var m := _mats()
	for k in what:
		parts.append("%d %s (you have %d)" % [int(what[k]), MAT_WORDS.get(k, k), int(m.get(k, 0))])
	return ", ".join(parts)


func quest_rows(npc: String) -> Array:
	var rows: Array = []
	for id in QUEST_ORDER:
		var Q: Dictionary = QUESTS[id]
		if q_done(id):
			continue
		var st := q_at(id)
		if st < 0:
			if str(Q["giver"]) == npc and _can_begin(id):
				rows.append(["Quest: %s  -  %s" % [Q["name"], Q["pitch"]], 0, true, "call", func(): _begin(id)])
			continue
		if _who(id) != npc:
			continue
		var s := _step(id)
		match str(s["t"]):
			"bring":
				rows.append(["%s: hand over %s" % [Q["name"], _what_words(s["what"])], 0, _has_all(s["what"]), "call", func(): _bring(id)])
			"task":
				if flags.has("t_" + id):
					rows.append(["(%s: your errand is under way - see the journal)" % Q["name"], 0, false, "none", null, null, GOOD])
				else:
					rows.append(["%s: take the errand" % Q["name"], 0, play.bounties.size() < play.MAX_BOUNTIES, "call", func(): _errand(id)])
			"talk":
				rows.append([str(s.get("row", "Talk about " + str(Q["name"]))), 0, true, "call", func(): _step_done(id, npc)])
			"night":
				rows.append([str(s.get("row", "Talk")) + ("" if main.is_night() else "  (she is only here after dark)"), 0, main.is_night(), "call", func(): _step_done(id, npc)])
			"drill":
				var best := int(flags.get("drill_best", 0))
				rows.append(["%s: report your drill score (best %d, she wants %d)" % [Q["name"], best, int(s["need"])], 0, best >= int(s["need"]), "call", func(): _step_done(id, npc)])
			"pit":
				rows.append(["%s: report from the Ember Pit (your best wave %d, wanted %d)" % [Q["name"], int(play.pit_best), int(s["need"])], 0,
					int(play.pit_best) >= int(s["need"]), "call", func(): _step_done(id, npc)])
			"when":                                  # Claude, 2026-12-10: something that must be so first (_test)
				if _test(str(s.get("test", ""))):
					rows.append([str(s.get("row", "Talk about " + str(Q["name"]))), 0, true, "call", func(): _step_done(id, npc)])
				else:
					rows.append([str(s.get("no", "(not yet)")), 0, false, "none", null, null, DIM])
			"find", "look":
				rows.append(["(%s: %s)" % [Q["name"], str(s.get("hint", "after dark, from the top of the Sun Beacon"))], 0, false, "none", null, null, GOOD])
	return rows


func _test(_what: String) -> bool:
	return false


func _begin(id: String) -> void:
	q[id] = 0
	var s := _step(id)
	play.save_game()
	if str(s.get("ask", "")) != "":
		tell(str(QUESTS[id]["giver"]), "\"%s\"" % str(s["ask"]), "Quest begun: " + str(QUESTS[id]["name"]))
	else:
		talk(str(QUESTS[id]["giver"]))


func _bring(id: String) -> void:
	var s := _step(id)
	var m := _mats()
	for k in s["what"]:
		m[k] = int(m.get(k, 0)) - int(s["what"][k])
	_step_done(id, _who(id))


func _errand(id: String) -> void:
	var s := _step(id)
	var b := _make(s["kinds"])
	if b.is_empty():
		play._say("\"Nothing fitting just now - try after your next landfall.\"")
		return
	b["sq"] = id
	b["gold"] = int(int(b["gold"]) * 1.2)
	b["title"] = "%s: %s" % [QUESTS[id]["name"], b["title"]]
	flags["t_" + id] = 1
	play._add_bounty(b)


## a step is done: its words, then the next step's asking or the reward
func _step_done(id: String, npc := "") -> void:
	var s := _step(id)
	if s.is_empty():
		return
	q[id] = q_at(id) + 1
	var said := str(s.get("done", ""))
	if npc != "" and NPCS.has(npc):
		said = "\"%s\"" % said
	var head := ""
	if q_done(id):
		head = "Quest done: " + str(QUESTS[id]["name"])
		said += "   " + _reward(id)
	else:
		var n := _step(id)
		var nwho := str(n.get("who", QUESTS[id]["giver"]))
		if str(n.get("ask", "")) != "" and nwho == npc:
			said += "   \"%s\"" % str(n["ask"])
		elif str(n["t"]) in ["talk", "night", "bring", "task", "when", "drill", "pit"] and nwho != npc:
			said += "   (Next: %s.)" % npc_name(nwho).get_slice(",", 0)
		elif str(n["t"]) in ["find", "look"]:
			said += "   (Next: %s.)" % str(n.get("hint", "the top of the Sun Beacon, after dark"))
	play.save_game()
	if npc != "":
		tell(npc, said, head)
	else:
		play._say(said)
		if head != "":
			play._banner(head.to_upper(), str(QUESTS[id]["reward"].get("words", "")))


func _reward(id: String) -> String:
	var R: Dictionary = QUESTS[id]["reward"]
	var g := int(R.get("gold", 0))
	if g > 0:
		play.add_gold(g)
	if int(R.get("xp", 0)) > 0:
		combat.give_xp(int(R["xp"]))
	if R.has("renown"):
		society.add_renown(int(R["renown"]), "in " + NAME)
	if R.has("flag"):
		flags[str(R["flag"])] = 1
	if R.has("secret"):
		society.secrets[str(R["secret"])] = true
	if R.has("lodge") and lodge >= 0:
		lodge += int(R["lodge"])
	if R.has("pts"):
		for f in R["pts"]:
			add_pts(str(f), int(R["pts"][f]))
	if R.has("pet") and main.pets != null:
		main.pets.give(str(R["pet"]), str(R.get("words", "")))
	if R.has("mount") and main.get("mounts") != null:
		main.mounts.give(str(R["mount"]), str(R.get("words", "")))
	if id == "keeper":
		for p in play._places:
			if p[1] == "port":
				main.minimap.reveal(p[2], 40.0)
	society.apply_perks()
	return "%s%s" % [str(R.get("words", "")), ("   (+%d gold)" % g) if g > 0 else ""]


## a spot in the city's streets was found (city.gd)
func found(spot: String) -> void:
	for id in QUEST_ORDER:
		var s := _step(id)
		if not s.is_empty() and str(s["t"]) == "find" and str(s.get("spot", "")) == spot:
			_step_done(id)
			return


## the spots the city should show now: spot -> quest
func spots() -> Dictionary:
	var out := {}
	for id in QUEST_ORDER:
		var s := _step(id)
		if not s.is_empty() and str(s["t"]) == "find":
			out[str(s["spot"])] = id
	return out


# ------------------------------------------------------------------------------------------------ talking
func npc_name(id: String) -> String:
	if id == "consul_guard":
		return "Palace guard"
	return str(NPCS[id][0]) if NPCS.has(id) else id


## an answer from someone: their words, then on to their menu
func tell(npc: String, text: String, head := "") -> void:
	var opts: Array = []
	if head != "":
		opts.append([head, 0, false, "none", null, null, GOOD])
	opts.append_array(society._lines(text, WARM))
	if NPCS.has(npc):
		opts.append(["Go on", 0, true, "call", func(): talk(npc)])
	opts.append(["Leave", 0, true, "leave", null])
	play._open(npc_name(npc).get_slice(",", 0), opts)


func talk(npc: String) -> void:
	if npc == "consul_guard":
		_palace_guard()
		return
	if not NPCS.has(npc):
		return
	var N: Array = NPCS[npc]
	var opts: Array = []
	opts.append_array(society._lines("\"%s\"" % N[3], WARM))
	for f in FACTION_ORDER:
		if str(FACTIONS[f]["head"]) == npc:
			opts.append_array(faction_rows(f))
	opts.append_array(quest_rows(npc))
	_talk_more(npc, opts)
	opts.append(["Leave", 0, true, "leave", null])
	play._open(str(N[0]), opts)


## what each of the city's people offers besides their quests (a second city brings its own)
func _talk_more(npc: String, opts: Array) -> void:
	var at := _world_at()
	var pm: float = society.price_mult()
	match npc:
		"marigold":
			var room := int(round(15 * pm))
			var suite := int(round(60 * pm))
			var have := str(flags.get("room", ""))
			if int(flags.get("room_day", -9)) >= main.day_n - 1 and have != "":
				opts.append(["(Your %s is ready upstairs - take the stairs)" % ("Sun Suite" if have == "suite" else "room"), 0, false, "none", null, null, GOOD])
			else:
				opts.append(["Rent a guest room upstairs for the night", room, true, "call", func(): _rent("room")])
			if have != "suite" or int(flags.get("room_day", -9)) < main.day_n - 1:
				opts.append(["Rent the Sun Suite on the top floor: the fine bed and the bath", suite, true, "call", func(): _rent("suite")])
			if flags.has("sunpie"):
				opts.append(["A slice of sun-pie: +10% damage and experience for ten minutes", int(round(25 * pm)), true, "call", func(): _pie()])
			opts.append(["Food, potions, bounties and rumours ...", 0, true, "call", func(): play.shop("inn", at)])
		"bruno":
			opts.append(["Ask what is in the pot", 0, true, "call", func(): tell("bruno", ["\"Fish. Next question.\"", "\"Yesterday's mistakes, simmered.\"", "\"If I told you, the League would tax it.\"",
				"\"Sunshine and spite. Mostly spite.\""][randi() % 4])])
		"mirelle":
			if lodge < 0:
				opts.append(["Join the Wayfarers' Lodge (sign the book)", 0, true, "call", func(): _join_lodge()])
			else:
				opts.append(["%s  -  %d contracts done" % [LODGE_RANKS[lodge_rank()][1], lodge], 0, false, "none", null, null, GOOD])
				opts.append(["Read the job board", 0, true, "call", func(): board_menu()])
		"pia":
			if main.pets != null:
				opts.append(["See the creatures for sale, and your own ...", 0, true, "call", func(): main.pets.shop(pm)])
		"seren":
			opts.append(["A blessing, and the Temple's other comforts ...", 0, true, "call", func(): play.shop("priest", at)])
		"odo":
			opts.append(["See the League's wares (the market)", 0, true, "call", func(): play.market_at(at)])
		"embersnap":
			var pc := int(round(16 * pm))
			opts.append(["Buy a healing draught", pc, play.potions < play.potion_max, "potion", null])
		"fizz":
			opts.append(["Drop a coin in the hat", 5, true, "call", func(): _fizz()])
		"varro":
			opts.append(["Go down into the Ember Pit, under the arena ...", 0, true, "call", func(): play.pit_menu()])
		"dart":
			if run_t > 0.0:
				opts.append(["(The letter is for Sergeant Ironeye in the barracks - %d seconds left!)" % int(run_t), 0, false, "none", null, null, GOOD])
			elif int(flags.get("run_day", -1)) == main.day_n:
				opts.append(["(No more letters today. Dart is, briefly, sitting down.)", 0, false, "none", null, null, DIM])
			else:
				opts.append(["Run a letter to the barracks for him: 75 seconds, door to door", 0, true, "call", func(): _run()])
		"hale":
			opts.append(["Take ship from Solmere ...", 0, true, "call", func(): sail_menu()])
		"aldric":
			opts.append(["Ask about the Sun Beacon", 0, true, "call", func(): tell("aldric", "\"It was lit the night the sun fell, by a lamplighter whose name we lost. Every keeper since has added one stone to the tower. Mine is the grey one by the door.\"")])
		"maren":
			if run_t > 0.0:
				opts.append(["Hand over Dart's letter", 0, true, "call", func(): _run_done()])
			opts.append(["Drill at the dummies: your best score is %d" % int(flags.get("drill_best", 0)), 0, false, "none", null, null, DIM])
		"consul":
			if not all_champion():
				opts.append(["(She honours those who are Champion with the Sunguard, the League and the Choir alike.)", 0, false, "none", null, null, DIM])


func _palace_guard() -> void:
	var opts: Array = []
	opts.append_array(society._lines("\"The Consul's hall is open to the city by day. Wipe your boots.\"", WARM))
	opts.append_array(quest_rows("consul_guard"))
	opts.append(["Leave", 0, true, "leave", null])
	play._open("Palace guard", opts)


func _fizz() -> void:
	flags["bath_t"] = maxf(float(flags.get("bath_t", 0.0)), _now() + 0.2)
	society.apply_perks()
	combat.burst(main.hero.global_position + Vector2(0, -60), Color(1.0, 0.8, 0.3), 14, 50.0)
	tell("fizz", ["\"And UP they go! ...and down. Mostly down.\"", "\"For my next trick: the same trick, but faster!\"", "\"A coin for the hat is a smile for the road, friend!\""][randi() % 3] +
		"   (You walk on lighter: +5% experience for a while.)")


func _pie() -> void:
	flags["pie_t"] = _now() + 0.67
	society.apply_perks()
	play._say("Sun-pie: hot, golden, slightly dangerous. +10% damage and experience for ten minutes.")


func _rent(what: String) -> void:
	flags["room"] = what
	flags["room_day"] = main.day_n
	play._say("Marigold hands you a brass key. \"%s. Stairs are in the corner, love.\"" % ("Top floor, the Sun Suite - mind the bath, it's HOT" if what == "suite" else "Second floor, any bed with a turned-down blanket"))
	play.save_game()


func _run() -> void:
	run_t = 75.0
	flags["run_day"] = main.day_n
	play._banner("DART'S LETTER", "to Sergeant Ironeye in the barracks - 75 seconds!")


func _run_done() -> void:
	var left := int(run_t)
	run_t = 0.0
	var pay := 30 + left
	play.add_gold(pay)
	combat.give_xp(40 + left)
	tell("maren", "\"From Dart? With %d seconds to spare? He has never once been on time himself. Here.\"" % left, "Letter delivered: +%d gold" % pay)


# ------------------------------------------------------------------------------------------------ rooms and what is in them
func spec(h: String, fl: String) -> Dictionary:
	var H: Dictionary = HOUSES[h]
	var F: Dictionary = H["floors"][fl]
	var w := int(F["w"])
	var d := int(F["d"])
	var cols: Array = []
	for i in w:
		cols.append([0, d])
	return {"info": {"room": "%s_%s_%s" % [KEY, h, fl], "floor": F["floor"], "wall": F["wall"], "cols": cols, "door_col": w >> 1}, "name": F["name"],
		"recipe": RECIPES.get("%s/%s" % [h, fl], []), "nodoor": bool(F.get("nodoor", false))}


## who else stands in a room: [picture, "c" or "s", use, label, near (a use they stand by) or ""]
func guests(h: String, fl: String) -> Array:
	var out: Array = []
	var night: bool = main.is_night()
	match "%s/%s" % [h, fl]:
		"inn/hall":
			for i in (4 if night else 2):
				out.append([["merchant", "bard", "farmer", "scholar", "noble", "lady"][(i * 3 + main.day_n) % 6], "s", "sol:gossip", "Talk to the guest", ""])
			out.append(["sunguard", "c", "sol:offduty", "Talk to the off-duty guard", ""])
		"inn/rooms":
			if night and not q_done("letter"):
				out.append(["veiled", "c", "npc:veil", "Talk to the veiled guest", ""])
			out.append(["merchant", "s", "sol:sleepy", "Talk to the guest", ""])
		"inn/cellar":
			out.append(["sailor", "c", "sol:dice", "Old Marrow, at the dice", "sol:dice"])
		"barracks/mess":
			out.append(["sunguard", "c", "sol:soldier", "Talk to the soldier", ""])
			out.append(["sunguard", "c", "sol:soldier", "Talk to the soldier", ""])
			out.append(["cook", "c", "sol:messcook", "Talk to the mess cook", ""])
		"barracks/bunks":
			out.append(["recruit", "c", "npc:tam", "Talk to Recruit Tam", ""])
			out.append(["sunguard", "c", "sol:soldier", "Talk to the soldier", ""])
		"guild/hall":
			var look := {"lamp": ["k_villager", "i"], "bell": ["k_priest", "i"], "blades": ["k_smith", "i"], "tide": ["sailor", "c"], "thorn": ["gardener", "c"]}   # Claude, 2026-12-10: each agent their own face
			for g in society.GUILD_ORDER:
				var lk: Array = look.get(g, ["k_villager", "i"])
				out.append([lk[0], lk[1], "guild:" + g, "Talk to the %s (%s)" % [str(society.GUILDS[g]["agent"]).to_lower(), society.GUILDS[g]["name"]], ""])
			out.append(["scholar", "s", "sol:lodger", "Talk to the wayfarer", ""])
		"palace/hall":
			out.append(["sunguard", "c", "", "", "npc:consul"])
			out.append(["sunguard", "c", "", "", "npc:consul"])
			out.append(["noble", "s", "sol:courtier", "Talk to the courtier", ""])
			out.append(["lady", "s", "sol:courtier", "Talk to the courtier", ""])
		"temple/nave":
			out.append(["herbalist", "s", "sol:chorister", "Talk to the chorister", ""])
		"league/floor":
			out.append(["merchant", "s", "sol:factor", "Talk to the League's factor", ""])
	return out


func labels() -> Dictionary:
	var L := USE_LABEL.duplicate()
	for id in NPCS:
		L["npc:" + id] = "Talk to " + str(NPCS[id][0]).get_slice(",", 0)
	L["talk"] = "Talk"
	return L


var SMALL_TALK := {
	"sol:gossip": ["\"They say the Consul keeps a dragon in the Beacon. A SMALL one.\"", "\"Join the Lodge if you want work. Mirelle will make you sign things.\"",
		"\"The Sunguard pays its friends in more than coin - ask the Sergeant.\"", "\"Old Marrow in the cellar has never lost at dice. Twice. He's lost a great deal more than twice.\"",
		"\"Pia at the Menagerie lost her fox again. That fox has better judgement than most of us.\"", "\"The League, the Choir, the Guard: be a friend to all three and the palace doors open.\""],
	"sol:offduty": ["\"Off duty. Which means the Sergeant can only shout at me in spirit.\"", "\"Drill score of sixty, she wants. I got sixty once. I was aiming at a wasp.\""],
	"sol:sleepy": ["\"Mmf. Is it morning? ...Then why are you talking.\"", "\"Best beds this side of the sea. I came for a night. That was in spring.\""],
	"sol:soldier": ["\"Walls, roads, harbour. In that order. Then supper.\"", "\"If you want the Sergeant's good eye on you, bring her work done.\"",
		"\"The Commander's upstairs. Past the bunks. Knock, or don't - he hears everything.\""],
	"sol:messcook": ["\"Stew. It's always stew. Bruno at the Hearth calls it a war crime.\""],
	"sol:lodger": ["\"Sunsteel compass takes eighteen contracts. I'm on eleven. And a half - long story.\"", "\"All five of the realm's guilds keep a desk here. Saves the walking.\""],
	"sol:courtier": ["\"The Consul was a lamplighter's daughter. She does not let us forget it. We do not want to.\"", "\"Champion of Solmere - there has not been one in my lifetime.\""],
	"sol:chorister": ["\"We sing at dawn. Every dawn. Come once; you will not sleep through another.\""],
	"sol:factor": ["\"Carry for the League and the League carries you. Slowly. With interest.\""],
}


## a use in one of the city's rooms; true when it was this file's to handle
func room_use(u: String) -> bool:
	if u.begins_with("npc:"):
		talk(u.substr(4))
		return true
	if u.begins_with("stairs:"):
		if not _stairs_ok(u):
			return true
		main.city_floor(house, u.substr(7))
		return true
	if SMALL_TALK.has(u) and not (u in ["sol:dice", "lum:dice"]):
		var L: Array = SMALL_TALK[u]
		play._say(L[randi() % L.size()])
		return true
	if u == "talk":
		play._say(HOME_TALK[randi() % HOME_TALK.size()])
		return true
	return _room_more(u)


func _stairs_ok(u: String) -> bool:
	if u == "stairs:suite" and not (str(flags.get("room", "")) == "suite" and int(flags.get("room_day", -9)) >= main.day_n - 1):
		play._say("The stair to the Sun Suite is roped off. Marigold rents it, down in the hall.")
		return false
	return true


## the things in this city's rooms (a second city brings its own)
func _room_more(u: String) -> bool:
	match u:
		"sol:board":
			board_menu()
		"sol:dice":
			dice_menu()
		"sol:stage":
			play._say("The little stage, waiting for evening. Somebody has carved 'FIZZ WAS HERE' into the boards, twice.")
		"sol:bed", "sol:bunk":
			if u == "sol:bunk" and tier("sun") < 1:
				play._say("A soldier's bunk, blanket tight as a drum. They are for the Sunguard and its friends.")
			elif u == "sol:bed" and not (str(flags.get("room", "")) != "" and int(flags.get("room_day", -9)) >= main.day_n - 1):
				play._say("Someone else's bed. Marigold rents rooms, down in the hall.")
			else:
				sleep_menu(false)
		"sol:finebed":
			sleep_menu(true)
		"sol:bath":
			combat.hp = combat.hp_max
			main.hero.chill_t = 0.0
			flags["bath_t"] = _now() + 0.5
			society.apply_perks()
			combat.bloom(main.hero.global_position + Vector2(0, -24), 60.0, Color(0.8, 0.95, 1.0), 0.8)
			play._say("Hot water to the chin. The road soaks out of you: mended, and +5% experience for half a day.")
		"sol:balcony":
			play._say("From the Suite's balcony: red roofs, the plaza's fountain, the whole harbour and the Beacon's fire over it all.")
		"sol:orders":
			play._say("ORDERS OF THE DAY: harbour watch, wall watch, drill at the dummies. 'Recruit Aldery will locate his helmet.'")
		"sol:warmap":
			play._say("The commander's map: Solmere in gold, and round it the grey of everything the ash took. Small pins mark the beacons still lit: %d." % play.lit.size())
		"sol:bread":
			var opts: Array = [["A honey loaf: mends two fifths of your health", int(round(8 * society.price_mult())), true, "call", func(): _bread()],
				["Leave", 0, true, "leave", null]]
			play._open("The Honeycrust bakery", opts)
		"sol:beacon":
			if main.is_night():
				var s := _step("keeper")
				if not s.is_empty() and str(s["t"]) == "look":
					_step_done("keeper")
				else:
					play._say("The harbour's lamps below, the black water beyond, and the Beacon's fire roaring over your head.")
			else:
				play._say("All Solmere in the sun: roofs like spilled embers, the plaza, the palace's gold. (By night there is more to see out to sea.)")
		_:
			return false
	return true


func _bread() -> void:
	combat.heal(combat.hp_max * 0.4)
	play._say("Warm, sticky, gone in four bites.")


func sleep_menu(fine: bool) -> void:
	var opts: Array = []
	for t in [["Sleep till morning  (6:00)", 0.25], ["Sleep till midday  (12:00)", 0.5], ["Sleep till evening  (18:00)", 0.75], ["Sleep till midnight  (0:00)", 0.0]]:
		var to: float = t[1]
		opts.append([t[0], 0, true, "call", func(): _sleep(to, fine)])
	opts.append(["Not yet", 0, true, "leave", null])
	play._open("The Sun Suite's bed" if fine else "A bed for the night", opts)


func _sleep(to: float, fine: bool) -> void:
	combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 1.4)
	combat.hp = combat.hp_max
	combat.ember = 100.0
	main.hero.chill_t = 0.0
	main.pass_time_to(to)
	society.rested_t = 1800.0 if fine else 900.0
	society.apply_perks()
	play._say("You wake at %s in %s, well rested (+10%% experience for %s)." % [main.clock_text(), "silk sheets, sun through the balcony doors" if fine else "a clean warm bed",
		"two days" if fine else "a day"])
	play.save_game()


# ------------------------------------------------------------------------------------------------ the cellar's dice
func dice_menu() -> void:
	var opts: Array = []
	opts.append_array(society._lines("\"Old Marrow's table. Two dice each, high roll takes the pot. Doubles pays double. I never cheat before midnight.\"", WARM))
	for stake in [10, 50, 200]:
		var s: int = stake
		opts.append(["Roll for %d gold" % s, s, true, "call", func(): _dice(s)])
	opts.append(["Leave the table", 0, true, "leave", null])
	play._open("Old Marrow's dice   (won %d, lost %d)" % [int(flags.get("dice_won", 0)), int(flags.get("dice_lost", 0))], opts)


func _dice(stake: int) -> void:
	var a := 1 + randi() % 6
	var b := 1 + randi() % 6
	var c := 1 + randi() % 6
	var d := 1 + randi() % 6
	var mine := a + b
	var his := c + d
	var txt := "You roll %d and %d. Marrow rolls %d and %d. " % [a, b, c, d]
	if mine > his:
		var win := stake * (3 if a == b else 2)
		play.add_gold(win)
		flags["dice_won"] = int(flags.get("dice_won", 0)) + win - stake
		txt += ("DOUBLES! " if a == b else "") + "The pot is yours: %d gold." % win
	elif mine == his:
		play.add_gold(stake)
		txt += "A tie - stakes back. \"Again?\""
	else:
		flags["dice_lost"] = int(flags.get("dice_lost", 0)) + stake
		txt += "Marrow sweeps the coins away with one finger."
	play._say(txt)
	dice_menu.call_deferred()


# ------------------------------------------------------------------------------------------------ the drill in the yard
## the drill is over (city.gd counted the harm): a score out of what a blow of yours is worth
func drill_done(harm: float) -> void:
	var per: float = maxf(1.0, combat.hero_damage())
	var score := int(round(harm / per * 4.0))
	var best := int(flags.get("drill_best", 0))
	flags["drill_best"] = maxi(best, score)
	var words := "Drill over: score %d%s." % [score, "  (a new best!)" if score > best else ("  (your best: %d)" % best)]
	if int(flags.get("drill_day", -1)) != main.day_n and score >= 40:
		flags["drill_day"] = main.day_n
		combat.give_xp(30 + 6 * int(combat.level))
		add_pts("sun", 1)
		words += "  The Sergeant marks it: Sunguard standing +1 (once a day)."
	play._banner("THE DRILL", words)
	play.save_game()


# ------------------------------------------------------------------------------------------------ coming and going
func sail_menu() -> void:
	var opts: Array = []
	var regions := {}
	for r in main.ed.get("regions", []):
		regions[int(r["id"])] = r
	for p in play._places:
		if p[1] != "port":
			continue
		var r: Dictionary = regions.get(int(p[4]), {})
		var lv: Array = r.get("levels", [1, 1])
		var fare := int(round(FARE * society.sail_mult()))
		var pos: Vector2 = p[2]
		var nm := str(p[0])
		opts.append(["%s  -  %s, Lv %d-%d%s" % [nm, str(r.get("name", "")).trim_prefix("The "), int(lv[0]), int(lv[1]), "" if play.visited.has(nm) else "  (new)"],
			fare, true, "call", func(): main.leave_city(pos, nm)])
	if main.get("lumen") != null and main._under_atlas != null:   # Claude, 2026-12-10: and the river barge to the City Below
		opts.insert(0, ["Lumenhollow, the City Below  -  the river barge, under the mountain%s" % ("" if main.lumen.visits > 0 else "  (new)"),
			int(round(main.lumen.FARE * society.sail_mult())), true, "call", func(): main.enter_city(str(main._city_from[1]), false, "lumen"), null, Color(0.6, 0.95, 0.9)])
	opts.append(["Stay in Solmere", 0, true, "leave", null])
	play._open("Ships from Solmere", opts)


func journal_lines() -> Array:
	var out: Array = []
	if visits <= 0:
		return out
	out.append("Solmere:  Sunguard %s  ·  League %s  ·  Dawn Choir %s%s" % [TIERS[tier("sun")], TIERS[tier("league")], TIERS[tier("dawn")],
		("  ·  Lodge: %s" % LODGE_RANKS[lodge_rank()][1]) if lodge >= 0 else ""])
	var done := 0
	var open: Array = []
	for id in QUEST_ORDER:
		if q_done(id):
			done += 1
		elif q_at(id) >= 0:
			open.append(str(QUESTS[id]["name"]))
	out.append("   its people's quests: %d of %d done%s" % [done, QUEST_ORDER.size(), ("  ·  under way: " + ", ".join(open)) if not open.is_empty() else ""])
	return out


func save_state() -> Dictionary:
	return {"visits": visits, "pts": pts, "q": q, "flags": flags, "lodge": lodge, "run_day": int(flags.get("run_day", -1))}


func load_state(d) -> void:
	if not (d is Dictionary):
		return
	visits = int(d.get("visits", 0))
	for f in FACTION_ORDER:
		pts[f] = int((d.get("pts", {}) as Dictionary).get(f, 0))
	q = {}
	var qq: Dictionary = d.get("q", {})
	for k in qq:
		if QUESTS.has(str(k)):
			q[str(k)] = int(qq[k])
	flags = {}
	var ff: Dictionary = d.get("flags", {})
	for k in ff:
		flags[str(k)] = ff[k]
	lodge = int(d.get("lodge", -1))
