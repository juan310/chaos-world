extends Node
## Claude, 2026-12-07: the main story, "The Eight Rays" (design/storyline.md), told through places that are in the world:
##   * a prologue and five acts of chapters; each chapter has one goal: reach a place, clear a dungeon, return shards,
##     face a named foe at a castle, or speak with the King
##   * the eight Sunshards: the Hearthshard (Wick's End), five on the roads (any order: three open Last Bell), two on the isles
##   * Morrow's two duels and the Regent's fight spawn at their castles when you come near; each ends in a choice
##   * the 3D story scenes (scenes3d.gd) play as chapters open and close; the journal can play any you have seen again
##   * the goal sits at the top of the bounty list, and the gold arrow points to it when no bounty has a place
##   * the ending: three choices and a hidden fourth at the bottom of the Spiral Stair, each with its scene and an epilogue
## Saved with the game (play.gd keeps it under "story").

const T := 32.0

## id, act, title, goal (%d = count), step kind, step arg, scene when it opens, scene when it is done
const CHAPTERS := [
	{"id": "lamp", "act": "Prologue", "title": "The Lamp in the Ash", "goal": "Follow the gold arrow to Wick’s End",
		"step": "reach", "arg": "Wick's End", "open": ["sunfall", "elyndra", "lamp"], "done": "guttering"},
	{"id": "warden", "act": "Act I", "title": "The Warden's Lantern", "goal": "Find the Hearthshard in the Emberdeep",
		"step": "clear", "arg": "Emberdeep", "done": "warden"},
	{"id": "home", "act": "Act I", "title": "The Hearth Relit", "goal": "Light a torch or fireplace at Wick’s End",
		"step": "reach", "arg": "Wick's End", "done": "relit", "shard": "hearth"},
	{"id": "roads", "act": "Act II", "title": "The Five Roads", "goal": "Win back shards on the five roads (%d / 3)",
		"step": "roads", "arg": 3},
	{"id": "gates", "act": "Act III", "title": "The Gates of Last Bell", "goal": "Go to Last Bell, the capital",
		"step": "reach", "arg": "Last Bell", "done": "gates"},
	{"id": "audience", "act": "Act III", "title": "The King Who Forgets", "goal": "Seek an audience with King Corvin (Last Bell's great hall)",
		"step": "event", "arg": "king", "done": "king"},
	{"id": "catacombs", "act": "Act III", "title": "What the Catacombs Keep", "goal": "Clear the Catacombs: find Hollis Vane's papers",
		"step": "clear", "arg": "The Catacombs", "done":"papers"},
	{"id": "duel1", "act": "Act III", "title": "The First Duel", "goal": "Face Morrow at Kingsgate Castle",
		"step": "duel", "arg": "Kingsgate Castle", "foe": "Morrow, the Regent's Knight", "kind": "knight", "skin": "morrow", "meet":"oath", "lv": 32},
	{"id": "duel2", "act": "Act III", "title": "The Second Duel", "goal": "Face Morrow again at Ashwall Castle",
		"step": "duel", "arg": "Ashwall Castle", "foe": "Morrow, the Regent's Knight", "kind": "knight", "skin": "morrow", "meet":"ashwall", "lv": 35},
	{"id": "regent", "act": "Act III", "title": "The Regent of Ash", "goal": "Face the Regent in the Sunken Palace",
		"step": "duel", "arg": "The Sunken Palace", "foe": "Maelis, the Regent of Ash", "kind": "lich", "skin": "regent", "lv": 38,
		"meet": "regent"},
	{"id": "fog", "act": "Act IV", "title": "Into the Black Fog", "goal": "Sail to the isles: Drowned Harbor or Stormwatch",
		"step": "reach_any", "arg": ["Drowned Harbor", "Stormwatch"], "open": ["fog"]},
	{"id": "isles", "act": "Act IV", "title": "Sea and Sky", "goal": "Take the Pearl Shard (the Tide Temple) and the Storm Shard (the Storm Eye) (%d / 2)",
		"step": "isles", "arg": 2},
	{"id": "rim", "act": "Act V", "title": "The Rim", "goal": "Go to Sun's Core Rim, at the edge of the Maw",
		"step": "reach", "arg": "Sun's Core Rim", "done": "rim"},
	{"id": "stair", "act": "Act V", "title": "The Spiral Stair", "goal": "Clear the Spiral Stair: the Heart of the Gloam waits below",
		"step": "clear", "arg": "The Spiral Stair", "done": "heart"},
	{"id": "end", "act": "Epilogue", "title": "The Eight Rays", "goal": "The story is told. The world goes on.", "step": "none"},
]

