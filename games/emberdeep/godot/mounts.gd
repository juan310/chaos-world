extends Node
## Claude, 2026-12-10: mounts (Sir: "add the mounts"). A beast you own carries you over the open world and through
## the streets of the cities, a good deal faster than your own feet:
##   * X whistles for it and you swing into the saddle; X again (or going indoors) and you are down. A mount will
##     not go into rooms or dungeons - it waits outside;
##   * the attack button in the saddle is a CHARGE: it needs a run-up, throws everything in its path and hits
##     hard - a fine way to open a fight. A skill, a heavy blow, the guard or a dash and you leap down to fight
##     on foot;
##   * a blow that lands on you throws you from the saddle and the beast bolts for a few seconds (the shell
##     beetle alone stands firm);
##   * every mount has its own pace and its own way: the ram and the dire wolf charge harder, the cave strider
##     does not care about water, bog or snow, the shell beetle is slow but armoured and lights the dark, the
##     Moonstag mends its rider.
## Stables sell them: the innkeepers of the coast and the isles, the Gilded Hearth in Solmere, the Glowstable in
## Lumenhollow. You keep every mount you have bought; one answers the whistle (the Party menu changes it).
## The pictures are SightForge's (assets/under.png), drawn from the side.

## id -> [name, picture, price (0: not sold), pace, stable ("world", "deep", ""), its way in words, traits]
const MountPose := preload("res://mount_pose.gd")
const Field := preload("res://field_mount.gd")
const Horse := preload("res://horse.gd")
var _last_hoof := Vector2.ZERO
var _portraits := {}
const MOUNTS := {
	"horse": ["Hazel the chestnut mare", "m_horse", 350, 1.45, "world", "steady and willing", {}],
	"ram": ["Boulder the hill ram", "m_ram", 600, 1.40, "world", "its charge hits a third harder", {"charge": 1.35}],
	"grey": ["Mistral the grey courser", "m_grey", 900, 1.60, "world", "nothing on four legs is faster", {}],
	"wolf": ["Ashfang the dire wolf", "m_wolf", 1600, 1.65, "world", "charges half again as hard; carries only a hunter of level 20",
		{"charge": 1.5, "level": 20}],
	"lizard": ["Skitter the cave strider", "m_lizard", 800, 1.50, "deep", "sure-footed: water, bog and snow do not slow it", {"sure": true}],
	"beetle": ["Lantern the shell beetle", "m_beetle", 700, 1.30, "deep", "armoured: no blow unseats you, a fifth less harm in the saddle; its shell glows",
		{"armour": 0.2, "glow": true}],
	"stag": ["The Moonstag", "m_stag", 0, 1.55, "", "mends its rider, slowly, on the road", {"mend": 0.006}],
}
const ORDER := ["horse", "ram", "grey", "wolf", "lizard", "beetle", "stag"]
const SEAT := {"m_horse": 0.60, "m_grey": 0.61, "m_ram": 0.66, "m_wolf": 0.58, "m_lizard": 0.55, "m_beetle": 0.70, "m_stag": 0.50}
const CHARGE_CD := 3.0
const CHARGE_SEC := 0.42
const BOLT_SEC := 6.0

var main
var play
var combat
var hero
var owned := {}                        # id -> true
var out := ""                          # the one that answers the whistle
var riding := false
var atlas: Texture2D                   # assets/under.png
var rects := {}                        # picture -> [x, y, w, h]
var _spr: Sprite2D                     # the beast under the rider
var _stand: Sprite2D                   # the beast waiting where you left it
var _stand_t := 0.0
var _left := false
var _charge_t := 0.0
var _charge_cd := 0.0
var _charge_dir := Vector2.RIGHT
var _charge_once := {}
var _bolt_t := 0.0
var _dust_t := 0.0
var _told := false


func setup(m) -> void:
	main = m
	play = m.play
	combat = m.combat
	hero = m.hero
	hero.mounts = self


func ready_art() -> bool:
	return atlas != null and not rects.is_empty()


func has(id: String) -> bool:
	return owned.has(id)


func trait_of(k: String, d = null):
	if out == "" or not MOUNTS.has(out):
		return d
	return (MOUNTS[out][6] as Dictionary).get(k, d)


## what the saddle gives while you sit in it: {harm}
func perks() -> Dictionary:
	return {"harm": float(trait_of("armour", 0.0)) if riding else 0.0}


func words(id: String) -> String:
	var M: Array = MOUNTS[id]
	return "%d%% faster than on foot; %s" % [int(round((float(M[3]) - 1.0) * 100.0)), M[5]]


