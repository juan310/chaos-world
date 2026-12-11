extends "res://solmere.gd"
## Claude, 2026-12-10: Lumenhollow, the City Below (Sir: "an underground city ... unique and beautiful with beautiful
## lakes and forest parks restaurants buildings houses u can buy and rent to make money unique building structures
## more npcs ques companions more unique soldiers patrolling"). A cavern under the mountain where the ash never
## fell: the Mirrormere shines from beneath, the groves glow, and the lanterns are never put out. A river barge from
## any pier takes you there (and Captain Hale's ship from Solmere); deepcity.gd draws its streets.
## It stands on solmere.gd (standing with factions, missions, quests, rooms) and brings its own:
##   * THREE FACTIONS: the Deepwatch (Captain Ysolde Varn, the Keep) - the teal-armoured soldiers who walk its
##     streets; the Glasswrights (Master Orla Lume, the gem shop) - cutters of crystal, who sell GEMS; the
##     Mosswardens (Warden Fern Mossback, Glowcap Park) - who tend the groves that are the city's light and air.
##   * HOUSES TO OWN: five houses for sale at the Reeve's Counting House. Each can be LIVED IN (your own bed, free,
##     and the better the furnishing the longer you stay rested) or LET to a tenant for gold every day, which the
##     Reeve keeps for you (up to a week of it). Furnishing a house (three steps) raises its rent by a quarter each
##     time; you may sell it back.
##   * RESTAURANTS: the Mirrormere Table on the lake (Chef Tibalt's dishes last twelve minutes: more harm dealt, less
##     taken, or more learned), the Slurping Eel (cheap bowls that mend you), the Capstool Inn's tea room and beds.
##   * THE STEAMWELL BATHS, ECHO HALL (a song for your aim), THE STAR WELL, the Undermarket, the Glowstable (the
##     cave strider and the shell beetle; and Jessa's quest for the Moonstag), the Great Lift.
##   * TWELVE QUESTS of its people, and THREE COMPANIONS who can be won here: Brannoch Deepdelve (the Slurping
##     Eel), Sela Windglass (Echo Hall), Corvin Ashlock (the Capstool Inn, in hiding).

const ESTATE_ORDER := ["moss", "violet", "slate", "stalag", "manor"]
## the houses for sale: price, rent a day when let, the building (HOUSES), what the Reeve says of it
const ESTATES := {
	"moss": {"name": "Mosslight Cottage", "price": 600, "rent": 28, "house": "home_moss", "words": "Low Street. Small, warm, a roof of glowing moss. A fine first house."},
	"violet": {"name": "Violet Cap Cottage", "price": 900, "rent": 40, "house": "home_violet", "words": "Lamp Row, by the market. Grown, not built: the cap keeps the damp out."},
	"slate": {"name": "the Slate House", "price": 1400, "rent": 62, "house": "home_slate", "words": "Crystal Row. Three tall storeys of blue slate; tenants with money like it."},
	"stalag": {"name": "the Stalagmite House", "price": 1900, "rent": 85, "house": "home_stalag", "words": "Low Street. Carved into the living rock, windows all the way up. There is no other like it."},
	"manor": {"name": "Mirrormere Manor", "price": 4200, "rent": 190, "house": "home_manor", "words": "The lake shore. A crystal conservatory, two floors, the best view under the mountain."},
}
const FURN_WORDS := ["bare boards", "simply furnished", "well furnished", "richly furnished"]
const TENANTS := ["Dunmore the tinker", "the widow Ashby and her cat", "two Glasswright apprentices", "a retired Deepwatch sergeant", "a lake-pilot and his family",
	"a poet who pays on time, somehow", "Mistress Calla, the dressmaker"]
const RENT_DAYS := 7
## Chef Tibalt's dishes: key -> [name, price, what it does, minutes]
const DISHES := {
	"pike": ["Lake-pike in glowcap butter", 40, "+12% damage", 12],
	"broth": ["Seven-mushroom broth", 36, "10% less harm", 12],
	"tart": ["Crystal-sugar tart", 32, "+12% experience", 12],
	"feast": ["The Chef's table: all three courses", 110, "+10% damage and experience, 8% less harm", 15],
}
const DISH_ORDER := ["pike", "broth", "tart", "feast"]
const GEM_PRICE := [140, 460]            # a Chipped gem, a Clear one, at the Glasswrights' counter

var own := {}                            # estate -> {"use": "home" / "let" / "empty", "furn": 0..3, "from": day, "who": tenant}
var rents := 0                           # gold of rents collected, ever