## the five roads and the two isles: dungeon -> [shard id, shard name, scene]
const ROADS := {
	"The Drowned Bell": ["bell", "the Bell Shard", "bell"],
	"Wreck Graveyard": ["tide", "the Tide Shard", "ledger"],
	"The Sunken Forges": ["forge", "the Forge Shard", "forge"],
	"The Cinder Pits": ["glass", "the Glass Shard", "furnace"],
	"Hollow Oak Den": ["thorn", "the Thorn Shard", "root"],
}
const ISLES := {
	"The Tide Temple": ["pearl", "the Pearl Shard", "pearl"],
	"The Storm Eye": ["storm", "the Storm Shard", "tempest"],
}

var main
var play
var combat
var society
var active := true
var ch := 0
var shards := {}                     # shard id -> true
var seen := {}                       # scene id -> true (the journal can play them again)
var choices := {}                    # "morrow1", "morrow2", "regent", "ending" ...
var foe = null                       # the named foe of a duel chapter, when it is out
var _foe_out := false
var _t := 0.0
var _queue: Array = []               # scenes waiting to play, one after another
var _after: Array = []               # what to do when the queue is empty (Callables)
var _ask := ""                       # a choice still to be made: "morrow1", "morrow2", "regent", "ending"


func setup(m) -> void:
	main = m
	play = m.play
	combat = m.combat
	society = m.society
	active = not main._film


func ready_up(d) -> void:
	if d is Dictionary:
		ch = clampi(int(d.get("ch", 0)), 0, CHAPTERS.size() - 1)
		for k in d.get("shards", []):
			shards[str(k)] = true
		for k in d.get("seen", []):
			seen[str(k)] = true
		var c = d.get("choices", {})
		if c is Dictionary:
			choices = c
		_ask = str(d.get("ask", ""))
		for queued in d.get("pending",[]):
			if main.cut.SCENES.has(str(queued)) and not seen.has(queued): _queue.append(str(queued))
		if ch==8 and choices.get("morrow1")=="slain" and _ask=="":
			ch=9
	# Older runs keep their chapter. An unfinished prologue gets the missing scene
	# in sequence. Completed prologues can revisit it in the journal.
	if active and not seen.has("elyndra") and not _queue.has("elyndra"):
		if _queue.has("lamp"):
			_queue.insert(_queue.find("lamp"),"elyndra")
		elif ch > 0 or seen.has("lamp"):
			seen.elyndra=true
			for i in MEMORIES.size():
				if combat.level >= (i+1)*10: seen[MEMORIES[i]]=true
	if active and ch == 0 and not seen.has("sunfall") and _queue.is_empty():
		_open_chapter()


func save_state() -> Dictionary:
	# A scene in progress must come back if the window closes mid-line.
	var pending:=_queue.duplicate()
	var viewed:=seen.keys()
	if main.cut!=null and main.cut.playing and main.cut.id==_showing and _showing!="":
		viewed.erase(_showing)
		pending.push_front(_showing)
	return {"lamp":main.lamps.fuel_state() if main.lamps!=null else {}, "ch": ch, "shards": shards.keys(), "seen": viewed, "choices": choices, "ask": _ask, "pending":pending}


func chapter() -> Dictionary:
	return CHAPTERS[ch]


func road_shards() -> int:
	var n := 0
	for k in ROADS:
		if shards.has(str(ROADS[k][0])):
			n += 1
	return n


func isle_shards() -> int:
	var n := 0
	for k in ISLES:
		if shards.has(str(ISLES[k][0])):
			n += 1
	return n