func give(id: String, how := "") -> void:
	if not MOUNTS.has(id) or owned.has(id):
		return
	owned[id] = true
	out = id
	if play != null:
		play._banner(str(MOUNTS[id][0]).to_upper(), how if how != "" else "a mount of your own: " + words(id))
		play.tutor.tip("mount")
		play.save_game()


func choose(id: String) -> void:
	if riding:
		dismount(true)
	_drop_stand()
	out = id if owned.has(id) else ""
	if play != null:
		play._say(("%s answers your whistle now: %s." % [MOUNTS[out][0], words(out)]) if out != "" else "Your mounts stay in the stable.")
		play.save_game()


# ------------------------------------------------------------------------------------------------ up and down
func can_ride() -> String:
	if out == "" or not ready_art():
		return "You have no mount. The stables at the inns sell them."
	if main._room != null or main._dun != null:
		return "No beast will go in here. It waits outside."
	if int(trait_of("level", 0)) > int(combat.level):
		return "%s will not carry you yet (level %d)." % [str(MOUNTS[out][0]).get_slice(" ", 0), int(trait_of("level", 0))]
	if _bolt_t > 0.0:
		return "%s has bolted - give it a moment." % str(MOUNTS[out][0]).get_slice(" ", 0)
	if hero.busy() or hero.heavy_held:
		return ""
	if main.get("_fallen") != null and float(main._fallen) > 0.0:
		return ""
	return "ok"


## X: into the saddle, or down from it
func toggle() -> void:
	if riding:
		dismount()
		return
	var why := can_ride()
	if why != "ok":
		if why != "" and play != null:
			play._say(why)
		return
	mount_up()


func mount_up() -> void:
	riding = true
	_charge_t = 0.0
	_drop_stand()
	_make_spr()
	hero.mount_mul = float(MOUNTS[out][3])
	hero.sure_foot = bool(trait_of("sure", false))
	hero.ride_lift = _lift()
	hero.ride_bob = 0.0
	_last_hoof = hero.global_position
	hero._show()
	combat.sfx("dash", 0.7, -4.0)
	combat.bloom(hero.global_position + Vector2(0, -16), 34.0, Color(1.0, 0.95, 0.8), 0.35)
	_refresh()
	if not _told and play != null:
		_told = true
		play._say("In the saddle. Attack with a run-up to charge; X to get down.")


func dismount(quiet := false) -> void:
	if not riding:
		return
	riding = false
	_charge_t = 0.0
	hero.mount_mul = 1.0
	hero.sure_foot = false
	hero.ride_lift = 0.0
	hero.ride_bob = 0.0
	if _spr != null:
		_spr.queue_free()
		_spr = null
	if not quiet:
		_leave_stand(hero.global_position)
		combat.sfx("dash", 0.85, -6.0)
	_refresh()


## a blow landed on the rider (hero.gd)
func struck(from: Vector2) -> void:
	if not riding or float(trait_of("armour", 0.0)) > 0.0:
		return
	var at: Vector2 = hero.global_position
	dismount(true)
	_bolt_t = BOLT_SEC
	combat.number(at + Vector2(0, -84), "THROWN!", Color(1.0, 0.6, 0.4), true)
	combat.sparks(at + Vector2(0, -20), (at - from).normalized(), Color(0.9, 0.8, 0.6), 8, 1.0)
	hero.shove((at - from).normalized() * 34.0)


func _refresh() -> void:
	if main != null and main.society != null:
		main.society.apply_perks()


func _lift() -> float:
	if _spr is MountPose:
		return _spr.atlas_h - _spr.art.saddle - 18.0
	var pic := str(MOUNTS[out][1])
	if not rects.has(pic):
		return 18.0
	return maxf(8.0, float(rects[pic][3]) * float(SEAT.get(pic, 0.6)) - 22.0)


func _tex() -> AtlasTexture:
	var r: Array = rects[str(MOUNTS[out][1])]
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = Rect2(r[0], r[1], r[2], r[3])
	return at


func _mount_art() -> Sprite2D:
	var tex := _tex()
	var pic := str(MOUNTS[out][1])
	var equine := out in ["horse","grey"]
	var expected: Vector2 = (Vector2(73,72) if out == "horse" else Vector2(80,76)) if equine else Field.ART[out].size
	if tex.get_size() == expected:
		if not _portraits.has(pic):
			_portraits[pic] = tex.get_image()
		if _portraits[pic] != null:
			var mount = Horse.new() if equine else Field.new()
			mount.fit(_portraits[pic],out)
			mount.advance(0.0,0.0,_left,false)
			return mount
	# Keep an older or replacement atlas usable until it has matching cut lines.
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