func _init() -> void:
	NAME = "Lumenhollow"
	KEY = "lum"
	FARE = 40
	pts = {"watch": 0, "glass": 0, "moss": 0}
	FACTIONS = {
		"watch": {"name": "the Deepwatch", "short": "Deepwatch", "head": "ysolde", "col": Color(0.55, 0.9, 0.95),
			"kinds": ["hunt_many", "slay", "clear_dungeon", "hunt"],
			"gifts": ["", "Deep-eyes: +3% critical chance", "Stone stance: 6% less harm", "The lantern oath: +6% damage",
				"Warden of the Deep: +5% damage more, 5% less harm"]},
		"glass": {"name": "the Glasswrights", "short": "Glasswrights", "head": "orla", "col": Color(0.85, 0.7, 1.0),
			"kinds": ["find_wild", "cargo_port", "herbs", "clear_crypt"],
			"gifts": ["", "A cutter's eye: +8% gold", "Guild rates: everything 5% cheaper", "A flask of blown crystal: one more potion on your belt",
				"The master's mark: +10% gold more, and your rents are a fifth higher"]},
		"moss": {"name": "the Mosswardens", "short": "Mosswardens", "head": "fern", "col": Color(0.6, 1.0, 0.7),
			"kinds": ["hunt_undead", "rift", "beacon", "hunt_shade", "herbs"],
			"gifts": ["", "Grove lore: +5% experience", "Spore-salve: potions mend a twentieth more", "Deep roots: +6% experience more",
				"Rootbound: 6% less harm, one more potion on your belt"]},
	}
	FACTION_ORDER = ["watch", "glass", "moss"]
	NPCS = {
		"ysolde": ["Captain Ysolde Varn of the Deepwatch", "deepcaptain", "c", "The surface sends us ash, refugees and heroes. The first two I can feed. State your business, hero."],
		"reeve": ["Reeve Halvard Pell", "reeve", "c", "Every roof in Lumenhollow is written in my ledger, and every roof wants an owner. Coin first; sentiment afterwards."],
		"orla": ["Master Orla Lume, glasswright", "gemcutter", "c", "Mind the bench - that one is still singing. The Glasswrights cut the light this city lives by. And the odd jewel."],
		"fern": ["Warden Fern Mossback", "shroomer", "c", "Shh - you'll startle the caps. ...They're fine. Everything you can see by down here, we grew. Want to help it grow?"],
		"vesper": ["Vesper Halm, keeper of the First Lamp", "starpriest", "c", "This lamp was lit by the first who came down from the ash. It has not gone out. Neither, you notice, have we."],
		"tibalt": ["Chef Tibalt Ruo", "chef", "c", "Sit! No - not there, that is the DRAUGHTY table. Here. The Mirrormere Table feeds you so that you may conquer. Or nap. Both are victories."],
		"hobb": ["Hobb Nackle, noodle-man", "noodleman", "c", "Eel or no eel? There is no wrong answer. There is only eel."],
		"sorrel": ["Madam Sorrel Wick of the Capstool", "teahost", "c", "Welcome under the Cap. Tea is poured on the hour, beds are turned at dusk, and nobody asks what you did on the surface."],
		"enna": ["Lampmother Enna Dusk", "lampmother", "c", "Come into the light, child of the ash. I have kept this city's lamps for sixty years. Tell me which of them you have helped to burn."],
		"jessa": ["Jessa Trot of the Glowstable", "stablehand", "c", "Easy, easy... not you, the beetle. Striders and shell-beetles, bred for the dark. They'll take you where a horse won't go."],
		"lyra": ["Lyra Glass, the glass-bard", "glassbard", "c", "Every hall under the mountain has its own note. Echo Hall has eleven. I am still looking for the twelfth."],
		"tubb": ["Old Tubb, keeper of the Steamwell", "bather", "c", "Boots off. Troubles off. The water does the rest - it comes up hot from under the world and asks no questions."],
		"wick": ["Old Wick, lake-fisher", "lakefisher", "c", "Sixty years on the Mirrormere and I've had him on the line four times. The Pale Pike. He winks at me. Fish shouldn't wink."],
		"garrow": ["Garrow Brasshand, liftman", "liftman", "c", "She's the Great Lift. Four hundred fathoms of chain, straight up to the daylight. She's also STUCK, since you ask."],
		"noll": ["Ferryman Noll", "ferryman", "c", "..."],
		"moth": ["Moth", "deepchild", "c", "I'm counting lanterns. All of them. In the whole city. Don't talk or I'll lose my place. ...I lost my place."],
		"dunmore": ["Dunmore the tinker", "tenant", "c", "Lovely city. Lovely. Would be lovelier with a roof on it. For me, I mean. Specifically."],
		"dagna": ["Foreman Dagna Flint", "miner", "c", "Crystal comes out of the rock, coin goes into the Reeve's ledger, and somewhere in between I'm supposed to get paid."],
		"brannoch": ["Brannoch Deepdelve", "brannoch", "s", "Thirty years on the Low Gate. Now I guard this stool. It's a good stool. It's no gate."],
		"sela": ["Sela Windglass", "sela", "s", "Did you see the last dance? No? Then you owe me a watch. Everyone under this mountain has seen me. I'd like to be seen somewhere with a sky."],
		"corvin": ["Corvin Ashlock", "quillon", "s", "Shut the door. ...Were you followed? Teal armour, blue lamp on the chest? No? Good. Sit."],
	}
	QUESTS = {
		"catch": {"name": "The Pale Pike", "giver": "wick", "pitch": "an old fisher's bait",
			"steps": [
				{"t": "bring", "what": {"fish": 4}, "ask": "He only rises for fresh river fish - surface fish, with the sun still in them. Bring me four and tonight I'll have him.",
					"done": "There... there... HA! Sixty years! Look at him wink NOW. Take him to Tibalt before I change my mind and put him back."},
				{"t": "talk", "who": "tibalt", "row": "Give Chef Tibalt the Pale Pike (from Old Wick)", "done": "The Pale Pike. THE Pale Pike. I have a butter for this I have been saving since my wedding. Sit. Say nothing. Eat."}],
			"reward": {"gold": 110, "xp": 180, "flag": "pike", "pts": {"glass": 1}, "words": "Tibalt's dishes are a fifth cheaper for you, for good."}},
		"caps": {"name": "Three Rare Caps", "giver": "fern", "pitch": "three mushrooms that should not be picked",
			"steps": [
				{"t": "find", "spot": "cap1", "hint": "a moonwhite cap by the Glasspond, in Glowcap Park", "ask": "Three caps came up this week that haven't been seen in my lifetime. Don't PICK them. Just find them and tell me they're well. The first is by the Glasspond.",
					"done": "A cap as white as the moon you half remember, humming very faintly. It seems well."},
				{"t": "find", "spot": "cap2", "hint": "a gold cap deep in the Glimmerwood", "done": "A cap of beaten gold under the oldest tree in the Glimmerwood. It leans toward your lantern."},
				{"t": "find", "spot": "cap3", "hint": "a blue cap on the island of the First Lamp", "done": "A cap the blue of deep water, at the foot of the First Lamp. It has grown toward the flame."},
				{"t": "talk", "who": "fern", "row": "Tell Fern the three caps are well", "done": "All three? And the blue one grew to the Lamp? Oh, that's - that means the groves are spreading. That means we're WINNING."}],
			"reward": {"gold": 90, "xp": 220, "pts": {"moss": 2}, "words": "Fern presses a pouch of spore-salve on you and will not hear no."}},
		"moonstag": {"name": "The Moonstag", "giver": "jessa", "pitch": "hoofprints that glow",
			"steps": [
				{"t": "find", "spot": "track1", "hint": "glowing hoofprints in the Glimmerwood", "ask": "Something's been at my hay. Something with hooves that leave LIGHT in the moss. Grandmother called it the Moonstag. Find me its tracks - try the Glimmerwood.",
					"done": "Hoofprints, pale blue, fading as you watch. They head for the lake."},
				{"t": "find", "spot": "track2", "hint": "more tracks along the Willow Shore, north of the lake", "done": "The same prints under the willows - and a tuft of white hair on the bark."},
				{"t": "bring", "what": {"herb": 3}, "ask": "", "done": "Sweet herbs from the surface! He'll not have smelled the like in a hundred years. I'll make a lure. Lay it by the Glasspond and WAIT."},
				{"t": "find", "spot": "stag", "hint": "lay the lure by the Glasspond in Glowcap Park", "done": "He steps out of the dark between the mushrooms: white as milk, antlers like lit glass. He eats from your hand."},
				{"t": "talk", "who": "jessa", "row": "Tell Jessa what came to the lure", "done": "He came to YOU? Then he's chosen, and there's no arguing with that sort. I'll cut you a saddle. He'll come to your whistle now."}],
			"reward": {"gold": 0, "xp": 300, "mount": "stag", "words": "The Moonstag is yours to ride: swift, and he mends you on the road."}},
		"ledger": {"name": "The Missing Ledger", "giver": "reeve", "pitch": "a book of rents has walked off",
			"steps": [
				{"t": "talk", "who": "hobb", "row": "Ask Hobb about a clerk with a ledger", "ask": "My under-clerk went to lunch with the Low Street rent book and came back without it. Or his memory. He eats at the Slurping Eel. Ask there. Discreetly.",
					"done": "Skinny lad, ink on his nose? Had three bowls of fire-broth, went green, ran for the lake. Was hugging a big book. Wasn't hugging it when he came back."},
				{"t": "find", "spot": "ledger", "hint": "somewhere by the boathouse, on the lake's south shore", "done": "A fat ledger wedged behind the boathouse crates, slightly damp, entirely legible."},
				{"t": "talk", "who": "reeve", "row": "Return the rent book", "done": "Dry enough. Legible. And you did not read it - no, you did, everyone does. No matter. The Counting House remembers a favour."}],
			"reward": {"gold": 160, "xp": 200, "flag": "reeve_friend", "words": "Every house the Reeve sells is a tenth cheaper for you."}},
		"oath": {"name": "The Deep Oath", "giver": "ysolde", "pitch": "prove yourself to the Deepwatch",
			"steps": [
				{"t": "task", "kinds": ["slay", "hunt_many"], "ask": "The Watch holds the Low Gates so the city can sleep. The things that test those gates come from your surface. Go up and thin them.",
					"done": "Fewer at the gates this week. That was you. One thing more."},
				{"t": "task", "kinds": ["clear_dungeon", "clear_crypt"], "ask": "There is a hole up there that keeps sending things down here. Close it.", "done": "Closed. Then kneel - no, don't kneel, we don't do that. Just say the words."},
				{"t": "talk", "who": "ysolde", "row": "Swear the Deep Oath", "done": "'I keep the lamp. I hold the gate. I go up so that they may stay down.' ...Good. You're one of mine now, whatever else you are."}],
			"reward": {"gold": 240, "xp": 340, "pts": {"watch": 3}, "words": "The Deepwatch salute you in the street."}},
		"tuning": {"name": "The Twelfth Note", "giver": "lyra", "pitch": "a tuning crystal has gone missing",
			"steps": [
				{"t": "find", "spot": "shard", "hint": "she last played by the fountain in Lantern Square", "ask": "My tuning crystal - a splinter of blue glass, sings when you hold it. I played in Lantern Square yesterday and now it's gone and without it I am eleven notes of a twelve-note woman.",
					"done": "A splinter of blue glass under the fountain's rim. It hums against your palm."},
				{"t": "talk", "who": "lyra", "row": "Give Lyra her tuning crystal", "done": "Listen - LISTEN - that's it. That's the twelfth. It was the fountain all along. Oh, I could kiss you. I'll play for you instead; it lasts longer."}],
			"reward": {"gold": 70, "xp": 160, "flag": "encore", "words": "Lyra's songs cost you nothing now, and stay with you twice as long."}},
		"lanterns": {"name": "Every Lantern in the City", "giver": "moth", "pitch": "a very important count",
			"steps": [
				{"t": "find", "spot": "lantern1", "hint": "the lantern at the very top of Hollow Way, by the Lamphall", "ask": "There's three lanterns I can't reach to count. If you find them they count. The first one's up by the Lamphall, right at the top.",
					"done": "One lantern, counted, on Moth's behalf."},
				{"t": "find", "spot": "lantern2", "hint": "the lantern at the end of the barge dock", "done": "Two. This one swings over black water."},
				{"t": "find", "spot": "lantern3", "hint": "the lantern outside the Deepwatch Keep", "done": "Three. A sentry watches you count it and says nothing at all."},
				{"t": "talk", "who": "moth", "row": "Report three lanterns to Moth", "done": "Then that's... carry the one... ALL of them! I counted the whole city! Here, you can have my best jar. They only bite a little."}],
			"reward": {"gold": 0, "xp": 200, "flag": "glowjar", "words": "A jar of glowbugs for your belt: your lantern lights a wider ring."}},
		"starwell": {"name": "The Star Well", "giver": "vesper", "pitch": "the one place below that sees the sky",
			"steps": [
				{"t": "look", "hint": "after dark, through the glass at the top of the Star Well", "ask": "There is a shaft above the Star Well that runs clean to the surface. Through it, at night, one star. The ash hid it for thirty years. I am told it is back. I am too old for the stair - look for me.",
					"done": "Through four hundred fathoms of dark, in the brass ring of the glass: one small, steady star."},
				{"t": "talk", "who": "vesper", "row": "Tell Vesper what you saw", "done": "One star. Then the ash is thinning. Do you understand what you have just told an old man? Sit with me a moment. Then go and tell everyone."}],
			"reward": {"gold": 130, "xp": 240, "renown": 15, "flag": "lampfree", "pts": {"moss": 1}, "words": "The First Lamp's blessing is free to you from now on."}},
		"liftcog": {"name": "Four Hundred Fathoms", "giver": "garrow", "pitch": "the Great Lift wants a new cog",
			"steps": [
				{"t": "bring", "what": {"ore": 4}, "ask": "One cog. ONE. Cracked clean through, and the Reeve says there's no ore in the budget till spring. Four lumps of good ore and I'll cast it myself tonight.",
					"done": "That's the stuff. Stand back - she hasn't moved since spring, she'll have opinions. ...THERE she goes! Listen to that chain!"}],
			"reward": {"gold": 150, "xp": 220, "flag": "lift", "words": "The Great Lift runs again: it carries you up to the surface for nothing."}},
		"deserter": {"name": "A Deserter's Debt", "giver": "corvin", "pitch": "a man the Deepwatch wants to hang",
			"steps": [
				{"t": "talk", "who": "ysolde", "row": "Speak for Corvin Ashlock", "ask": "I left my post the night the Low Gate fell. Six died holding it. I carried two out, but nobody writes that part down. The Captain won't hear me. She might hear you.",
					"done": "Ashlock. ...He ran. He also went back in, twice, and came out carrying my sergeant. I know. I was the other one he carried. Bring me a reason, hero, and I will tear the warrant."},
				{"t": "task", "who": "ysolde", "kinds": ["slay", "hunt_many", "clear_dungeon"], "ask": "A reason. Something the gate does not have to hold, because you dealt with it up there.", "done": "That will do for a reason."},
				{"t": "talk", "who": "ysolde", "row": "Ask the Captain for the warrant", "done": "There. In four pieces. Tell him the Watch does not want him back. Tell him - tell him the sergeant's leg healed."},
				{"t": "talk", "who": "corvin", "row": "Tell Corvin he is a free man", "done": "Torn up? She - the sergeant's LEG - ...Right. Right. I've a crossbow, I owe you a life, and I am sick of this room. Say the word."}],
			"reward": {"gold": 0, "xp": 320, "pts": {"watch": 1}, "words": "Corvin Ashlock will join you now: ask him."}},
		"roof": {"name": "A Roof for Dunmore", "giver": "dunmore", "pitch": "a tinker wants a landlord",
			"steps": [
				{"t": "when", "test": "let", "row": "Tell Dunmore you have a house to let", "no": "(Dunmore needs a landlord: buy a house from the Reeve and let it)",
					"ask": "Here's my trouble: every landlord under this mountain is the Reeve, and the Reeve does not care for tinkers. Now, if a decent sort were to BUY a house, and LET it...",
					"done": "You have? You HAVE! I'll be no trouble. I'll mend the hinges. I'll mend hinges that aren't broken. You'll have the best-hinged house in Lumenhollow."}],
			"reward": {"gold": 0, "xp": 180, "flag": "goodtenant", "words": "A grateful tenant: all your rents are a tenth higher."}},
		"bearer": {"name": "Lantern-Bearer of Lumenhollow", "giver": "enna", "pitch": "the city's highest trust", "needs_all": true,
			"steps": [
				{"t": "talk", "who": "enna", "row": "Take up the Lampmother's lantern", "ask": "",
					"done": "The Watch speaks for you. The Glasswrights speak for you. The groves themselves lean your way. Then carry this, as I have carried it: not above them. Ahead of them."}],
			"reward": {"gold": 1200, "xp": 1400, "renown": 80, "flag": "bearer", "words": "Lantern-Bearer: +5% damage, and every rent of yours is half again as much."}},
	}
	QUEST_ORDER = ["catch", "caps", "moonstag", "ledger", "oath", "tuning", "lanterns", "starwell", "liftcog", "deserter", "roof", "bearer"]
	HOUSES = {
		"inn": {"name": "the Capstool Inn", "first": "hall", "floors": {
			"hall": {"name": "the Capstool's tea room", "w": 20, "d": 8, "floor": "f_sunplanks", "wall": "w_u_stone"},
			"rooms": {"name": "the rooms under the Cap", "w": 22, "d": 6, "floor": "f_carpet", "wall": "w_u_stone", "nodoor": true}}},
		"table": {"name": "the Mirrormere Table", "first": "hall", "floors": {
			"hall": {"name": "the Mirrormere Table", "w": 20, "d": 8, "floor": "f_u_tile", "wall": "w_u_stone"},
			"kitchen": {"name": "Chef Tibalt's kitchen", "w": 13, "d": 6, "floor": "f_sunstone", "wall": "w_sunstone", "nodoor": true}}},
		"eel": {"name": "the Slurping Eel", "first": "room", "floors": {
			"room": {"name": "the Slurping Eel", "w": 15, "d": 6, "floor": "f_sunplanks", "wall": "w_timber"}}},
		"bank": {"name": "the Reeve's Counting House", "first": "floor", "floors": {
			"floor": {"name": "the Counting House", "w": 15, "d": 6, "floor": "f_u_tile", "wall": "w_u_stone"},
			"vault": {"name": "the Reeve's vault", "w": 11, "d": 6, "floor": "f_sunstone", "wall": "w_sunstone", "nodoor": true}}},
		"keep": {"name": "the Deepwatch Keep", "first": "hall", "floors": {
			"hall": {"name": "the Keep's guard hall", "w": 20, "d": 8, "floor": "f_sunstone", "wall": "w_sunstone"},
			"armoury": {"name": "the armoury", "w": 17, "d": 6, "floor": "f_sunstone", "wall": "w_sunstone", "nodoor": true},
			"office": {"name": "the Captain's office", "w": 13, "d": 6, "floor": "f_carpet", "wall": "w_u_stone", "nodoor": true}}},
		"gem": {"name": "Lume & Daughters, glasswrights", "first": "shop", "floors": {
			"shop": {"name": "the Glasswrights' workshop", "w": 14, "d": 6, "floor": "f_u_tile", "wall": "w_u_stone"}}},
		"shrine": {"name": "the Shrine of the First Lamp", "first": "nave", "floors": {
			"nave": {"name": "the Shrine of the First Lamp", "w": 13, "d": 9, "floor": "f_marble", "wall": "w_u_stone"}}},
		"market": {"name": "the Undermarket", "first": "shop", "floors": {
			"shop": {"name": "the Undermarket", "w": 16, "d": 6, "floor": "f_u_tile", "wall": "w_u_stone"}}},
		"stable": {"name": "the Glowstable", "first": "stalls", "floors": {
			"stalls": {"name": "the Glowstable", "w": 15, "d": 6, "floor": "f_sunplanks", "wall": "w_timber"}}},
		"baths": {"name": "the Steamwell Baths", "first": "pool", "floors": {
			"pool": {"name": "the Steamwell Baths", "w": 15, "d": 7, "floor": "f_u_tile", "wall": "w_u_stone"}}},
		"theatre": {"name": "Echo Hall", "first": "hall", "floors": {
			"hall": {"name": "Echo Hall", "w": 17, "d": 8, "floor": "f_carpet", "wall": "w_u_stone"}}},
		"spire": {"name": "the Star Well", "first": "top", "floors": {
			"top": {"name": "the top of the Star Well", "w": 9, "d": 6, "floor": "f_u_tile", "wall": "w_u_stone"}}},
		"court": {"name": "the Lamphall", "first": "hall", "floors": {
			"hall": {"name": "the Lamphall", "w": 21, "d": 9, "floor": "f_marble", "wall": "w_u_stone"}}},
		"house": {"name": "a Lumenhollow home", "first": "room", "floors": {
			"room": {"name": "a Lumenhollow home", "w": 11, "d": 6, "floor": "f_sunplanks", "wall": "w_u_stone"}}},
		"home_moss": {"name": "Mosslight Cottage", "first": "room", "floors": {
			"room": {"name": "Mosslight Cottage", "w": 11, "d": 6, "floor": "f_sunplanks", "wall": "w_timber"}}},
		"home_violet": {"name": "Violet Cap Cottage", "first": "room", "floors": {
			"room": {"name": "Violet Cap Cottage", "w": 12, "d": 6, "floor": "f_sunplanks", "wall": "w_plaster"}}},
		"home_slate": {"name": "the Slate House", "first": "room", "floors": {
			"room": {"name": "the Slate House", "w": 13, "d": 7, "floor": "f_u_tile", "wall": "w_u_stone"}}},
		"home_stalag": {"name": "the Stalagmite House", "first": "room", "floors": {
			"room": {"name": "the Stalagmite House", "w": 13, "d": 7, "floor": "f_sunstone", "wall": "w_sunstone"}}},
		"home_manor": {"name": "Mirrormere Manor", "first": "hall", "floors": {
			"hall": {"name": "Mirrormere Manor", "w": 18, "d": 8, "floor": "f_marble", "wall": "w_u_stone"},
			"upper": {"name": "the Manor's upper floor", "w": 14, "d": 6, "floor": "f_carpet", "wall": "w_u_stone", "nodoor": true}}},
	}
	RECIPES = {
		"inn/hall": [["i_bar", "bar", "npc:sorrel", "candle"], ["k:sorrel", "npc:sorrel", "", ""], ["i_hearth", "back", "warm", "hearth"], ["i_stairs", "corner", "stairs:rooms", ""],
			["i_shelf", "back", "", ""], ["i_rug", "rug", "", ""], ["i_roundtable", "center", "", "candle"], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""],
			["i_roundtable", "center", "", "candle"], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""], ["i_u_dining", "center", "", "candle"],
			["i_table", "center", "lum:tea", "candle"], ["i_chair", "around", "", ""], ["i_chair", "around", "", ""], ["i_bench", "side", "", ""], ["u_shroom_c", "corner", "", "candle"],
			["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["i_bookcase", "back", "", ""], ["i_kegs", "back", "", ""]],
		"inn/rooms": [["i_stairs", "corner", "stairs:hall", ""], ["i_divider", "row", "", ""], ["i_bed", "row", "lum:bed", ""], ["gap", "row", "", ""],
			["i_divider", "row", "", ""], ["i_bed", "row", "lum:bed", ""], ["gap", "row", "", ""], ["i_divider", "row", "", ""], ["i_finebed", "row", "lum:bed", ""], ["gap", "row", "", ""],
			["i_divider", "row", "", ""], ["i_rug", "rug", "", ""], ["i_chest", "side", "chest", ""], ["i_plant", "side", "", ""], ["i_candles", "side", "", "candle"],
			["i_candles", "side", "", "candle"], ["i_table", "center", "", "candle"], ["i_chair", "around", "", ""]],
		"table/hall": [["i_counter", "bar", "npc:tibalt", "candle"], ["k:tibalt", "npc:tibalt", "", ""], ["i_stairs", "corner", "stairs:kitchen", ""], ["i_u_dining", "center", "lum:dine", "candle"],
			["i_u_dining", "center", "lum:dine", "candle"], ["i_u_dining", "center", "lum:dine", "candle"], ["i_u_dining", "center", "lum:dine", "candle"], ["i_u_dining", "center", "", "candle"],
			["i_rug", "rug", "", ""], ["i_plant", "corner", "", ""], ["i_plant", "corner", "", ""], ["u_crystal_c", "side", "", "candle"], ["i_shelf", "back", "", ""],
			["i_kegs", "back", "", ""], ["i_telescope", "side", "lum:lakeview", ""], ["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["i_bench", "side", "", ""]],
		"table/kitchen": [["i_stairs", "corner", "stairs:hall", ""], ["i_u_range", "back", "lum:range", "fire"], ["i_u_range", "back", "", "fire"], ["i_table", "center", "", "candle"],
			["i_shelf", "back", "", ""], ["i_sacks", "corner", "", ""], ["i_barrel", "corner", "", ""], ["i_crates", "side", "", ""], ["i_herbs", "back", "", ""], ["i_kegs", "side", "", ""]],
		"eel/room": [["i_bar", "bar", "npc:hobb", "candle"], ["k:hobb", "npc:hobb", "", ""], ["i_u_range", "back", "", "fire"], ["i_longtable", "center", "", "candle"], ["i_bench", "side", "", ""],
			["i_roundtable", "center", "", "candle"], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""], ["i_stool", "around", "", ""], ["i_barrel", "corner", "", ""],
			["i_sacks", "corner", "", ""], ["i_shelf", "back", "", ""], ["i_candles", "side", "", "candle"], ["i_kegs", "back", "", ""]],
		"bank/floor": [["i_u_ledger", "bar", "npc:reeve", "candle"], ["k:reeve", "npc:reeve", "", ""], ["i_stairs", "corner", "stairs:vault", ""], ["i_bookcase", "back", "", ""],
			["i_bookcase", "back", "", ""], ["i_bookcase", "back", "", ""], ["i_desk", "center", "lum:deeds", "candle"], ["i_chair", "around", "", ""], ["i_rug", "rug", "", ""],
			["i_chest", "side", "", ""], ["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"], ["u_board", "back", "lum:forsale", ""]],
		"bank/vault": [["i_stairs", "corner", "stairs:floor", ""], ["i_u_vault", "back", "lum:vault", ""], ["i_chest", "side", "", ""], ["i_chest", "side", "", ""], ["i_chest", "corner", "", ""],
			["i_crates", "corner", "", ""], ["i_sacks", "side", "", ""], ["i_sacks", "side", "", ""], ["i_candles", "side", "", "candle"], ["i_armor", "side", "", ""]],
		"keep/hall": [["i_desk", "bar", "lum:duty", "candle"], ["i_stairs", "corner", "stairs:armoury", ""], ["i_hearth", "back", "warm", "hearth"], ["i_banner", "back", "", ""],
			["i_banner", "back", "", ""], ["i_rack", "back", "", ""], ["i_longtable", "center", "", "candle"], ["i_bench", "side", "", ""], ["i_longtable", "center", "", "candle"],
			["i_armor", "side", "", ""], ["i_armor", "side", "", ""], ["i_barrel", "corner", "", ""], ["i_crates", "corner", "", ""], ["u_board", "back", "lum:orders", ""],
			["i_candles", "side", "", "candle"], ["i_kegs", "back", "", ""], ["u_brazier", "side", "", "fire"]],
		"keep/armoury": [["i_stairs", "corner", "stairs:hall", ""], ["i_stairs", "corner", "stairs:office", ""], ["i_rack", "back", "", ""], ["i_rack", "back", "", ""], ["i_rack", "back", "", ""],
			["i_armor", "side", "", ""], ["i_armor", "side", "", ""], ["i_armor", "back", "", ""], ["i_bunk", "back", "lum:bunk", ""], ["i_bunk", "back", "lum:bunk", ""],
			["i_anvil", "center", "sharpen", ""], ["i_grindstone", "side", "", ""], ["i_chest", "side", "chest", ""], ["i_crates", "corner", "", ""], ["i_candles", "side", "", "candle"]],
		"keep/office": [["i_stairs", "corner", "stairs:armoury", ""], ["i_desk", "bar", "npc:ysolde", "candle"], ["k:ysolde", "npc:ysolde", "", ""], ["i_banner", "back", "", ""],
			["i_banner", "back", "", ""], ["i_maptable", "center", "lum:gatemap", "candle"], ["i_bookcase", "back", "", ""], ["i_armor", "side", "", ""], ["i_trophy", "back", "", ""],
			["i_rug", "rug", "", ""], ["i_candles", "side", "", "candle"], ["u_crystal_a", "corner", "", "candle"]],
		"gem/shop": [["i_counter", "bar", "npc:orla", "candle"], ["k:orla", "npc:orla", "", ""], ["i_grindstone", "side", "", ""], ["i_shelf", "back", "", ""], ["i_shelf", "back", "", ""],
			["u_crystal_b", "corner", "", "candle"], ["u_crystal_a", "corner", "", "candle"], ["u_crystal_c", "side", "", "candle"], ["i_table", "center", "", "candle"], ["i_chest", "side", "", ""],
			["i_rug", "rug", "", ""], ["i_candles", "side", "", "candle"], ["i_bookcase", "back", "", ""]],
		"shrine/nave": [["i_altar", "altar", "npc:vesper", "altar"], ["k:vesper", "npc:vesper", "", ""], ["i_banner", "back", "", ""], ["i_banner", "back", "", ""], ["i_pew", "pews", "", ""],
			["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["u_crystal_a", "corner", "", "candle"], ["u_crystal_a", "corner", "", "candle"]],
		"market/shop": [["i_bar", "bar", "trade", "candle"], ["k_villager", "", "", ""], ["i_shelf", "back", "", ""], ["i_shelf", "back", "", ""], ["i_shelf", "back", "", ""], ["i_rug", "rug", "", ""],
			["i_crates", "corner", "", ""], ["i_barrel", "corner", "", ""], ["i_sacks", "side", "", ""], ["u_crates", "side", "", ""], ["i_candles", "side", "", "candle"], ["i_plant", "corner", "", ""],
			["i_table", "center", "", "candle"], ["u_shroom_c", "side", "", "candle"]],
		"stable/stalls": [["i_counter", "bar", "npc:jessa", "candle"], ["k:jessa", "npc:jessa", "", ""], ["i_divider", "row", "", ""], ["i_sacks", "row", "", ""], ["gap", "row", "", ""],
			["i_divider", "row", "", ""], ["i_barrel", "row", "", ""], ["gap", "row", "", ""], ["i_divider", "row", "", ""], ["i_sacks", "side", "", ""], ["i_crates", "corner", "", ""],
			["i_rack", "back", "", ""], ["i_barrel", "corner", "", ""], ["i_candles", "side", "", "candle"], ["i_petbed", "side", "", ""]],
		"baths/pool": [["i_counter", "bar", "npc:tubb", "candle"], ["k:tubb", "npc:tubb", "", ""], ["i_u_pool", "center", "lum:soak", "candle"], ["i_u_pool", "center", "lum:soak", "candle"],
			["i_bench", "side", "", ""], ["i_bench", "side", "", ""], ["i_plant", "corner", "", ""], ["i_plant", "corner", "", ""], ["i_shelf", "back", "", ""], ["u_crystal_c", "side", "", "candle"],
			["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["i_divider", "back", "", ""]],
		"theatre/hall": [["i_stage", "back", "npc:lyra", "candle"], ["k:lyra", "npc:lyra", "", ""], ["i_pew", "pews", "", ""], ["i_banner", "back", "", ""], ["i_banner", "back", "", ""],
			["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["u_crystal_b", "corner", "", "candle"], ["u_crystal_a", "corner", "", "candle"], ["i_plant", "corner", "", ""]],
		"spire/top": [["i_stairs", "corner", "", ""], ["i_telescope", "center", "lum:starwell", ""], ["i_maptable", "side", "", "candle"], ["i_bookcase", "back", "", ""],
			["u_crystal_a", "corner", "", "candle"], ["i_candles", "side", "", "candle"], ["i_chair", "side", "", ""]],
		"court/hall": [["i_throne", "throne", "npc:enna", ""], ["k:enna", "npc:enna", "", ""], ["i_banner", "back", "", ""], ["i_banner", "back", "", ""], ["i_banner", "back", "", ""],
			["i_banner", "back", "", ""], ["i_rug", "rug", "", ""], ["u_brazier", "side", "", "fire"], ["u_brazier", "side", "", "fire"], ["u_crystal_a", "corner", "", "candle"],
			["u_crystal_a", "corner", "", "candle"], ["i_candles", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["i_longtable", "center", "", "candle"], ["i_armor", "side", "", ""],
			["i_armor", "side", "", ""]],
		"house/room": [["i_hearth", "back", "warm", "hearth"], ["i_bed", "corner", "", ""], ["i_cupboard", "back", "", ""], ["i_rug", "rug", "", ""], ["i_table", "center", "", ""],
			["i_chair", "around", "", ""], ["i_chair", "around", "", ""], ["i_shelf", "back", "", ""], ["u_shroom_c", "corner", "", "candle"], ["i_candles", "side", "", "candle"],
			["k_villager", "", "talk", ""]],
	}
	USE_LABEL = {"lum:tea": "The tea table", "lum:bed": "A bed under the Cap", "lum:dine": "Sit down to dine", "lum:lakeview": "Look out over the Mirrormere",
		"lum:range": "Chef Tibalt's range", "lum:deeds": "The book of deeds", "lum:forsale": "Houses for sale", "lum:vault": "The Reeve's vault", "lum:duty": "The duty sergeant's desk",
		"lum:orders": "The Watch's orders", "lum:bunk": "A watchman's bunk", "lum:gatemap": "The map of the Low Gates", "lum:soak": "Soak in the hot spring",
		"lum:starwell": "Look up the Star Well", "lum:mybed": "Your own bed", "lum:myhearth": "Your own hearth", "lum:tenant": "Talk to your tenant", "lum:tenantbed": "Your tenant's bed",
		"stairs:hall": "Take the stairs down", "stairs:rooms": "Take the stairs up to the rooms", "stairs:kitchen": "Through to the kitchen", "stairs:floor": "Take the stairs up",
		"stairs:vault": "Take the stairs down to the vault", "stairs:armoury": "Take the stairs to the armoury", "stairs:office": "Take the stairs to the Captain's office",
		"stairs:upper": "Take the stairs up"}
	HOME_TALK = ["\"Born under the mountain, me. Saw the sky once. Didn't care for it - too much of it.\"", "\"The Mirrormere shines from underneath. Nobody knows why. Old Wick says it's the Pike.\"",
		"\"If Tibalt offers you the broth, take the broth.\"", "\"The Reeve owns half the roofs down here. The other half are for sale.\"",
		"\"My girl's Deepwatch. Captain Varn frightens her more than what's past the Low Gate.\"", "\"Mind the moss on the steps. It glows, but it's still moss.\""]
	SMALL_TALK = {
		"lum:guest": ["\"I came down for a week, thirty years back. The tea is very good.\"", "\"They say there's a stag in the parks that leaves light where it walks.\"",
			"\"Buy a house, let it, and the Reeve hands you gold every morning. Wish I'd thought of it young.\"", "\"The Deepwatch walk in pairs. If you see one alone, something's wrong - or it's a scout.\"",
			"\"Master Lume sells cut gems. Only place in the realm you can BUY one.\"", "\"The Great Lift's been stuck since spring. Garrow talks to it. It doesn't help.\""],
		"lum:diner": ["\"The pike. Order the pike. I'd sell my mother for the pike. She'd understand; she's had the pike.\"", "\"Tibalt threw a critic in the lake once. The critic came back the next night. That's how good it is.\""],
		"lum:slurper": ["\"*slurp* ...Eel.\"", "\"Fire-broth'll put the Ember right back in you. And take the roof of your mouth as payment.\"", "\"Brannoch on the end stool held the Low Gate for thirty years. Buy him a bowl.\""],
		"lum:watch": ["\"Lamp lit, gate held.\"", "\"We walk the Row, the Way, the Shore and the Low Street, round and round. Somebody has to be awake.\"", "\"Scouts wear the goggles. They've been past the Low Gate. Don't ask them what they saw.\"",
			"\"The Captain's office is up two stairs. She'll have heard you coming.\""],
		"lum:scout": ["\"...Goggles stay on. You get used to the dark and then the light's the problem.\"", "\"Past the Low Gate it's quiet. That's the part I don't like.\""],
		"lum:bather": ["\"Ahhhh. No. Whatever it is. No.\"", "\"Old Tubb says the water comes up from under the world. I say it comes up hot, and that's all I ask of it.\""],
		"lum:clerk": ["\"The Low Street rent book? I have NO idea what you mean. ...Is the Reeve listening?\"", "\"Rents are paid at dawn and held a week. After that the Reeve calls it 'a donation'.\""],
		"lum:courtier": ["\"The Lampmother has kept the lamps sixty years. She remembers the first night. Ask her - no, don't. She'll tell you.\"", "\"Lantern-Bearer. There has been one in my lifetime, and I am very old.\""],
		"lum:listener": ["\"Eleven notes. She says there's a twelfth. I've heard her look for it every night for a year.\""],
		"lum:groom": ["\"The striders don't mind water. The beetles don't mind anything. That's the whole trade, really.\""],
		"lum:tenant": ["\"Roof's sound, rent's with the Reeve, and I've mended the hinges. Again.\"", "\"Lovely house, landlord. Could do with a rug.\"", "\"Paid up to dawn! Ask the Reeve!\""],
	}


func _process(delta: float) -> void:
	if main == null or play == null:
		return
	_perk_t -= delta
	if _perk_t <= 0.0:                               # dinner, the song and the soak wear off
		_perk_t = 5.0
		var gone := false
		for k in ["meal_t", "song_t", "bath_t"]:
			if flags.has(k) and float(flags[k]) <= _now():
				flags.erase(k)
				gone = true
		if gone and society != null:
			society.apply_perks()


# ------------------------------------------------------------------------------------------------ standing and gifts
func all_champion() -> bool:
	return tier("watch") >= 4 and tier("glass") >= 4 and tier("moss") >= 4


func _all_words() -> String:
	return "Champion with the Deepwatch, the Glasswrights and the Mosswardens. The Lampmother will see you in the Lamphall."


func perks() -> Dictionary:
	var p := {"dmg": 0.0, "crit": 0.0, "xp": 0.0, "harm": 1.0, "pot": 0, "price": 0.0, "gold": 0.0, "heal": 0.0, "bless": 1.0}
	var w := tier("watch")
	var g := tier("glass")
	var m := tier("moss")
	if w >= 1:
		p["crit"] += 0.03
	if w >= 2:
		p["harm"] *= 0.94
	if w >= 3:
		p["dmg"] += 0.06
	if w >= 4:
		p["dmg"] += 0.05
		p["harm"] *= 0.95
	if g >= 1:
		p["gold"] += 0.08
	if g >= 2:
		p["price"] += 0.05
	if g >= 3:
		p["pot"] += 1
	if g >= 4:
		p["gold"] += 0.10
	if m >= 1:
		p["xp"] += 0.05
	if m >= 2:
		p["heal"] += 0.05
	if m >= 3:
		p["xp"] += 0.06
	if m >= 4:
		p["harm"] *= 0.94
		p["pot"] += 1
	if flags.has("bearer"):
		p["dmg"] += 0.05
	if float(flags.get("meal_t", 0.0)) > _now():
		match str(flags.get("meal", "")):
			"pike":
				p["dmg"] += 0.12
			"broth":
				p["harm"] *= 0.90
			"tart":
				p["xp"] += 0.12
			"feast":
				p["dmg"] += 0.10
				p["xp"] += 0.10
				p["harm"] *= 0.92
	if float(flags.get("song_t", 0.0)) > _now():
		p["crit"] += 0.05
	if float(flags.get("bath_t", 0.0)) > _now():
		p["xp"] += 0.05
	return p


## a companion's terms that are Lumenhollow's (society.req_state)
func req_state(r: Array) -> Array:
	match str(r[0]):
		"lumen":
			var f := str(r[1])
			return [tier(f) >= int(r[2]), "be %s with %s   (you: %s)" % [TIERS[int(r[2])], FACTIONS[f]["name"], TIERS[tier(f)]]]
		"lumen_own":
			return [not own.is_empty(), "own a house in Lumenhollow (the Reeve sells them)"]
		"lumen_q":
			return [q_done(str(r[1])), "see '%s' through" % str(QUESTS[str(r[1])]["name"])]
	return [true, str(r)]


func _test(what: String) -> bool:
	if what == "let":
		for id in own:
			if str(own[id]["use"]) == "let":
				return true
	return false


# ------------------------------------------------------------------------------------------------ houses
func owns(id: String) -> bool:
	return own.has(id)


func estate_of(house: String) -> String:
	return house.substr(5) if house.begins_with("home_") and ESTATES.has(house.substr(5)) else ""


func price_of(id: String) -> int:
	return int(round(int(ESTATES[id]["price"]) * (0.9 if flags.has("reeve_friend") else 1.0)))


func furnish_cost(id: String) -> int:
	return int(round(int(ESTATES[id]["price"]) * 0.12))


func rent_of(id: String) -> int:
	var r := float(ESTATES[id]["rent"])
	if own.has(id):
		r *= 1.0 + 0.25 * int(own[id]["furn"])
	if tier("glass") >= 4:
		r *= 1.2
	if flags.has("goodtenant"):
		r *= 1.1
	if flags.has("bearer"):
		r *= 1.5
	return int(round(r))


func due(id: String) -> int:
	if not own.has(id) or str(own[id]["use"]) != "let":
		return 0
	return clampi(int(main.day_n) - int(own[id]["from"]), 0, RENT_DAYS) * rent_of(id)


func due_all() -> int:
	var n := 0
	for id in own:
		n += due(str(id))
	return n


func daily() -> int:
	var n := 0
	for id in own:
		if str(own[id]["use"]) == "let":
			n += rent_of(str(id))
	return n


func buy(id: String) -> void:
	own[id] = {"use": "empty", "furn": 0, "from": int(main.day_n), "who": ""}
	play._banner(str(ESTATES[id]["name"]).to_upper(), "the deed is yours - live in it, or let it for %d gold a day" % rent_of(id))
	combat.burst(main.hero.global_position + Vector2(0, -40), Color(1.0, 0.85, 0.4), 16, 50.0)
	society.add_renown(6, "a householder of Lumenhollow")
	play.tutor.tip("estate")
	play.save_game()


func set_use(id: String, use: String) -> void:
	if not own.has(id):
		return
	var took := due(id)                              # what the tenant owes to today is yours before anything changes
	if took > 0:
		play.add_gold(took)
		rents += took
	if use == "home":                                # one house is home at a time
		for k in own:
			if str(own[k]["use"]) == "home":
				own[k]["use"] = "empty"
	own[id]["use"] = use
	own[id]["from"] = int(main.day_n)
	if use == "let":
		own[id]["who"] = "Dunmore the tinker" if flags.has("goodtenant") and not _has_tenant("Dunmore the tinker") else TENANTS[(absi(hash(id)) + int(main.day_n)) % TENANTS.size()]
		play._say("%s: let to %s, for %d gold a day. The Reeve holds the rent for you (up to %d days of it)." % [str(ESTATES[id]["name"]).capitalize(), own[id]["who"], rent_of(id), RENT_DAYS])
	elif use == "home":
		play._say("%s is your home now. Your own bed is free, and you wake rested." % str(ESTATES[id]["name"]).capitalize())
	else:
		play._say("%s stands empty." % str(ESTATES[id]["name"]).capitalize())
	play.save_game()


func _has_tenant(who: String) -> bool:
	for k in own:
		if str(own[k]["use"]) == "let" and str(own[k]["who"]) == who:
			return true
	return false


func furnish(id: String) -> void:
	own[id]["furn"] = mini(3, int(own[id]["furn"]) + 1)
	play._say("%s is %s now%s." % [str(ESTATES[id]["name"]).capitalize(), FURN_WORDS[int(own[id]["furn"])],
		(": it lets for %d gold a day" % rent_of(id)) if str(own[id]["use"]) != "home" else ""])
	play.save_game()


func sell(id: String) -> void:
	var took := due(id)
	var back := int(round(price_of(id) * 0.6)) + int(own[id]["furn"]) * int(round(furnish_cost(id) * 0.5))
	own.erase(id)
	play.add_gold(back + took)
	rents += took
	play._say("Sold: %s, for %d gold%s. The Reeve blots the ledger." % [ESTATES[id]["name"], back, (" (and %d of rent owing)" % took) if took > 0 else ""])
	play.save_game()


func collect() -> void:
	var n := due_all()
	if n <= 0:
		play._say("\"Nothing in the strongbox yet. Rents come in at dawn.\"")
		return
	for id in own:
		if str(own[id]["use"]) == "let":
			own[id]["from"] = int(main.day_n)
	play.add_gold(n)
	rents += n
	combat.burst(main.hero.global_position + Vector2(0, -40), Color(1.0, 0.85, 0.4), 12, 40.0)
	play._say("The Reeve counts out your rents: %d gold." % n)
	play.save_game()


func _status(id: String) -> String:
	var o: Dictionary = own[id]
	match str(o["use"]):
		"home":
			return "your home"
		"let":
			return "let to %s: %d gold a day, %d waiting" % [o["who"], rent_of(id), due(id)]
	return "standing empty"


func estates_menu() -> void:
	var opts: Array = []
	opts.append_array(society._lines("\"A house may be lived in, or let. Let, it pays you every dawn, and I hold the coin a week. Furnish it and it pays better. I take nothing. I merely notice everything.\"", WARM))
	var d := due_all()
	if not own.is_empty():
		opts.append(["Your rents: %d gold a day   -   %d gold waiting in the strongbox" % [daily(), d], 0, false, "none", null, null, GOOD])
		opts.append(["Collect your rents  (+%d gold)" % d, 0, d > 0, "call", func(): collect(); estates_menu()])
	for id in ESTATE_ORDER:
		var E: Dictionary = ESTATES[id]
		if own.has(id):
			opts.append(["%s  -  %s, %s ..." % [str(E["name"]).capitalize(), _status(id), FURN_WORDS[int(own[id]["furn"])]], 0, true, "call", func(): estate_menu(id), null, Color(0.7, 0.95, 0.9)])
		else:
			opts.append(["Buy %s  -  lets for %d gold a day" % [E["name"], int(E["rent"])], price_of(id), true, "call", func(): buy(id); estate_menu(id)])
	opts.append(["Back", 0, true, "call", func(): talk("reeve")])
	play._open("Houses of Lumenhollow  (you own %d of %d)" % [own.size(), ESTATES.size()], opts)


func estate_menu(id: String) -> void:
	if not own.has(id):
		estates_menu()
		return
	var E: Dictionary = ESTATES[id]
	var o: Dictionary = own[id]
	var opts: Array = []
	opts.append_array(society._lines("\"%s\"" % E["words"], WARM))
	opts.append(["Now: %s; %s" % [_status(id), FURN_WORDS[int(o["furn"])]], 0, false, "none", null, null, GOOD])
	if str(o["use"]) != "home":
		opts.append(["Live in it yourself  (your own bed; one home at a time)", 0, true, "call", func(): set_use(id, "home"); estate_menu(id)])
	if str(o["use"]) != "let":
		opts.append(["Let it to a tenant  (%d gold a day)" % rent_of(id), 0, true, "call", func(): set_use(id, "let"); estate_menu(id)])
	if str(o["use"]) != "empty":
		opts.append(["Leave it standing empty", 0, true, "call", func(): set_use(id, "empty"); estate_menu(id)])
	if int(o["furn"]) < 3:
		opts.append(["Furnish it: %s  (rent +25%%, better rest at home)" % FURN_WORDS[int(o["furn"]) + 1], furnish_cost(id), true, "call", func(): furnish(id); estate_menu(id)])
	opts.append(["Sell it back to the Reeve  (+%d gold)" % (int(round(price_of(id) * 0.6)) + int(o["furn"]) * int(round(furnish_cost(id) * 0.5))), 0, true, "call",
		func(): sell(id); estates_menu()])
	opts.append(["Back", 0, true, "call", func(): estates_menu()])
	play._open(str(E["name"]).capitalize(), opts)


## why a house's door will not open ("" when it will): deepcity.gd asks at the door
func door_words(house: String) -> String:
	var id := estate_of(house)
	if id == "" or own.has(id):
		return ""
	return "Locked. A board on the door: FOR SALE - %s, %d gold. Ask Reeve Pell at the Counting House, on Crystal Row." % [ESTATES[id]["name"], price_of(id)]


## the sign over a house's door (deepcity.gd)
func door_sign(house: String) -> String:
	var id := estate_of(house)
	if id == "":
		return ""
	if not own.has(id):
		return "%s  -  for sale" % str(ESTATES[id]["name"]).capitalize()
	return "%s  -  %s" % [str(ESTATES[id]["name"]).capitalize(), "your home" if str(own[id]["use"]) == "home" else ("let" if str(own[id]["use"]) == "let" else "yours")]


## what stands in one of your houses: more with every step of furnishing
func spec(h: String, fl: String) -> Dictionary:
	var sp: Dictionary = super.spec(h, fl)
	var id := estate_of(h)
	if id == "":
		return sp
	var furn := int(own[id]["furn"]) if own.has(id) else 0
	var mine: bool = own.has(id) and str(own[id]["use"]) == "home"
	var bed := "lum:mybed" if mine else "lum:tenantbed"
	var rec: Array = []
	if id == "manor" and fl == "hall":
		rec = [["i_stairs", "corner", "stairs:upper", ""], ["i_hearth", "back", "warm", "hearth"], ["i_table", "center", "", "candle"], ["i_chair", "around", "", ""], ["i_chair", "around", "", ""]]
		if furn >= 1:
			rec.append_array([["i_rug", "rug", "", ""], ["i_bookcase", "back", "", ""], ["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"], ["i_cupboard", "back", "", ""]])
		if furn >= 2:
			rec.append_array([["i_longtable", "center", "", "candle"], ["i_bench", "side", "", ""], ["u_crystal_a", "corner", "", "candle"], ["i_banner", "back", "", ""], ["i_plant", "corner", "", ""],
				["i_candles", "side", "", "candle"]])
		if furn >= 3:
			rec.append_array([["i_trophy", "back", "", ""], ["i_armor", "side", "", ""], ["i_telescope", "side", "lum:lakeview", ""], ["u_crystal_b", "corner", "", "candle"], ["i_u_dining", "center", "", "candle"]])
	elif id == "manor":
		rec = [["i_stairs", "corner", "stairs:hall", ""], ["i_finebed" if furn >= 2 else "i_bed", "back", bed, ""], ["i_chest", "side", "", ""]]
		if furn >= 1:
			rec.append_array([["i_rug", "rug", "", ""], ["i_cupboard", "back", "", ""], ["i_candles", "side", "", "candle"]])
		if furn >= 2:
			rec.append_array([["i_bath", "corner", "lum:mybath" if mine else "", ""], ["i_bookcase", "back", "", ""], ["i_plant", "corner", "", ""]])
		if furn >= 3:
			rec.append_array([["i_table", "center", "", "candle"], ["i_chair", "around", "", ""], ["u_crystal_c", "side", "", "candle"], ["i_hearth", "back", "warm", "hearth"]])
	else:
		rec = [["i_hearth", "back", "warm", "hearth"], ["i_finebed" if furn >= 3 else "i_bed", "corner", bed, ""]]
		if furn >= 1:
			rec.append_array([["i_table", "center", "", "candle"], ["i_chair", "around", "", ""], ["i_chair", "around", "", ""], ["i_rug", "rug", "", ""], ["i_cupboard", "back", "", ""]])
		if furn >= 2:
			rec.append_array([["i_shelf", "back", "", ""], ["i_plant", "corner", "", ""], ["i_candles", "side", "", "candle"], ["i_chest", "side", "", ""], ["u_shroom_c", "corner", "", "candle"]])
		if furn >= 3:
			rec.append_array([["i_bookcase", "back", "", ""], ["u_crystal_c", "side", "", "candle"], ["i_candles", "side", "", "candle"], ["i_plant", "corner", "", ""], ["i_bench", "side", "", ""]])
	sp["recipe"] = rec
	return sp


# ------------------------------------------------------------------------------------------------ talking
func _talk_more(npc: String, opts: Array) -> void:
	var at := _world_at()
	var pm: float = society.price_mult()
	match npc:
		"reeve":
			var d := due_all()
			if d > 0:
				opts.append(["Collect your rents  (+%d gold)" % d, 0, true, "call", func(): collect(); talk("reeve")])
			opts.append(["Houses: buy, let, furnish, sell ...  (you own %d)" % own.size(), 0, true, "call", func(): estates_menu(), null, Color(0.7, 0.95, 0.9)])
		"tibalt":
			var left := float(flags.get("meal_t", 0.0)) - _now()
			if left > 0.0:
				opts.append(["(You have dined: %s, for %d more minutes)" % [str(DISHES[str(flags.get("meal", "pike"))][0]).to_lower(), int(ceil(left * 15.0))], 0, false, "none", null, null, GOOD])
			for k in DISH_ORDER:
				var D: Array = DISHES[k]
				var cost := int(round(int(D[1]) * pm * (0.8 if flags.has("pike") else 1.0)))
				opts.append(["%s  -  %s, %d minutes" % [D[0], D[2], int(D[3])], cost, true, "call", func(): dine(k)])
		"hobb":
			opts.append(["A bowl of eel noodles: mends you whole", int(round(12 * pm)), true, "call", func(): _bowl("eel")])
			opts.append(["Fire-broth: the Ember fills to the brim", int(round(15 * pm)), true, "call", func(): _bowl("fire")])
			opts.append(["Noodles for the road: a healing potion's worth, in a jar", int(round(18 * pm)), play.potions < play.potion_max, "potion", null])
		"sorrel":
			var have: bool = int(flags.get("room_day", -9)) >= main.day_n - 1
			if have:
				opts.append(["(Your bed under the Cap is ready - take the stairs)", 0, false, "none", null, null, GOOD])
			else:
				opts.append(["Take a room under the Cap for the night", int(round(14 * pm)), true, "call", func(): _rent_bed()])
			opts.append(["A pot of moon-tea: mends a third of your health; no chill clings to you", int(round(6 * pm)), true, "call", func(): _tea()])
			opts.append(["Food, potions, bounties and rumours ...", 0, true, "call", func(): play.shop("inn", at)])
		"orla":
			opts.append(["Buy a cut gem ...  (only the Glasswrights sell them)", 0, true, "call", func(): gem_shop()])
			opts.append(["Your gems, and setting them ...", 0, true, "call", func(): play.gems.menu()])
		"vesper":
			if flags.has("lampfree"):
				opts.append(["The First Lamp's blessing (it is free to you)", 0, true, "call", func(): _bless()])
			opts.append(["A blessing, and the Shrine's other comforts ...", 0, true, "call", func(): play.shop("priest", at)])
		"jessa":
			if main.get("mounts") != null:
				opts.append(["See the beasts for sale, and your own ...", 0, true, "call", func(): main.mounts.stable("deep", pm, "The Glowstable", func(): talk("jessa")), null, Color(0.95, 0.85, 0.65)])
		"lyra":
			var sl := float(flags.get("song_t", 0.0)) - _now()
			if sl > 0.0:
				opts.append(["(Her song is still in your ears: +5% critical chance)", 0, false, "none", null, null, GOOD])
			opts.append(["Hear her play: +5% critical chance for a good while", 0 if flags.has("encore") else int(round(15 * pm)), true, "call", func(): _song()])
		"tubb":
			opts.append(["Soak in the Steamwell: mended whole, +5% experience for half a day", int(round(20 * pm)), true, "call", func(): _soak()])
		"garrow":
			if flags.has("lift"):
				opts.append(["Ride the Great Lift up to the surface  (it is free to you)", 0, true, "call", func(): lift_up()])
			else:
				opts.append(["(The Great Lift is stuck. He needs ore for a new cog.)", 0, false, "none", null, null, DIM])
		"noll":
			opts.append(["Take the barge from Lumenhollow ...", 0, true, "call", func(): sail_menu()])
		"dagna":
			opts.append(["Buy three lumps of ore from the day's haul", int(round(30 * pm)), true, "call", func(): _ore()])
		"enna":
			if not all_champion():
				opts.append(["(She gives her lantern to one who is Champion with the Deepwatch, the Glasswrights and the Mosswardens alike.)", 0, false, "none", null, null, DIM])
			opts.append(["Ask about the first night", 0, true, "call", func(): tell("enna", "\"The ash came down for nine days. On the tenth we went under the mountain with one lamp between four hundred of us. I was the child who carried it. It is in the Shrine on the island now. It has never once gone out.\"")])
		"wick":
			opts.append(["Ask about the lake", 0, true, "call", func(): tell("wick", ["\"She shines from underneath. Don't ask me why. I've fished her sixty years and all I know is: the deeper, the brighter.\"",
				"\"You can fish her yourself, anywhere along the shore. Mind the Pike. He takes rods.\"", "\"Tibalt pays me in dinners. Best wage I ever had.\""][randi() % 3])])
		"brannoch", "sela", "corvin":
			if society.recruited.has(npc):
				opts.append(["(%s walks with you, or waits on your word: the Party menu)" % str(NPCS[npc][0]).get_slice(" ", 0), 0, false, "none", null, null, GOOD])
			else:
				opts.append(["Ask %s to join you ..." % str(NPCS[npc][0]).get_slice(" ", 0), 0, true, "call", func(): society.companion_menu(npc), null, Color(0.9, 0.9, 1.0)])


func dine(k: String) -> void:
	var D: Array = DISHES[k]
	flags["meal"] = k
	flags["meal_t"] = _now() + float(D[3]) / 15.0        # a day is fifteen minutes long
	society.apply_perks()
	combat.heal(combat.hp_max * 0.5)
	combat.bloom(main.hero.global_position + Vector2(0, -24), 60.0, Color(1.0, 0.85, 0.5), 0.7)
	play._say("%s. Tibalt watches every bite. %s for %d minutes." % [D[0], str(D[2]).capitalize(), int(D[3])])
	play.save_game()


func _bowl(what: String) -> void:
	if what == "fire":
		combat.ember = 100.0
		play._say("Fire-broth. Your eyes water, your ears ring, and the Ember roars back to the brim.")
	else:
		combat.heal(combat.hp_max)
		play._say("Eel noodles, thick as rope. You are mended, and slightly more eel than before.")


func _rent_bed() -> void:
	flags["room_day"] = main.day_n
	play._say("Madam Sorrel hands you a key on a mushroom-shaped fob. \"Up the stair, any bed with the lamp lit.\"")
	play.save_game()


func _tea() -> void:
	combat.heal(combat.hp_max * 0.34)
	main.hero.chill_t = 0.0
	play._say("Moon-tea: pale, sweet, faintly glowing. The cold goes out of your bones.")


func _bless() -> void:
	combat.heal(combat.hp_max)
	flags["bath_t"] = maxf(float(flags.get("bath_t", 0.0)), _now() + 0.5)
	society.apply_perks()
	combat.bloom(main.hero.global_position + Vector2(0, -24), 70.0, Color(0.6, 0.85, 1.0), 0.8)
	play._say("Vesper holds the First Lamp over you. You are whole, and the dark seems a little further off (+5% experience for half a day).")


func _song() -> void:
	flags["song_t"] = _now() + (1.0 if flags.has("encore") else 0.5)
	society.apply_perks()
	combat.burst(main.hero.global_position + Vector2(0, -60), Color(0.7, 0.8, 1.0), 14, 50.0)
	tell("lyra", "The crystal harp fills Echo Hall, and the hall answers, note for note. Something in you comes into tune.   (+5% critical chance for %s.)" % ("a whole day" if flags.has("encore") else "half a day"))


func _soak() -> void:
	combat.hp = combat.hp_max
	main.hero.chill_t = 0.0
	flags["bath_t"] = _now() + 0.5
	society.apply_perks()
	combat.bloom(main.hero.global_position + Vector2(0, -24), 60.0, Color(0.7, 0.95, 1.0), 0.8)
	play._say("Hot water from under the world, up to the chin. Everything that ached stops. (+5% experience for half a day.)")


func _ore() -> void:
	if play.forage != null:
		play.forage.mats["ore"] = int(play.forage.mats.get("ore", 0)) + 3
	play._say("Three lumps of ore, still warm from the seam.")


func gem_shop() -> void:
	var opts: Array = []
	opts.append_array(society._lines("\"Cut here, under the mountain, from crystal that grew in the dark. Set them at any camp's anvil.\"", WARM))
	var pm: float = society.price_mult()
	var G = play.gems
	for grade in 2:
		for kind in G.KINDS:
			var kd: String = kind
			var gr: int = grade
			opts.append(["%s  -  %s" % [G.title(kd, gr), G.words(kd, gr)], int(round(GEM_PRICE[gr] * pm)), true, "call", func(): _buy_gem(kd, gr), null, G.COL[kd]])
	opts.append(["Back", 0, true, "call", func(): talk("orla")])
	play._open("The Glasswrights' gems", opts)


func _buy_gem(kind: String, grade: int) -> void:
	play.gems.add(kind, grade)
	play._say("%s, wrapped in a twist of blue paper." % play.gems.title(kind, grade))
	gem_shop.call_deferred()


func lift_up() -> void:
	play._say("The cage rattles up four hundred fathoms of chain. Then: wind, and the smell of ash, and the sky.")
	main.leave_city(main._city_from[0], str(main._city_from[1]))


# ------------------------------------------------------------------------------------------------ rooms
func guests(h: String, fl: String) -> Array:
	var out: Array = []
	var night: bool = main.is_night()
	var eid := estate_of(h)
	if eid != "":
		if own.has(eid) and str(own[eid]["use"]) == "let" and fl == str(HOUSES[h]["first"]):
			out.append(["tenant", "c", "lum:tenant", "Talk to your tenant", ""])
		return out
	match "%s/%s" % [h, fl]:
		"inn/hall":
			for i in (4 if night else 2):
				out.append([["merchant", "bard", "scholar", "lady", "noble", "farmer"][(i * 5 + main.day_n) % 6], "s", "lum:guest", "Talk to the guest", ""])
			out.append(["miner", "c", "lum:guest", "Talk to the miner", ""])
		"inn/rooms":
			if not society.recruited.has("corvin"):
				out.append(["quillon", "s", "npc:corvin", "Talk to the man in the corner", ""])
		"table/hall":
			out.append(["lady", "s", "lum:diner", "Talk to the diner", "lum:dine"])
			out.append(["noble", "s", "lum:diner", "Talk to the diner", "lum:dine"])
			if night:
				out.append(["merchant", "s", "lum:diner", "Talk to the diner", "lum:dine"])
			out.append(["teahost", "c", "lum:diner", "Talk to the hostess", ""])
		"eel/room":
			if not society.recruited.has("brannoch"):
				out.append(["brannoch", "s", "npc:brannoch", "Talk to the old soldier on the end stool", ""])
			out.append(["miner", "c", "lum:slurper", "Talk to the miner", ""])
			out.append(["deepwatch", "c", "lum:slurper", "Talk to the off-duty watchman", ""])
		"bank/floor":
			out.append(["scholar", "s", "lum:clerk", "Talk to the under-clerk", ""])
		"keep/hall":
			out.append(["deepwatch", "c", "lum:watch", "Talk to the watchman", "lum:duty"])
			out.append(["deepwatch", "c", "lum:watch", "Talk to the watchman", ""])
			out.append(["deepscout", "c", "lum:scout", "Talk to the scout", ""])
		"keep/armoury":
			out.append(["deepwatch", "c", "lum:watch", "Talk to the watchman", ""])
			out.append(["k_smith", "i", "sharpen", "The Keep's armourer", "sharpen"])
		"court/hall":
			out.append(["deepwatch", "c", "", "", "npc:enna"])
			out.append(["deepwatch", "c", "", "", "npc:enna"])
			out.append(["noble", "s", "lum:courtier", "Talk to the courtier", ""])
			out.append(["starpriest", "c", "lum:courtier", "Talk to the lamp-keeper", ""])
		"theatre/hall":
			if not society.recruited.has("sela"):
				out.append(["sela", "s", "npc:sela", "Talk to the dancer", ""])
			out.append(["lady", "s", "lum:listener", "Talk to the listener", ""])
			out.append(["bard", "s", "lum:listener", "Talk to the listener", ""])
		"baths/pool":
			out.append(["bather", "c", "lum:bather", "Talk to the bather", "lum:soak"])
		"stable/stalls":
			out.append(["farmer", "s", "lum:groom", "Talk to the groom", ""])
		"gem/shop":
			out.append(["gemcutter", "c", "lum:guest", "Talk to the apprentice", ""])
		"market/shop":
			out.append(["merchant", "s", "lum:guest", "Talk to the shopper", ""])
	return out


func _stairs_ok(_u: String) -> bool:
	return true


func _room_more(u: String) -> bool:
	match u:
		"lum:tea":
			play._say("A low table, a pot under a quilted cosy, cups that glow faintly when full. Madam Sorrel pours on the hour.")
		"lum:bed":
			if int(flags.get("room_day", -9)) >= main.day_n - 1:
				sleep_menu(false)
			else:
				play._say("Somebody else's bed. Madam Sorrel lets rooms, down in the tea room.")
		"lum:dine":
			talk("tibalt")
		"lum:lakeview":
			play._say("The whole Mirrormere, lit from below: the island and its one steady lamp, the boats' lanterns, the willows trailing light in the water.")
		"lum:range":
			play._say("Six pots, all of them muttering. A note is nailed above: 'IF YOU ARE NOT TIBALT, YOU ARE NOT STIRRING.'")
		"lum:deeds", "lum:forsale":
			estates_menu()
		"lum:vault":
			var d := due_all()
			play._say(("The round brass door stands a hand open. In the nearest strongbox, with your name chalked on it: %d gold of rents. The Reeve upstairs will count it out." % d) if d > 0
				else "A round brass door as thick as your arm is long. The Reeve keeps every rent in the city behind it.")
		"lum:duty":
			play._say("The duty sergeant doesn't look up. \"Captain's on the top floor. Armoury's in between. Touch nothing that glows.\"")
		"lum:orders":
			play._say("ORDERS: pairs on the Row, the Way, the Shore and the Low Street. Scouts to the parks. 'Lamp lit, gate held.' Low Gates standing: 3 of 3.")
		"lum:bunk":
			if tier("watch") < 1:
				play._say("A watchman's bunk. They are for the Deepwatch and its friends.")
			else:
				sleep_menu(false)
		"lum:gatemap":
			play._say("Three Low Gates, deep under the city, each with a lamp inked beside it. Below them the map is blank, and somebody has written: 'ASK THE SCOUTS. THEN DON'T.'")
		"lum:soak":
			talk("tubb")
		"lum:starwell":
			if main.is_night():
				var s := _step("starwell")
				if not s.is_empty() and str(s["t"]) == "look":
					_step_done("starwell")
				else:
					play._say("Up the long dark shaft, in a ring of brass: one star. You watch it for longer than you meant to.")
			else:
				play._say("The glass points straight up a shaft of dark. By day there is a far grey coin of sky. (By night, they say, a star.)")
		"lum:mybed":
			var id := estate_of(house)
			sleep_menu(id != "" and own.has(id) and int(own[id]["furn"]) >= 2)
		"lum:mybath":
			combat.hp = combat.hp_max
			main.hero.chill_t = 0.0
			play._say("Your own bath, in your own house, under your own mountain. Mended whole.")
		"lum:tenantbed":
			play._say("Your tenant's bed. A landlord has limits." if estate_of(house) != "" and own.has(estate_of(house)) and str(own[estate_of(house)]["use"]) == "let"
				else "A bare bedstead. Live here (ask the Reeve) and it is yours to sleep in.")
		_:
			if u.begins_with("comp:"):
				society.companion_menu(u.substr(5))
				return true
			return false
	return true


func sleep_menu(fine: bool) -> void:
	var opts: Array = []
	for t in [["Sleep till morning  (6:00)", 0.25], ["Sleep till midday  (12:00)", 0.5], ["Sleep till evening  (18:00)", 0.75], ["Sleep till midnight  (0:00)", 0.0]]:
		var to: float = t[1]
		opts.append([t[0], 0, true, "call", func(): _sleep(to, fine)])
	opts.append(["Not yet", 0, true, "leave", null])
	play._open("Your own bed" if estate_of(house) != "" else "A bed for the night", opts)


func _sleep(to: float, fine: bool) -> void:
	combat.screen_flash(Color(0.0, 0.0, 0.0, 1.0), 1.4)
	combat.hp = combat.hp_max
	combat.ember = 100.0
	main.hero.chill_t = 0.0
	main.pass_time_to(to)
	society.rested_t = 1800.0 if fine else 900.0
	society.apply_perks()
	play._say("You wake at %s %s, well rested (+10%% experience for %s)." % [main.clock_text(), "in your own good bed, the lake's light moving on the ceiling" if fine else "to the soft glow through the shutters",
		"two days" if fine else "a day"])
	play.save_game()


# ------------------------------------------------------------------------------------------------ coming and going
func sail_menu() -> void:
	var opts: Array = []
	var regions := {}
	for r in main.ed.get("regions", []):
		regions[int(r["id"])] = r
	if main._city_atlas != null:
		opts.append(["Solmere, the Sunlit City  -  up the river and out into the sun", int(round(30 * society.sail_mult())), true, "call",
			func(): main.enter_city(str(main._city_from[1]), false, "solmere"), null, Color(1.0, 0.86, 0.5)])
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
	opts.append(["Stay in Lumenhollow", 0, true, "leave", null])
	play._open("The barge from Lumenhollow", opts)


func journal_lines() -> Array:
	var out: Array = []
	if visits <= 0:
		return out
	out.append("Lumenhollow:  Deepwatch %s  ·  Glasswrights %s" % [TIERS[tier("watch")], TIERS[tier("glass")]])
	out.append("   Mosswardens %s" % TIERS[tier("moss")])
	var done := 0
	var open: Array = []
	for id in QUEST_ORDER:
		if q_done(id):
			done += 1
		elif q_at(id) >= 0:
			open.append(str(QUESTS[id]["name"]))
	out.append("   its people's quests: %d of %d done" % [done, QUEST_ORDER.size()])
	for k in range(0, open.size(), 2):               # two to a line, so none runs off the page
		out.append("      under way: " + ", ".join(open.slice(k, k + 2)))
	if not own.is_empty():
		var home := ""
		for id in own:
			if str(own[id]["use"]) == "home":
				home = str(ESTATES[id]["name"])
		out.append("   houses: %d of %d%s" % [own.size(), ESTATES.size(), ("  ·  home: " + home) if home != "" else ""])
		out.append("   rents: %d gold a day  ·  %d waiting at the Reeve's  ·  %d collected in all" % [daily(), due_all(), rents])   # Claude, 2026-12-11: two lines: one ran off the page
	return out


func save_state() -> Dictionary:
	var d: Dictionary = super.save_state()
	d["own"] = own
	d["rents"] = rents
	return d


func load_state(d) -> void:
	super.load_state(d)
	own = {}
	rents = 0
	if not (d is Dictionary):
		return
	rents = int(d.get("rents", 0))
	var o = d.get("own", {})
	if o is Dictionary:
		for k in o:
			if ESTATES.has(str(k)) and o[k] is Dictionary:
				own[str(k)] = {"use": str(o[k].get("use", "empty")), "furn": clampi(int(o[k].get("furn", 0)), 0, 3), "from": int(o[k].get("from", 0)), "who": str(o[k].get("who", ""))}