# ------------------------------------------------------------------------------------------------ each frame
func update(delta: float) -> void:
	if not active:
		return
	if play.menu_open(): return
	if not _queue.is_empty() and main.cut != null and not main.cut.playing:
		_play_next()
		return
	if main.cut != null and main.cut.playing:
		return
	if _queue.is_empty() and not _after.is_empty():
		var f: Callable = _after.pop_front()
		f.call()
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.4
	if _ask in ["","ending"] and memory_check(): return
	if _ask != "":                                  # a choice was put off (Esc): ask again
		if not play._menu_open:
			_ask_again()
		return
	_shards_from_dungeons()
	var c := chapter()
	match str(c["step"]):
		"reach":
			if c.id=="home" and not main.lamps.lit("Wick's End"): return
			if _near(str(c["arg"]), 10.0) or (c.id=="home" and not main.indoors()):
				if c.id=="lamp":
					if not main._film and not main.fireside.known("ash"): return
					choices.wick_wave=0
				_done()
		"reach_any":
			for nm in c["arg"]:
				if _near(str(nm), 12.0):
					_done()
					break
		"clear":
			if choices.has("wick_wave"): return
			if choices.get("searching",false):
				if not main.indoors() and not _near("The Spiral Stair",10): _away_from_stair=true
				if (road_shards()==5 and not choices.get("pilgrimage",false)) or (_away_from_stair and _near("The Spiral Stair",8)):
					choices.erase("searching")
					_ask="ending"
				return
			if play.cleared.has(str(c["arg"])) and main._dun == null:
				_done()
		"roads":
			if road_shards() >= int(c["arg"]):
				_done()
		"isles":
			if isle_shards() >= int(c["arg"]):
				_done()
		"duel":
			_duel(c)


func _near(nm: String, tiles: float) -> bool:
	if main.indoors():
		return false
	var p: Dictionary = main.world.place(nm)
	if p.is_empty():
		return false
	return main.hero.global_position.distance_to(Vector2(p["x"], p["y"])) < tiles * T


## a dungeon of the roads or the isles cleared: its shard is yours (from Act II on), with its scene
func _shards_from_dungeons() -> void:
	if ch < 3 or main._dun != null:
		return
	for k in ROADS:
		_win(k, ROADS[k])
	if ch >= 10:
		for k in ISLES:
			_win(k, ISLES[k])


func _win(dungeon: String, s: Array) -> void:
	if shards.has(str(s[0])) or not play.cleared.has(dungeon):
		return
	shards[str(s[0])] = true
	society.add_renown(40, "a Sunshard returned")
	play._banner(str(s[1]).to_upper(), "%d of the eight Sunshards burn in your lantern" % (shards.size()-int(shards.has("crown"))))
	if str(s[2]) != "":
		_queue.append(str(s[2]))
	play.save_game()


# ------------------------------------------------------------------------------------------------ chapters
func _open_chapter() -> void:
	var c := chapter()
	for s in c.get("open", []):
		_queue.append(str(s))
	_after.append(func(): play._banner("%s: %s" % [str(c["act"]).to_upper(), str(c["title"]).to_upper()], _goal_words()))
	if str(c["step"]) == "roads":                   # recover early clears with their own memories
		for k in ROADS:
			if play.cleared.has(k):
				_win(k, ROADS[k])


func _done() -> void:
	var c := chapter()
	if c.has("shard"):
		shards[str(c["shard"])] = true
	if c.has("done"):
		_queue.append(str(c["done"]))
	society.add_renown(30, "the story moves on")
	_advance()


func _advance() -> void:
	if ch >= CHAPTERS.size() - 1:
		return
	if str(chapter()["id"]) == "stair":             # the bottom of the Spiral Stair: the choice comes after the scene
		_ask = "ending"
		return
	ch += 1
	if chapter().id=="duel2" and choices.get("morrow1")=="slain":
		ch+=1
		play._say("A sealed order in Morrow’s coat names the Sunken Palace. The Regent waits there.")
	_open_chapter()
	play.save_game()


## the goal under the chapter's title, with its count
func next_road()->String:
	var best:=""
	var dist:=INF
	for k in ROADS:
		if shards.has(ROADS[k][0]) or play.cleared.has(k): continue
		var p:Dictionary=main.world.place(k)
		if p.is_empty(): continue
		var d:float=main.outside_at().distance_squared_to(Vector2(p.x,p.y))
		if d<dist:
			dist=d
			best=k
	return best

func road_tip()->String:
	var next:=next_road()
	if next=="": return "All roads lead to Last Bell. Carry the light to the capital."
	return "Last Bell opens for three road shards. Search %s for %s."%[next,ROADS[next][1]]