func _make_spr() -> void:
	if _spr != null:
		_spr.queue_free()
	_left = hero.facing in [3,4,5]
	_spr = _mount_art()
	hero.visual.add_child(_spr)
	hero.visual.move_child(_spr, 1)                  # over the shadow, under the rider
	if not (_spr is MountPose):
		_place(_spr, 0.0)


# Called after movement and before posing the hero, in the same tick.
func rider_pose(delta: float) -> bool:
	if not riding or not is_instance_valid(_spr) or not (_spr is MountPose):
		return false
	var step: Vector2 = hero.global_position - _last_hoof
	_last_hoof = hero.global_position
	if step.length() > 520.0 * delta:
		step = Vector2.ZERO # warp or change of area
	if absf(step.x) > 8.0 * delta:
		_left = step.x < 0
	_spr.advance(delta,step.length(),_left,_charge_t > 0.0)
	hero.ride_bob = roundf(_spr.rise)
	return true


func shadow_scale() -> Vector2:
	var width: float = 32.0 if _spr is Horse else _spr.art.size.x*0.36
	return Vector2(width/11.0,1.55)


func rider_lean() -> float:
	var mount := _spr as MountPose
	return 0.035 + mount.run * 0.105 + mount.lean * 0.5 + (0.11 if _charge_t > 0.0 else 0.0)


func _place(s: Sprite2D, bob: float) -> void:
	var w := float(s.texture.get_width())
	var h := float(s.texture.get_height())
	s.flip_h = _left
	s.offset = Vector2.ZERO
	s.position = Vector2(-w * 0.5, -h + 4.0 - bob).round()


func _leave_stand(at: Vector2) -> void:
	_drop_stand()
	var par: Node = hero.get_parent()
	if par == null or out == "" or not ready_art():
		return
	_stand = _mount_art()
	if _stand is MountPose:
		_stand.waiting = true
	else:
		_stand.flip_h = _left
		_stand.offset = Vector2(-float(_stand.texture.get_width()) * 0.5, -float(_stand.texture.get_height()) + 4.0)
	par.add_child(_stand)
	_stand.global_position = at + Vector2(26.0 if _left else -26.0, 2.0)
	_stand_t = 40.0


func _drop_stand() -> void:
	if _stand != null and is_instance_valid(_stand):
		_stand.queue_free()
	_stand = null


# ------------------------------------------------------------------------------------------------ the charge
## the attack button in the saddle (hero.gd)
func charge(aim: Vector2) -> void:
	if not riding or _charge_t > 0.0:
		return
	if _charge_cd > 0.0:
		return
	if hero.velocity.length() < hero.max_speed * 0.45:
		combat.number(hero.global_position + Vector2(0, -80), "needs a run-up", Color(0.9, 0.88, 0.8), false)
		_charge_cd = 0.4
		return
	_charge_dir = hero.velocity.normalized()
	if aim != Vector2.ZERO and aim.dot(_charge_dir) > 0.3:
		_charge_dir = (_charge_dir + aim.normalized() * 0.6).normalized()
	_charge_t = CHARGE_SEC
	_charge_cd = CHARGE_CD
	_charge_once = {}
	hero.mount_mul = float(MOUNTS[out][3]) * 1.35
	combat.sfx("dash", 0.6, 0.0)
	combat.trauma = minf(1.0, combat.trauma + 0.12)


func _charging(delta: float) -> void:
	_charge_t -= delta
	var from: Vector2 = hero.global_position + Vector2(0, -18)
	var n: int = combat.hit_arc(from + _charge_dir * 10.0, _charge_dir, 50.0, 150.0, {"mult": 1.9 * float(trait_of("charge", 1.0)),
		"kb": 430.0, "stop": 5, "poise": 44.0, "crit": 0.1, "once": _charge_once, "shake": 0.4, "id": "ride"})
	if n > 0:
		combat.sparks(from + _charge_dir * 30.0, _charge_dir, Color(1.0, 0.9, 0.7), 10, 1.3)
	if _charge_t <= 0.0:
		hero.mount_mul = float(MOUNTS[out][3])