func _goal_words() -> String:
	if active and main._dun!=null and main._dun.place_name=="Emberdeep" and not main._dun.set_rematch:
		var d=main._dun
		if d.cleared: return "Take the hoard at the north wall" if d.hoard_waits() else "Raise the lantern in the Warden’s hall to leave"
		if d.has_key: return "Defeat the Warden · Stand in his glowing seal"
		if is_instance_valid(d.key_node): return "Pick up the Hall Key"
		return "Find the Keybearer beyond the ambush hall"
	if choices.has("wick_wave"): return "Defend Wick's End square  ·  Wave %d/2" % (1+int(choices.wick_wave))
	var c := chapter()
	if choices.get("searching",false):
		if road_shards()==5: return "Visit a shrine for the trials or return to the Spiral Stair"
		return "Find the remaining Sunshards or return to the Spiral Stair"
	if c.id=="roads" and road_shards()<3:
		var next:=next_road()
		if next!="": return "%s  ·  %s  (%d/3)"%[ROADS[next][1],next,road_shards()]
	var g: String = str(c["goal"])
	if "%d" in g:
		g = g % (road_shards() if str(c["step"]) == "roads" else isle_shards())
	return g


# ------------------------------------------------------------------------------------------------ duels
func _duel(c: Dictionary) -> void:
	var p: Dictionary = main.world.place(str(c["arg"]))
	if p.is_empty():
		return
	var at := Vector2(p["x"], p["y"])
	if _foe_out:
		if foe == null or not is_instance_valid(foe) or foe.dead:   # it fell (and may be gone already)
			_foe_out = false
			foe = null
			_duel_won(c)
		return
	if main.indoors() or main.hero.global_position.distance_to(at) > 26.0 * T:
		return
	if main._region_t > 3.0:                         # Claude, 2026-12-07: let the land's name fade before the foe's
		return
	if c.has("meet") and not seen.has(str(c["meet"])):
		_queue.append(str(c["meet"]))
		return
	var ft: Vector2i = main.world._free_tile(Vector2i(int(at.x / T), int(at.y / T)) + Vector2i(0, 6))
	var spot: Vector2 = (Vector2(ft) + Vector2(0.5, 0.5)) * T if ft.x >= 0 else at
	_foe_out = true
	foe = main._spawn_enemy(str(c["kind"]), spot, maxi(int(c["lv"]), combat.level), str(c.get("skin", "")))
	foe.display_name = str(c["foe"])
	foe.hp_max *= 4.0
	foe.hp = foe.hp_max
	foe.dmg *= 1.3
	foe.boss = true
	foe.engage()
	play._banner(str(c["foe"]).to_upper(), str(c["title"]))


func _duel_won(c: Dictionary) -> void:
	_ask = {"duel1": "morrow1", "duel2": "morrow2", "regent": "regent"}.get(str(c["id"]), "")


func _ask_again() -> void:
	match _ask:
		"morrow1", "morrow2":
			var key := _ask
			var opts: Array = []
			opts.append_array(society._lines("Morrow drops to one knee in the ash. \"Finish it, or let me go.\"", Color(1.0, 0.92, 0.75)))
			opts.append(["Spare him", 0, true, "call", func(): _morrow(key, "spared")])
			opts.append(["End him", 0, true, "call", func(): _morrow(key, "slain")])
			play._open("Morrow yields", opts)
		"regent":
			var opts2: Array = []
			opts2.append_array(society._lines("The Ember Crown falls from the Regent's brow. \"Do it. Then nothing will hurt any more.\"", Color(1.0, 0.92, 0.75)))
			opts2.append(["Spare her: take her to her father", 0, true, "call", func(): _regent("spared")])
			opts2.append(["End her", 0, true, "call", func(): _regent("slain")])
			play._open("The Regent of Ash", opts2)
		"ending":
			_ending_menu()


func _morrow(key: String, how: String) -> void:
	choices[key] = how
	_ask = ""
	play._menu_open = false
	if key == "morrow2" and how == "spared" and choices.get("morrow1", "") == "spared":
		if society.rank >= 4:                        # a Knight of the realm: his oath was to the Crown
			_queue.append("morrow")
			_after.append(_morrow_joins)
		else:
			play._say("Morrow: \"You are no knight of the realm. My oath holds me to her.\" He limps away into the ash.")
	elif how == "slain" and key == "morrow2":
		play._say("Morrow's sword falls in the ash. It will hang in Kingsgate.")
	_advance()


func _morrow_joins() -> void:
	society.recruited["morrow"] = true
	play.save_game()
	play._banner("MORROW KNEELS", "his blade is yours - change your party with O")


func _regent(how: String) -> void:
	choices["regent"] = how
	_ask = ""
	play._menu_open = false
	shards["crown"] = true
	play._banner("THE EMBER CROWN", "its light can part the black fog at sea")
	_advance()


# ------------------------------------------------------------------------------------------------ the King
## society.gd asks first when you speak with the King: the audience chapter takes the meeting
func event(what: String) -> bool:
	if not active:
		return false
	var c := chapter()
	if str(c["step"]) == "event" and str(c["arg"]) == what:
		_done()
		return true
	return false


# ------------------------------------------------------------------------------------------------ the ending
func _ending_menu() -> void:
	var all8 := shards.size() - (1 if shards.has("crown") else 0) >= 8
	var six := shards.size() - (1 if shards.has("crown") else 0) >= 6
	var opts: Array = []
	opts.append_array(society._lines("Cinder and the Heart of the Gloam face each other: the same sun, split in two. " +
		"\"Choose, Torch-bearer. What will the world keep?\"", Color(1.0, 0.92, 0.75)))
	opts.append(["Dawn: give the shards and Cinder back to the sky" + ("" if all8 else "   (needs all eight shards)"), 0, all8,
		"call", func(): _ending("dawn")])
	opts.append(["The Ember Crown: take the Heart's fire into yourself", 0, true, "call", func(): _ending("crowned")])
	opts.append(["Many Hearths: a spark of Cinder for every town" + ("" if six else "   (needs six shards)"), 0, six,
		"call", func(): _ending("hearths")])
	if all8 and seen.has("mirror"):
		opts.append(["The Ninth Light · Share the burden and bring Elyndra home",0,true,"call",func(): _ending("twins")])
	else:
		opts.append(["Seek the remaining shards before choosing" if not all8 else "Go back · Explore Elyndra’s trials at a shrine",0,true,"call",_go_back])
	play._open("The Heart of the Gloam", opts)

func _go_back():
	play._menu_open=false
	choices["searching"]=true
	choices["pilgrimage"]=road_shards()==5
	_ask=""
	_away_from_stair=false
	play.save_game()

var _away_from_stair:=false


func _ending(which: String) -> void:
	choices["ending"] = which
	_ask = ""
	play._menu_open = false
	_queue.append(which)
	_after.append(_epilogue)
	ch = CHAPTERS.size() - 1
	play.save_game()


func _epilogue() -> void:
	var words := {"twins":"The morning belongs to all of us.", "dawn": "Morning, at last.", "crowned": "Long live the living sun.", "hearths": "No town will ever be dark again."}
	play._banner("THE EIGHT RAYS", str(words.get(choices.get("ending", ""), "")))
	var lines: Array = []
	if choices.has("regent"):
		lines.append("Maelis tends her father's memory garden." if choices["regent"] == "spared" else "The Regent's tomb has no name.")
	var mem := shards.size() - (1 if shards.has("crown") else 0)
	lines.append("The old king called his daughter by name." if mem >= 6 else "The old king never knew her.")
	if choices.get("morrow1")=="slain":
		lines.append("The watch at Kingsgate keeps an empty place for Morrow.")
	elif choices.has("morrow2"):
		lines.append("Morrow guards the new hearth of Last Bell." if choices["morrow2"] == "spared" else "Morrow's sword hangs in Kingsgate.")
	play._say("   ".join(lines))


# ------------------------------------------------------------------------------------------------ scenes
var _showing:=""
func _play_next() -> void:
	var id: String = _queue.pop_front()
	_showing=id
	seen[id] = true
	main.cut.play(id)
	play.save_game()


## the journal: play again a scene you have seen
func replay(id: String) -> void:
	if seen.has(id) and main.cut != null and not main.cut.playing:
		_showing=""
		main.cut.play(id)


# ------------------------------------------------------------------------------------------------ the screen
## the story's lines for the top of the bounty list: [title, goal]
func hud_lines() -> Array:
	if not active:
		return []
	var c := chapter()
	var g := _goal_words()
	if choices.has("wick_wave"): c={"act":"Prologue","title":"The Siege of Wick's End","step":"reach"}
	var tg := target()
	if not main.indoors() and tg != Vector2.INF and str(c["step"]) != "none":
		var d: Vector2 = tg - main.hero.global_position
		g += "   ·   " + ("here" if d.length() < 8.0 * T else main._dir_words(d))
	return ["%s  ·  %s" % [str(c["act"]), str(c["title"])], g]