# ------------------------------------------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	if hero == null:
		return
	_charge_cd = maxf(0.0, _charge_cd - delta)
	_bolt_t = maxf(0.0, _bolt_t - delta)
	if _stand != null:
		_stand_t -= delta
		var par: Node = hero.get_parent()
		if not is_instance_valid(_stand) or _stand.get_parent() != par or _stand_t <= 0.0 \
				or _stand.global_position.distance_to(hero.global_position) > 620.0:
			_drop_stand()                              # it wanders off to graze; a whistle brings it back
		else:
			if _stand is MountPose:
				_stand.advance(delta,0.0,_left,false)
			if _stand_t < 1.0:
				_stand.modulate.a = _stand_t
	if not riding:
		return
	if main._room != null or main._dun != null or combat.hp <= 0.0:
		dismount(true)
		return
	if _spr == null or not is_instance_valid(_spr):
		_make_spr()
	if _spr is MountPose:
		pass # facing already follows resolved movement
	elif hero.velocity.x < -8.0:
		_left = true
	elif hero.velocity.x > 8.0:
		_left = false
	var sp: float = hero.ground_speed if _spr is MountPose else hero.velocity.length()
	if sp > 20.0:
		_dust_t -= delta
		if _dust_t <= 0.0 and sp > 150.0:
			_dust_t = 0.16
			combat.sparks(hero.global_position + Vector2(0, -2), -hero.velocity.normalized() + Vector2(0, -0.6), Color(0.75, 0.7, 0.6, 0.7), 2, 0.5)
	if not (_spr is MountPose):
		_place(_spr, 0.0)
	if _charge_t > 0.0:
		_charging(delta)
	var mend := float(trait_of("mend", 0.0))
	if mend > 0.0 and combat.hp > 0.0 and combat.hp < combat.hp_max and combat._clock - combat.last_fight > 4.0:
		combat.hp = minf(combat.hp_max, combat.hp + combat.hp_max * mend * delta)


## the shell beetle's glow, for the world's light at night (main.gd): [where, radius px, colour, strength] or []
func glow() -> Array:
	if not riding or not bool(trait_of("glow", false)):
		return []
	return [hero.global_position + Vector2(0, -22), 170.0, Color(0.6, 1.0, 0.85), 0.8]


# ------------------------------------------------------------------------------------------------ menus
## your mounts: which one answers the whistle (the Party menu, and every stable)
func menu(back := Callable()) -> void:
	var opts: Array = []
	if owned.is_empty():
		opts.append(["You have no mount yet. The innkeepers keep stables;", 0, false, "none", null, null, Color(1.0, 0.92, 0.75)])
		opts.append(["the cities sell rarer beasts.", 0, false, "none", null, null, Color(1.0, 0.92, 0.75)])
	for id in ORDER:
		if not owned.has(id):
			continue
		var mark := "  (answers your whistle)" if id == out else ""
		opts.append(["%s%s  -  %s" % [MOUNTS[id][0], mark, words(id)], 0, id != out, "call", func(): choose(id); menu(back)])
	if out != "":
		opts.append(["Get down" if riding else "Ride  (X)", 0, true, "call", func(): toggle()])
	opts.append(["Back" if back.is_valid() else "Close", 0, true, "call" if back.is_valid() else "leave", back if back.is_valid() else null])
	play._open("Your mounts  (%d of %d)" % [owned.size(), MOUNTS.size()], opts)


## a stable's counter: "world" (the inns, Solmere) or "deep" (Lumenhollow, which has every beast)
func stable(which: String, price_mult: float, title := "The stable", back := Callable()) -> void:
	var opts: Array = []
	if not ready_art():
		opts.append(["The stalls are empty today.", 0, false, "none", null, null, Color(1.0, 0.92, 0.75)])
	else:
		for id in ORDER:
			var M: Array = MOUNTS[id]
			if int(M[2]) <= 0 or owned.has(id) or not (which == "deep" or str(M[4]) == which):
				continue
			var cost := int(round(int(M[2]) * price_mult))
			opts.append(["%s  -  %s" % [M[0], words(id)], cost, true, "call", func(): give(id)])
	opts.append(["Your mounts ...", 0, true, "call", func(): menu(func(): stable(which, price_mult, title, back))])
	opts.append(["Back" if back.is_valid() else "Leave", 0, true, "call" if back.is_valid() else "leave", back if back.is_valid() else null])
	play._open(title, opts)


func journal_line() -> String:
	if owned.is_empty():
		return ""
	return "Mounts: %d of %d%s" % [owned.size(), MOUNTS.size(), ("   -   %s answers your whistle (X)" % MOUNTS[out][0]) if out != "" else ""]


func save_state() -> Dictionary:
	return {"owned": owned.keys(), "out": out}


func load_state(d) -> void:
	owned = {}
	out = ""
	if not (d is Dictionary):                        # a new game, or a save from before the mounts
		return
	var o = d.get("owned", [])
	if o is Array:
		for k in o:
			if MOUNTS.has(str(k)):
				owned[str(k)] = true
	out = str(d.get("out", ""))
	if not owned.has(out):
		out = ""