## where the goal is (Vector2.INF when it has no one place)
func target() -> Vector2:
	if active and choices.has("wick_wave"): return main.wick.target()
	if active and ch==2 and not main.indoors() and _near("Wick's End",16) and not main.lamps.lit("Wick's End"):
		var torch=main.lamps.nearest_fire("Wick's End")
		if torch!=null: return torch.global_position
	if not active:
		return Vector2.INF
	var c := chapter()
	var nm := ""
	var step:String="roads" if choices.get("searching",false) else str(c["step"])
	match step:
		"reach", "clear", "duel":
			nm = str(c["arg"])
		"reach_any":
			nm = str(c["arg"][0])
		"event":
			nm = "Last Bell"
		"roads":
			nm="The Spiral Stair" if road_shards()==5 else next_road()
		"isles":
			for k in ISLES:
				if not shards.has(str(ISLES[k][0])):
					nm = k
					break
	if nm == "":
		return Vector2.INF
	if foe != null and is_instance_valid(foe) and not foe.dead:
		return foe.global_position
	var p2: Dictionary = main.world.place(nm)
	return Vector2.INF if p2.is_empty() else Vector2(p2["x"], p2["y"])


## the journal's story page
func journal_lines() -> Array:
	var out: Array = []
	if not active:
		return out
	var c := chapter()
	out.append(["THE STORY  -  %s: %s" % [str(c["act"]), str(c["title"])], Color(1.0, 0.8, 0.45)])
	out.append(["   " + _goal_words(), Color(1.0, 0.95, 0.85)])
	var names: Array = []
	for k in ["hearth", "bell", "tide", "forge", "glass", "thorn", "pearl", "storm"]:
		if shards.has(k):
			names.append(k)
	out.append(["   Sunshards %d / 8   %s%s" % [names.size(), ", ".join(names), "   ·   the Ember Crown" if shards.has("crown") else ""],
		Color(1.0, 0.85, 0.5)])
	return out

const MEMORIES := ["mercy","instinct","sacred","wings","awaken"]
const CHOIR := "The Silent Choir"
const VIGIL := "The First Vigil"
const TRIALS := {CHOIR:20,VIGIL:40}
var _memory_after := 0.0

func memory_check() -> bool:
	if not seen.has("elyndra") or main.indoors() or play.menu_open() or combat.in_fight() or combat.hp <= 0: return false
	if not _queue.is_empty() or (is_instance_valid(foe) and not foe.dead): return false
	var next := ""
	if play.cleared.has(VIGIL) and not seen.has("mirror"): next="mirror"
	elif combat._clock >= _memory_after:
		for i in MEMORIES.size():
			if combat.level >= 10*(i+1) and not seen.has(MEMORIES[i]):
				next=MEMORIES[i]
				break
	if next=="": return false
	_queue.append(next)
	_memory_after=combat._clock+25.0
	return true

func home_dream():
	if active and seen.has("elyndra") and not seen.has("dream") and not _queue.has("dream") and not choices.has("ending"):
		_queue.append("dream")

func at_shrine() -> bool:
	if main.indoors() or combat.in_fight() or combat.hp<=0: return false
	for p in play._places:
		if p[1]=="shrine" and play.visited.has(p[0]) and main.hero.global_position.distance_to(p[2]) < p[3]+2*T:
			return true
	return false

func can_enter(place:String) -> bool:
	return TRIALS.has(place) and not play.cleared.has(place) and combat.level>=TRIALS[place] and \
		(place!=VIGIL or play.cleared.has(CHOIR)) and at_shrine()

func add_temples(opts:Array):
	if not at_shrine(): return
	for place in TRIALS:
		var trial:String=place
		if play.cleared.has(trial): continue
		var label:="Face your first life" if trial==VIGIL else "Silence the fallen knights"
		if trial==VIGIL and not play.cleared.has(CHOIR): label="Clear the Choir first"
		opts.append(["Lv %d · %s · %s" % [TRIALS[trial],trial,label],0,can_enter(trial),"call",func(): enter_trial(trial)])

func enter_trial(place:String):
	if not can_enter(place): return
	play._menu_open=false
	main._enter_dungeon([main.hero.global_position-Vector2(0,40),0,0,0,{"name":place,"kind":"crypt" if place==CHOIR else "dungeon"}])
