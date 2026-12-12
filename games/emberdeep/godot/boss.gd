extends "res://critter.gd"
## Claude, 2026-12-10: the lords of the deep places and of the wild lands. A boss is a critter with a name, a size, a colour
## and a list of MOVES; it picks one, paints its warning on the ground, strikes, rests a moment, and picks another.
##   * three phases: at two thirds and at one third of its health it roars (nothing harms it for a breath), throws you
##     back, calls help, grows quicker and learns the moves of its next phase
##   * every move is fair: its shape is painted first (red), and the one that fills the room shows blue places to stand
##   * health grows with the hero's own level (see dungeon.gd and main.gd), so a boss is a fight whenever you come
## The roster (who waits where) is at the bottom: DEEP for dungeons and crypts, LORDS for the lairs of each land.

## move -> [warning s, strike s, rest s]
const MOVES := {
	"slam": [0.9, 0.34, 0.75],      # a leap that lands where the circle is
	"sweep": [0.7, 0.24, 0.6],      # a wide arc in front
	"nova": [0.8, 0.5, 0.7],        # a ring of bolts (two rings in the last phase)
	"charge": [0.85, 0.5, 0.9],     # a rush down a lane; into a wall and it is dazed
	"rain": [0.5, 2.0, 0.6],        # circles fall where you stand, one after another
	"fan": [0.6, 0.95, 0.6],        # volleys of bolts thrown at you
	"spiral": [0.8, 2.2, 0.8],      # turning arms of bolts
	"summon": [0.9, 0.25, 0.6],     # calls its kin
	"blink": [0.55, 0.24, 0.5],     # gone, then behind you, swinging
	"pull": [0.8, 0.3, 0.2],        # drags you in, then sweeps
	"breath": [0.8, 1.3, 0.7],      # a cone held for a while
	"cross": [1.0, 0.35, 0.7],      # lanes out from it like a star
	"pools": [0.7, 0.25, 0.6],      # burning (or freezing, or rotting) ground that stays
	"doom": [2.4, 0.35, 1.3],       # the whole room, but for the blue places
}
const NEAR := ["sweep", "breath"]    # only when you are close
const REACH := 118.0

var def: Dictionary = {}
var phase := 1
var col := Color(0.75, 0.45, 1.0)
var lord := false                    # an open-world lord (main.gd), not a dungeon's chief
var _mt := 0.8
var _last := ""
var _next := ""
var _tels: Array = []
var _drops: Array = []               # rain: [where, when it is painted, painted, fallen]
var _spots: Array = []               # pools about to form / the blue places of a doom
var _lanes: Array = []
var _lane_len := 300.0
var _vol := 0
var _tick := 0.0
var _spin := 0.0
var _pools: Array = []               # [where, radius, seconds left, tick]
var _roar_t := 0.0
var _aura: Polygon2D


const LordArt=preload("res://lord_art.gd")
const LordRig=preload("res://lord_rig.gd")
const Ordeal=preload("res://lord_trial.gd")
const MythArt=preload("res://myth_art.gd")
const MythRig=preload("res://myth_rig.gd")
var model: LordRig
var ordeal: Ordeal
var _stone:=1.0
var _ordinary:=0
var _challenge_due:=true
var _last_pos:=Vector2.ZERO
var _watch_dir:=Vector2.DOWN
var _rig_acc:=0.0

## after setup(): make this critter the boss that `d` describes
func crown(d: Dictionary) -> void:
	def = d
	K = K.duplicate()
	K["rank"] = "boss"
	K["atk"] = "boss"
	K["lunge"] = 0
	K.erase("combo")
	K.erase("keep")
	K.erase("blink")
	K["speed"] = float(d.get("speed", 62))
	K["walk"] = float(d.get("speed", 62)) * 0.45
	K["cd"] = float(d.get("cd", 1.25))
	affixes.erase("Summoner")
	boss = true
	elite = false
	_phase2 = true                               # (the plain boss's "enraged at half" is not used: phases are here)
	display_name = str(d.get("name", display_name))
	col = d.get("col", col)
	size_mul = float(d.get("size", 1.5))
	body_h *= size_mul
	radius = minf(34.0, radius * size_mul)
	hp_max = roundf(60.0 * (10.0 + 2.2 * (level - 1)) * (1.0 + 0.04 * level) * float(d.get("hp", 1.0)))
	hp = hp_max
	dmg = 16.0 * (1.0 + 0.06 * (level - 1)) * float(d.get("dmg", 1.0))
	if display_name in ["The Gloam Warden","Old Thornhide"]:
		# Preserve telegraphs. Raise pressure on a fresh run and on an overlevelled save.
		var oak:=display_name=="Old Thornhide"
		hp_max=roundf(hp_max*(1.28 if oak else 1.22))
		hp=hp_max
		dmg=maxf(dmg,(21. if oak else 17.)*(1.+.085*(level-1)))
		K.cd*=.88 if oak else .92
	# Armour fills five slots. Later lords punish missed dodges, without
	# shortening the wind-up, reducing the dodge window or bypassing armour.
	var danger:=clampf((level-10.)/50.,0.,1.)
	hp_max=roundf(hp_max*(1.+.38*danger))
	hp=hp_max
	dmg*=1.+1.85*danger
	K.cd*=1.-.19*danger
	modulate = d.get("tint", Color.WHITE)
	_aura = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a), sin(a) * 0.5) * radius * 2.4)
	_aura.polygon = pts
	_aura.color = Color(col.r, col.g, col.b, 0.22)
	_aura.z_index = -1
	add_child(_aura)
	move_child(_aura, 0)
	# The Widow owns her own stage, spider AI and ascent checks.
	if has_method("silk_guard"): return
	var design:Array=MythArt.MODELS[d.myth] if d.has("myth") else LordArt.design(display_name,kind)
	# Apply stone resistance before the phase limit so rounding cannot stall a threshold.
	_stone=K.get("armor",1.0)
	K.erase("armor")
	ordeal=Ordeal.new()
	add_child(ordeal)
	ordeal.setup(self,design)
	ordeal.global_position=Vector2.ZERO
	_spr.hide()
	modulate=Color.WHITE
	var beast:bool=design[0] in ["wolf","rat"]
	body_h=clampf(body_h,67 if beast else 88,88 if beast else 120)
	if design[0]=="giant": body_h=125
	if d.has("myth"): body_h=[155.,102.,138.][d.myth]
	_last_pos=global_position
	_build_model(design)

func _build_model(design: Array) -> void:
	model=MythRig.new() if def.has("myth") else LordRig.new()
	model.design=design
	add_child(model)
	var pixel:=body_h/(28.0 if model.beast else 37.0)
	model.scale=Vector2.ONE*pixel*76.0/128.0
	model.position.y=-pixel*16.35
	if model is MythRig:
		pixel=[4.5,3.8,3.55][def.myth]
		model.position.y=-pixel*16.35
		model.scale=Vector2.ONE*pixel*model.stage.get_camera_3d().size/192.

func _motion(dt:float) -> void:
	var delta_pos:=global_position-_last_pos
	_last_pos=global_position
	if is_instance_valid(hero) and hero.global_position.distance_squared_to(global_position)>1450*1450: return
	_rig_acc+=dt
	if _rig_acc<1.0/42.0 and state=="wander": return
	var beat:=_rig_acc
	_rig_acc=0
	var key:=0.0
	var travel:=minf(1,delta_pos.length()/maxf(.001,dt*60))
	if state=="tell" or state=="attack": _watch_dir=_dir
	elif state=="chase": _watch_dir=global_position.direction_to(_tpos())
	elif delta_pos.length()>.01: _watch_dir=delta_pos.normalized()
	if state=="tell":
		key=2*minf(1,_st/_mt)
		if ordeal.live: key=minf(1.64,_st*2.1)+.36*pow(_st/_mt,6)
	elif state=="attack": key=2+minf(1,_st/.09)+.77*minf(1,_st/float(K.act))
	elif state=="recover": key=3.77+1.23*minf(1,_st/.46)
	if ordeal.live and ordeal.key=="oath":
		key=minf(2,_st*1.16) if _st<1.75 else minf(4,2+(_st-1.75)*10)
	if _roar_t>0: key=1.8
	var down:=clampf(broken_t*4,0,1)
	if down>0: key=0
	var action:String=ordeal.key if ordeal.live else _move
	if action=="oath": action="sweep"
	model.position.x=_spr.offset.x
	model.modulate.a=0.57 if _over_grip else 1.0
	var lift:=_hop*128.0/(76*model.scale.y)
	if model is MythRig:
		lift=_hop/model.scale.y*192./model.stage.get_camera_3d().size
		model.beat_time=ordeal.elapsed if ordeal.live else -1.
		model.beat_period=ordeal.period()
		if ordeal.live and ordeal.key=="deadfall":
			_watch_dir=ordeal.axis
			model.beat_time=ordeal.elapsed*1.55/ordeal.impact()
		elif _move=="slam" and state=="attack": key=2.+smoothstep(.42,.99,_st/float(K.act))
		elif _move=="sweep" and state=="attack": key=2.+2.*minf(1.,_st/float(K.act))
	model.animate(beat,_watch_dir,travel,action,key,lift,down,_flash,1 if state=="tell" else 0)

func cap_blow(amount:float) -> float:
	if ordeal==null: return amount
	if _roar_t>0: return 0
	# Catch a lethal critical at the phase threshold, even on damage over time.
	var floor_hp:=ceilf(hp_max*(.66 if phase==1 else .33)) if phase<3 else 0.0
	var resist:=_stone if broken_t<=0 else 1.0
	var hit:=maxf(1,roundf(amount*resist*(.22 if ordeal.live else 1.0))) if amount>0 else 0.0
	return clampf(hit,0,maxf(0,hp-floor_hp))

func challenge_hit(opts:Dictionary) -> void:
	if ordeal!=null and ordeal.live and not opts.get("ally",false) and not opts.get("quiet",false):
		ordeal.strike()

func break_poise(amount:float) -> void:
	if ordeal!=null and (ordeal.live or _roar_t>0): return
	super.break_poise(amount)


func moves_now() -> Array:
	var out: Array = []
	var ms: Array = def.get("moves", [["slam", "sweep", "nova"]])
	for i in mini(phase, ms.size()):
		for m in ms[i]:
			if not (m in out):
				out.append(m)
	return out


func _opts() -> Dictionary:
	var o := _bolt_opts()
	if def.has("chill"):
		o["chill"] = float(def["chill"])
	return o


func _tell_time() -> float:
	return _mt


func _drop_tel() -> void:
	super._drop_tel()
	if is_instance_valid(ordeal): ordeal.cancel()
	for t in _tels:
		if t != null and is_instance_valid(t):
			t.queue_free()
	_tels.clear()


func _process(delta: float) -> void:
	super._process(delta)
	if dead:
		_pools.clear()
		return
	if model!=null:
		if ordeal.live:
			if state!="tell" or not is_instance_valid(hero) or combat.hp<=0 or hero.global_position.distance_to(global_position)>550:
				ordeal.cancel()
				_to_state("chase")
			elif freeze_t<=0: ordeal.step(delta)
		_motion(delta)
	_roar_t = maxf(0.0, _roar_t - delta)
	if _aura != null:
		_aura.color.a = 0.16 + 0.08 * sin(_t * 3.0) + (0.25 if _roar_t > 0.0 else 0.0)
	var k := 0
	while k < _pools.size():
		var p: Array = _pools[k]
		p[2] -= delta
		p[3] -= delta
		if p[3] <= 0.0:
			p[3] = 0.4
			combat.flames(p[0], float(p[1]) * 0.7, 4, col, 0.5)
			if hero != null and combat.in_ellipse(p[0], hero.global_position, float(p[1])):
				combat.hurt_hero(dmg * 0.35, p[0])
				if def.has("chill"):
					combat.shove_hero(Vector2.ZERO, float(def["chill"]))
		if p[2] <= 0.0:
			_pools.remove_at(k)
		else:
			k += 1


# ------------------------------------------------------------------------------------------------ moving, choosing
## a lord does not lose interest because you stepped back: it gives up only when you fall or truly leave
func calm() -> void:
	if not dead and hero != null and combat != null and combat.hp > 0.0 and state == "chase":
		var to_h: Vector2 = hero.global_position - position
		if to_h.length() < 950.0 and position.distance_to(home) < (1300.0 if lord else 2400.0):
			_chase(get_process_delta_time(), to_h, to_h.length())
			return
	super.calm()
	if not dead and def.size() > 0:                # left alone, it mends and forgets how far the fight had gone
		hp = hp_max
		phase = 1
		_challenge_due=true
		_ordinary=0
		spd_mul = 1.0
		K["cd"] = float(def.get("cd", 1.25))
		_pools.clear()
		_next = ""


func _chase(delta: float, to_h: Vector2, dist: float) -> void:
	var dir := to_h / maxf(dist, 0.01)
	_spr.flip_h = dir.x < 0.0
	if _roar_t > 0.0:
		return
	if _cd <= 0.0 and dist < 470.0:
		_begin_tell(to_h)
		return
	var keep: float = float(def.get("keep", 84.0))
	var want := dir.orthogonal() * _orbit * 0.45
	if dist > keep + 26.0:
		want = dir
	elif dist < keep - 40.0 and keep > 120.0:
		want = -dir
	if not _try_move(want * float(K["speed"]) * spd_mul * delta):
		_orbit = -_orbit


func _pick(dist: float) -> String:
	if _next != "":
		var n := _next
		_next = ""
		return n
	var bag: Array = moves_now()
	var ok: Array = []
	for m in bag:
		if m == _last and bag.size() > 1:
			continue
		if m in NEAR and dist > REACH + 40.0:
			continue
		if m == "doom" and (_moves % 5 != 4):      # the room-filler comes now and then, not twice running
			continue
		if m == "summon" and _alive_kin() >= 4:
			continue
		ok.append(m)
	if ok.is_empty():
		ok = ["slam"]
	_moves += 1
	return str(ok[randi() % ok.size()])


func _alive_kin() -> int:
	var n := 0
	for m in _summons:
		if is_instance_valid(m) and not m.dead:
			n += 1
	return n


func _free_spot(want: Vector2, back_to: Vector2) -> Vector2:
	var p := want
	var tries := 0
	while world != null and world.is_blocked(p) and tries < 8:
		p = p.lerp(back_to, 0.25)
		tries += 1
	return p


# ------------------------------------------------------------------------------------------------ the warning
func _begin_tell(to_h: Vector2) -> void:
	_dir = to_h.normalized() if to_h.length() > 1.0 else Vector2.DOWN
	_spr.flip_h = _dir.x < 0.0
	if ordeal!=null and (_challenge_due or _ordinary>=4) and to_h.length()<302 and foe==null:
		_challenge_due=false
		_ordinary=0
		_move="trial"
		K.act=.32
		K.rec=1.1
		_to_state("tell")
		_mt=ordeal.begin()
		return
	_ordinary+=1
	_move = _pick(to_h.length())
	_last = _move
	var M: Array = MOVES[_move]
	_mt = float(M[0]) * (1.0 - 0.1 * (phase - 1))
	K["act"] = float(M[1])
	K["rec"] = float(M[2]) / 0.75
	_to_state("tell")
	var c := position
	var at: Vector2 = _tpos()
	var head := c + Vector2(0, -body_h * 0.6)
	match _move:
		"slam":
			_leap_from = c
			var v := at - c
			if v.length() > 340.0:
				v = v.normalized() * 340.0
			_leap_to = _free_spot(c + v, c)
			_tel = combat.telegraph(_leap_to, 78.0 + 14.0 * size_mul, _mt)
		"sweep":
			_tel = combat.telegraph(c, REACH + 10.0, _mt, _dir, 200.0)
		"nova", "fan", "spiral":
			combat.bloom(head, 56.0, col, _mt)
			if _move == "spiral":
				combat.ring(c, 70.0, col, _mt, 4.0, 1.0)
		"charge":
			_lane_len = 60.0
			while _lane_len < 520.0 and not (world != null and world.is_blocked(c + _dir * (_lane_len + 24.0))):
				_lane_len += 20.0
			_tel = combat.telegraph_lane(c, _dir, _lane_len, 64.0 + 10.0 * size_mul, _mt)
		"rain":
			combat.bloom(head + Vector2(0, -30), 70.0, col, _mt)
			_drops.clear()
			var n := 4 + 2 * phase
			for i in n:
				var p := at if i % 2 == 0 else at + Vector2(randf_range(-170, 170), randf_range(-110, 110))
				_drops.append([p, 0.24 * i, false, false])
			K["act"] = 0.24 * n + 0.9
		"summon":
			combat.bloom(head, 64.0, Color(0.8, 0.4, 1.0), _mt)
			combat.ring(c, 90.0, Color(0.8, 0.4, 1.0), _mt, 4.0, 1.0)
		"blink":
			combat.bloom(head, 50.0, col, 0.3)
			combat.burst(c, col, 14, 20.0, true)
			var to := _free_spot(at + _dir * 84.0, at)
			if to.distance_to(at) < 40.0:
				to = _free_spot(at - _dir * 84.0, at)
			position = to
			_dir = (at - position).normalized() if at.distance_to(position) > 1.0 else _dir
			_spr.flip_h = _dir.x < 0.0
			combat.bloom(position + Vector2(0, -body_h * 0.5), 60.0, col, 0.35)
			_tel = combat.telegraph(position, REACH + 10.0, _mt, _dir, 200.0)
		"pull":
			combat.ring(c, 330.0, col, _mt, 5.0, 1.0)
			combat.bloom(head, 60.0, col, _mt)
		"breath":
			_tel = combat.telegraph(c, 250.0, _mt, _dir, 64.0)
			combat.bloom(head + _dir * 14.0, 40.0, col, _mt)
		"cross":
			_lanes.clear()
			var n2 := 4 if phase < 3 else 8
			var a0 := _dir.angle()
			for i in n2:
				var d := Vector2.from_angle(a0 + TAU * i / n2)
				_lanes.append(d)
				_tels.append(combat.telegraph_lane(c, d, 520.0, 54.0, _mt))
		"pools":
			_spots.clear()
			for i in 2 + phase:
				var p2 := at if i == 0 else at + Vector2(randf_range(-160, 160), randf_range(-100, 100))
				_spots.append(p2)
				_tels.append(combat.telegraph(p2, 62.0, _mt))
		"doom":
			_spots.clear()
			_tels.append(combat.telegraph(c, 620.0, _mt))
			for i in 2:
				var a := randf() * TAU
				var p3 := _free_spot(c + Vector2(cos(a), sin(a) * 0.7) * randf_range(120.0, 210.0), c)
				_spots.append(p3)
				_tels.append(combat.safe_spot(p3, 64.0, _mt + 0.3))
			combat.number(c + Vector2(0, -body_h - 30), str(def.get("doom", "THE DARK FALLS")) + " - stand in the light!", col.lightened(0.4), true)


# ------------------------------------------------------------------------------------------------ the strike
func _attack_start() -> void:
	if _move=="trial":
		if ordeal.live: ordeal.timeout()
		else: _to_state("recover")
		return
	_did_hit = false
	_tel = null
	_tels.clear()
	_vol = 0
	_tick = 0.0
	var c := position
	var at: Vector2 = _tpos()
	match _move:
		"sweep", "blink":
			combat.slash(c + Vector2(0, -40), _dir, 40.0, REACH + 10.0, 200.0, Color(col.r, col.g, col.b, 0.9), 0.3)
		"summon":
			_call_kin(2 if phase < 3 else 3)
		"pull":
			combat.ring(c, 320.0, col, 0.3, 8.0, 1.0)
			combat.shove_hero((c - at).normalized() * clampf(at.distance_to(c) - 84.0, 0.0, 380.0))
			_next = "sweep"
			_cd = 0.0
		"cross":
			for d in _lanes:
				combat.streaks(c + Vector2(0, -20), d, 500.0, col, 7)
				var rel := at - c
				var along := rel.dot(d)
				if along > 0.0 and along < 520.0 and absf(rel.dot(d.orthogonal())) < 36.0 and not _did_hit:
					_did_hit = true
					_hurt(dmg, c)
			combat.trauma = minf(1.0, combat.trauma + 0.3)
		"pools":
			for p in _spots:
				_pools.append([p, 62.0, 7.0, 0.0])
				combat.scorch(p, 62.0, 7.0)
				combat.explode(p, col, 44.0)
				if combat.in_ellipse(p, at, 62.0) and not _did_hit:
					_did_hit = true
					_hurt(dmg * 0.7, p)
		"doom":
			combat.screen_flash(Color(col.r, col.g, col.b, 0.55), 0.5)
			combat.ring(c, 600.0, col, 0.7, 16.0)
			combat.trauma = 1.0
			var safe := false
			for p in _spots:
				if combat.in_ellipse(p, at, 70.0):
					safe = true
			if not safe:
				_hurt(dmg * 2.2, c)


func _attack_step(delta: float) -> void:
	var act: float = K["act"]
	var at: Vector2 = _tpos()
	var head := position + Vector2(0, -body_h * 0.6)
	match _move:
		"slam":
			var u := clampf(_st / act, 0.0, 1.0)
			position = _leap_from.lerp(_leap_to, u * u * (3.0 - 2.0 * u))
			_hop = sin(u * PI) * 50.0
			if u >= 1.0 and not _did_hit:
				_did_hit = true
				var r := 78.0 + 14.0 * size_mul
				_shock(_leap_to, r, col)
				if combat.in_ellipse(_leap_to, at, r + 6.0):
					_hurt(dmg, _leap_to)
				if phase >= 2:                      # later, the landing throws bolts too
					for i in 8:
						var a := TAU * i / 8.0
						combat.bolt(_leap_to + Vector2(0, -30), Vector2(cos(a), sin(a)), 200.0, dmg * 0.45, false, col, _opts())
		"sweep", "blink":
			if def.get("myth",-1)==0 and _st<act*.38: return
			if not _did_hit and _in_arc(position, at, REACH + 12.0, 200.0):
				_did_hit = true
				_hurt(dmg, position)
		"charge":
			var spd := _lane_len / act
			var moved := _try_move(_dir * spd * delta)
			if not _did_hit and position.distance_to(at) < radius + 26.0:
				_did_hit = true
				_hurt(dmg * 1.2, position)
			if int(_st * 30.0) % 3 == 0:
				combat.burst(position, Color(0.6, 0.55, 0.5), 2, 10.0, true)
			if not moved and _st < act - 0.05:      # into the wall: dazed, and open
				_st = act
				_shock(position, 60.0, Color(0.9, 0.85, 0.7))
				if not _did_hit:
					break_poise(9999.0)
		"nova":
			var rings := 1 if phase < 3 else 2
			while _vol < rings and _st >= 0.3 * _vol:
				var n := 9 + 3 * phase
				for i in n:
					var a2 := TAU * i / n + _t + 0.5 * _vol
					combat.bolt(head, Vector2(cos(a2), sin(a2)), 205.0 + 30.0 * _vol, dmg * 0.5, false, col, _opts())
				_vol += 1
		"fan":
			var vols := 2 if phase == 1 else 3
			while _vol < vols and _st >= 0.05 + 0.34 * _vol:
				var aim := (at + Vector2(0, -24) - head).normalized()
				var n2 := 4 + phase
				for i in n2:
					var k2 := (float(i) - float(n2 - 1) * 0.5) * 0.19
					combat.bolt(head + aim * 10.0, aim.rotated(k2), 250.0, dmg * 0.55, false, col, _opts())
				_vol += 1
		"spiral":
			_tick -= delta
			if _tick <= 0.0:
				_tick = 0.11
				_spin += 0.31
				var arms := 2 if phase < 3 else 3
				for i in arms:
					var a3 := _spin + TAU * i / arms
					combat.bolt(head, Vector2(cos(a3), sin(a3)), 185.0, dmg * 0.4, false, col, _opts())
		"rain":
			for d in _drops:
				if not d[2] and _st >= float(d[1]):
					d[2] = true
					combat.telegraph(d[0], 58.0, 0.75)
				if not d[3] and _st >= float(d[1]) + 0.75:
					d[3] = true
					combat.pillar(d[0], 46.0, 320.0, col, 0.35)
					combat.explode(d[0] + Vector2(0, -8), col, 40.0)
					combat.trauma = minf(1.0, combat.trauma + 0.15)
					if combat.in_ellipse(d[0], at, 62.0):
						_hurt(dmg * 0.9, d[0])
		"breath":
			_tick -= delta
			if _tick <= 0.0:
				_tick = 0.22
				for i in 3:
					var d2 := _dir.rotated(randf_range(-0.5, 0.5))
					combat.flames(position + Vector2(d2.x, d2.y * 0.62) * randf_range(60.0, 220.0) + Vector2(0, -16), 26.0, 3, col, 0.4)
				if _in_arc(position, at, 256.0, 64.0):
					_hurt(dmg * 0.6, position)
					if def.has("chill"):
						combat.shove_hero(Vector2.ZERO, float(def["chill"]))


func _call_kin(n: int) -> void:
	var sm = world if world != null and world.has_method("summon") else host
	if sm == null or not sm.has_method("summon"):
		return
	_summons.append_array(sm.summon(global_position, n, maxi(1, level - 2)))
	combat.number(global_position + Vector2(0, -body_h - 24), "IT CALLS ITS KIN", Color(0.85, 0.5, 1.0), false)


# ------------------------------------------------------------------------------------------------ being hit, phases
func take_hit(amount: float, dir: Vector2, kb: float, stagger: bool, stop: float) -> bool:
	if _roar_t > 0.0 and not dead:               # roaring: nothing bites
		if combat != null:
			combat.sparks(global_position + Vector2(0, -body_h * 0.6), -dir, col, 5, 0.8)
		return false
	var died: bool = super.take_hit(amount, dir, kb, stagger, stop)
	if not died and not dead:
		var want := 1 if hp > hp_max * 0.66 else (2 if hp > hp_max * 0.33 else 3)
		if ordeal!=null: want=1 if hp>ceilf(hp_max*.66) else (2 if hp>ceilf(hp_max*.33) else 3)
		if want > phase:
			_enter_phase(want)
	return died


func _enter_phase(n: int) -> void:
	phase = n
	_challenge_due=true
	_roar_t = 1.3
	_drop_tel()
	_next = ""
	spd_mul *= 1.12
	K["cd"] = float(K["cd"]) * 0.78
	broken_t = 0.0
	_spr.rotation = 0.0
	_cd = 0.6
	_to_state("chase")
	if combat == null:
		return
	var cries: Array = def.get("cries", [])
	var line := str(cries[n - 2]) if cries.size() > n - 2 else ("%s rages!" % display_name)
	combat.number(global_position + Vector2(0, -body_h - 44), "PHASE %d" % n, col.lightened(0.35), true)
	combat.ring(global_position, 190.0, col, 0.6, 12.0)
	combat.ring(global_position, 120.0, Color(1, 1, 1, 0.8), 0.4, 6.0)
	combat.screen_flash(Color(col.r, col.g, col.b, 0.3), 0.35)
	combat.trauma = minf(1.0, combat.trauma + 0.6)
	if hero != null:
		var away: Vector2 = hero.global_position - global_position
		if away.length() < 200.0:
			combat.shove_hero(away.normalized() * 220.0)
	var say = world if world != null and world.get("main") != null else null
	var m = say.main if say != null else host
	if m != null and m.has_method("_say"):
		m._say(line)
	if def.get("kin", true):
		_call_kin(2)


func _die(dir: Vector2) -> void:
	_pools.clear()
	_drop_tel()
	if _aura != null:
		_aura.visible = false
	if model!=null:
		var tw:=create_tween().set_parallel(true)
		tw.tween_property(model.root3,"rotation:x",1.28,.53).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(model,"modulate:a",0.0,.78).set_delay(.47)
	super._die(dir)


# ================================================================================================= the roster
## name, the picture it wears (a monster kind), size, colours, how hard (hp, dmg: 1 = a fair fight at its level),
## moves by phase, what it shouts at phases two and three
const DUELS := {
	"morrow":{"name":"Morrow, the Regent's Knight","kind":"knight","size":1.45,"kin":false,
		"moves":[["charge","sweep"],["blink","cross"],["pull","slam"]],"col":Color("ff664a")},
	"regent":{"name":"Maelis, the Regent of Ash","kind":"lich","size":1.55,"kin":false,
		"moves":[["nova","rain"],["fan","spiral"],["doom","pools"]],"col":Color("ffa33a")}
}
const DEEP := {
	"The Silent Choir":{"name":"The Voiceless Cantor","kind":"knight","size":1.56,"col":Color("de8afa"),"hp":1.18,"dmg":1.0,
		"moves":[["sweep","fan","slam"],["pull","nova"],["cross","summon"]],
		"cries":["The choir sings through the cracks in his shield.","The fallen answer one last call."]},
	"The First Vigil":{"name":"Aurel, First Torch-bearer","kind":"knight","size":1.52,"col":Color("ffc552"),"hp":1.35,"dmg":1.1,
		"moves":[["charge","sweep","cross"],["blink","slam"],["rain","nova"]],
		"cries":["Aurel hears the bell. His guard breaks.","I can still reach her!"]},
	"Emberdeep": {"name": "The Gloam Warden", "kind": "warden", "size": 1.0, "col": Color(0.75, 0.45, 1.0), "hp": 0.8, "dmg": 0.8,
		"moves": [["slam", "sweep", "nova"], ["charge"], ["rain"]],
		"cries": ["The Warden lifts the stolen lantern: the hall goes dim.", "\"The hearth is MINE.\""]},
	"The Rat Warrens": {"name": "Mother Skrit, the Nest Queen", "kind": "ratking", "size": 1.9, "col": Color(0.7, 0.9, 0.35),
		"tint": Color(1.0, 0.95, 0.8), "hp": 1.2, "dmg": 1.0, "speed": 74,
		"moves": [["charge", "slam", "summon"], ["pools", "fan"], ["spiral"]],
		"cries": ["The walls squeal: the nest answers its mother.", "Mother Skrit shrieks, and the dark boils with rats."]},
	"Old Barrow": {"name": "The Barrow King", "kind": "skel", "size": 1.8, "col": Color(0.95, 0.85, 0.5), "tint": Color(1.0, 0.92, 0.7),
		"hp": 0.9, "dmg": 0.9, "moves": [["sweep", "fan", "summon"], ["slam"], ["cross"]],
		"cries": ["\"Kneel. You stand on my hill.\"", "The Barrow King's crown burns with grave-light."]},
	"The Drowned Bell": {"name": "The Bell-Drowned Abbot", "kind": "cultist", "size": 1.7, "col": Color(0.4, 0.8, 0.95),
		"tint": Color(0.8, 0.95, 1.0), "hp": 1.0, "dmg": 1.0, "keep": 170, "chill": 1.2,
		"moves": [["nova", "fan", "rain"], ["summon", "pools"], ["spiral"]],
		"cries": ["Under the water, the bell tolls once.", "The bell tolls and will not stop."]},
	"Sunken Chapel": {"name": "The Weeping Sister", "kind": "banshee", "size": 1.6, "col": Color(0.7, 0.85, 1.0), "hp": 0.95, "dmg": 1.0,
		"keep": 150, "chill": 1.5, "moves": [["nova", "blink", "fan"], ["pools"], ["spiral"]],
		"cries": ["She weeps, and the chapel floods with cold.", "\"Why did no one come?\""]},
	"Rotfen Hollow": {"name": "The Mire Tyrant", "kind": "ghoul", "size": 2.1, "col": Color(0.5, 0.9, 0.3), "tint": Color(0.85, 1.0, 0.8),
		"hp": 1.4, "dmg": 1.15, "moves": [["pull", "slam", "pools"], ["charge", "summon"], ["rain", "doom"]],
		"doom": "THE FEN RISES", "cries": ["The Tyrant drinks the bog and swells.", "The whole fen heaves."]},
	"Wreck Graveyard": {"name": "Captain Harrow, the Drowned", "kind": "cutthroat", "size": 1.7, "col": Color(0.3, 0.85, 0.8),
		"tint": Color(0.75, 1.0, 0.95), "hp": 1.0, "dmg": 1.05, "speed": 78,
		"moves": [["sweep", "charge", "fan"], ["summon", "blink"], ["cross"]],
		"cries": ["\"All hands!\" The dead crew climbs the rigging.", "\"I went down with her. So will you.\""]},
	"Saltgrave Sea Caves": {"name": "The Brine Widow", "kind": "spider", "size": 2.4, "col": Color(0.85, 0.9, 0.95), "hp": 1.365, "dmg": 1.2,
		"speed": 80, "chill": 1.8, "moves": [["fan", "slam", "summon"], ["pools", "charge"], ["rain"]],
		"cries": ["Egg-sacs split along the ceiling.", "The Widow drops her web across the whole cave."]},
	"The Sunken Forges": {"name": "Forgemaster Ulric, the Slag-Bound", "kind": "knight", "size": 1.8, "col": Color(1.0, 0.55, 0.15),
		"tint": Color(1.0, 0.85, 0.7), "hp": 1.15, "dmg": 1.1,
		"moves": [["sweep", "slam", "breath"], ["pools", "charge"], ["cross"]],
		"cries": ["Ulric opens the furnace doors.", "\"The forge wants one more blade. YOURS.\""]},
	"The Ice Caves": {"name": "Rimefang, the White Hunger", "kind": "werewolf", "size": 1.9, "col": Color(0.65, 0.9, 1.0),
		"tint": Color(0.8, 0.95, 1.1), "hp": 1.4, "dmg": 1.2, "speed": 92, "chill": 2.0,
		"moves": [["charge", "sweep", "breath"], ["blink", "summon"], ["rain", "doom"]],
		"doom": "WHITEOUT", "cries": ["Rimefang howls: the pack answers from the ice.", "The cave fills with driving snow."]},
	"Solace, the Buried City": {"name": "The Last Magistrate of Solace", "kind": "lich", "size": 1.7, "col": Color(1.0, 0.85, 0.45),
		"tint": Color(1.0, 0.92, 0.75), "hp": 1.45, "dmg": 1.2, "keep": 180,
		"moves": [["fan", "nova", "summon"], ["cross", "blink"], ["spiral", "doom"]],
		"doom": "THE SAND REMEMBERS", "cries": ["\"Order. ORDER in my city.\"", "The Magistrate reads the sentence: the sand comes down."]},
	"The Cinder Pits": {"name": "Cinderjaw", "kind": "gargoyle", "size": 2.0, "col": Color(1.0, 0.4, 0.15), "tint": Color(1.1, 0.8, 0.7),
		"hp": 1.1, "dmg": 1.1, "moves": [["slam", "breath", "rain"], ["pools"], ["spiral"]],
		"cries": ["Cinderjaw cracks: the fire inside shows.", "The pit erupts."]},
	"Hollow Oak Den": {"name": "Old Thornhide", "kind": "wolf", "size": 2.5, "col": Color(0.55, 0.9, 0.4), "tint": Color(0.85, 1.0, 0.8),
		"hp": 1.05, "dmg": 1.05, "speed": 96, "moves": [["charge", "sweep", "summon"], ["slam", "pull"], ["rain"]],
		"cries": ["Old Thornhide howls; the den howls back.", "Roots tear up through the floor."]},
	"Thornmaw Burrows": {"name": "Gnarl, the Root-Eater", "kind": "ratking", "size": 2.2, "col": Color(0.75, 0.6, 0.3),
		"tint": Color(0.9, 0.85, 0.7), "hp": 1.1, "dmg": 1.05, "moves": [["slam", "charge", "pools"], ["summon", "fan"], ["spiral"]],
		"cries": ["Gnarl gnaws through the roof-beams.", "The burrow starts to fall in."]},
	"The Catacombs": {"name": "The Bone Abbot", "kind": "lich", "size": 1.6, "col": Color(0.6, 1.0, 0.7), "hp": 1.15, "dmg": 1.1, "keep": 170,
		"moves": [["fan", "summon", "blink"], ["cross", "rain"], ["spiral"]],
		"cries": ["\"Rise, brothers. Matins.\"", "Every niche in the walls opens."]},
	"Gravewatch": {"name": "The Grave Warden", "kind": "knight", "size": 1.9, "col": Color(0.75, 0.8, 0.95), "tint": Color(0.8, 0.85, 1.0),
		"hp": 1.15, "dmg": 1.15, "moves": [["sweep", "charge", "slam"], ["nova", "pull"], ["cross"]],
		"cries": ["\"None pass the watch.\"", "The Warden plants his blade: the graves split."]},
	"Sorrowmere Crypts": {"name": "The Shroud Queen", "kind": "vampire", "size": 1.7, "col": Color(0.95, 0.25, 0.4), "hp": 1.5, "dmg": 1.25,
		"speed": 84, "moves": [["blink", "fan", "pull"], ["summon", "pools"], ["spiral", "doom"]],
		"doom": "THE LONG NIGHT", "cries": ["\"How warm you are.\"", "The Queen unfolds her shroud over the whole hall."]},
	"The Spiral Stair": {"name": "The Heart of the Gloam", "kind": "warden", "size": 1.25, "col": Color(0.6, 0.3, 1.0),
		"tint": Color(0.8, 0.7, 1.15), "hp": 1.7, "dmg": 1.3,
		"moves": [["slam", "sweep", "nova", "cross"], ["rain", "pull", "blink"], ["spiral", "doom"]],
		"doom": "THE SUN GOES OUT", "cries": ["The Heart beats once, and the stair shakes.", "\"There was never a sun. There is only me.\""]},
	"The Storm Eye": {"name": "The Storm-Eyed", "kind": "gargoyle", "size": 2.1, "col": Color(0.55, 0.75, 1.0), "tint": Color(0.8, 0.9, 1.15),
		"hp": 1.3, "dmg": 1.2, "moves": [["rain", "charge", "nova"], ["cross", "blink"], ["spiral", "doom"]],
		"doom": "THE EYE CLOSES", "cries": ["Lightning walks down the walls.", "The storm folds in on itself."]},
	"The Tide Temple": {"name": "The Tide Mother", "kind": "banshee", "size": 2.0, "col": Color(0.3, 0.9, 0.85), "tint": Color(0.75, 1.05, 1.05),
		"hp": 1.3, "dmg": 1.2, "keep": 160, "chill": 1.6, "moves": [["fan", "pull", "pools"], ["summon", "nova"], ["spiral", "doom"]],
		"doom": "HIGH TIDE", "cries": ["The temple floor runs with seawater.", "The Tide Mother sings the sea in."]},
}

## the lord of each land (region number), who keeps a lair in the open world
const LORDS := {
	1: {"name": "Grisk the Gnawer", "kind": "ratking", "size": 1.7, "col": Color(0.9, 0.7, 0.3), "hp": 0.75, "dmg": 0.85,
		"moves": [["charge", "slam"], ["summon"], ["fan"]], "cries": ["Grisk squeals for his litter.", "Grisk froths and bites at the air."]},
	2: {"name": "The Lantern-Eater", "kind": "shade", "size": 2.2, "col": Color(0.5, 0.35, 0.9), "hp": 0.95, "dmg": 1.0, "keep": 150,
		"moves": [["fan", "blink", "nova"], ["pull"], ["spiral"]], "cries": ["Your lantern gutters.", "\"Light. Give me the light.\""]},
	3: {"name": "Red Maud, the Wrecker Queen", "kind": "cutthroat", "size": 1.6, "col": Color(1.0, 0.35, 0.3), "hp": 1.0, "dmg": 1.05,
		"speed": 82, "moves": [["sweep", "charge", "fan"], ["blink", "summon"], ["cross"]],
		"cries": ["\"Lads! A rich one!\"", "Red Maud lights the false beacon."]},
	4: {"name": "Old Frostmaw", "kind": "werewolf", "size": 1.9, "col": Color(0.7, 0.9, 1.0), "tint": Color(0.85, 0.95, 1.1), "hp": 1.05,
		"dmg": 1.1, "speed": 94, "chill": 1.6, "moves": [["charge", "sweep", "breath"], ["summon", "slam"], ["rain"]],
		"cries": ["Frostmaw howls down the peak.", "The snow itself comes for you."]},
	5: {"name": "The Glass Stalker", "kind": "assassin", "size": 1.6, "col": Color(1.0, 0.8, 0.45), "hp": 1.0, "dmg": 1.15, "speed": 96,
		"moves": [["blink", "sweep", "fan"], ["charge", "pools"], ["cross"]],
		"cries": ["The Stalker splits into heat-shimmer.", "Glass sings under your feet."]},
	6: {"name": "Greymaw, the Pack-Father", "kind": "wolf", "size": 2.6, "col": Color(0.5, 0.95, 0.45), "tint": Color(0.85, 1.0, 0.8), "hp": 1.1,
		"dmg": 1.1, "speed": 98, "moves": [["charge", "slam", "summon"], ["pull", "sweep"], ["rain"]],
		"cries": ["The thorns lean in to watch.", "The forest closes its hand."]},
	7: {"name": "Sir Aldous the Unresting", "kind": "knight", "size": 1.8, "col": Color(0.85, 0.85, 1.0), "hp": 1.2, "dmg": 1.2,
		"moves": [["sweep", "charge", "slam"], ["nova", "cross"], ["pull", "rain"]],
		"cries": ["\"For a king who has forgotten me.\"", "Sir Aldous lets his shield fall and takes the sword in both hands."]},
	8: {"name": "The Maw-Born", "kind": "warden", "size": 1.1, "col": Color(0.9, 0.3, 0.7), "tint": Color(1.1, 0.75, 0.95), "hp": 1.4,
		"dmg": 1.25, "moves": [["slam", "nova", "pull"], ["rain", "cross"], ["spiral", "doom"]],
		"doom": "THE MAW OPENS", "cries": ["The ground under it is not ground.", "It opens. All of it."]},
	9: {"name": "The Gale Sovereign", "kind": "gargoyle", "size": 2.0, "col": Color(0.7, 0.85, 1.0), "tint": Color(0.85, 0.95, 1.15), "hp": 1.25,
		"dmg": 1.2, "moves": [["charge", "rain", "nova"], ["blink", "cross"], ["spiral"]],
		"cries": ["The wind turns against you.", "The Sovereign takes the sky."]},
	10: {"name": "The Pearl Leech", "kind": "vampire", "size": 1.8, "col": Color(0.9, 0.95, 1.0), "tint": Color(0.9, 1.0, 1.05), "hp": 1.25,
		"dmg": 1.2, "speed": 84, "moves": [["blink", "fan", "pull"], ["pools", "summon"], ["spiral"]],
		"cries": ["It drinks, and its pearls glow.", "\"So much light in you.\""]},
}

## for a dungeon or crypt with no named lord of its own: one made from its kind and land
static func for_place(place: String, crypt: bool, region: int, seed_n: int) -> Dictionary:
	if DEEP.has(place):
		return DEEP[place]
	var names: Array = ["the Bone Abbot", "the Grave Warden", "the Shroud Queen", "the Last Bellringer", "the Pale Prior"] if crypt \
		else ["the Pit Lord", "the Hollow Chieftain", "the Rust King", "the Deep Warden", "the Mire Tyrant"]
	var nm := str(names[seed_n % names.size()])
	return {"name": nm.substr(0, 1).to_upper() + nm.substr(1), "kind": "lich" if crypt else ("knight" if region > 2 else "ratking"),
		"size": 1.7, "col": Color(0.7, 0.95, 0.75) if crypt else Color(1.0, 0.55, 0.3), "hp": 1.0, "dmg": 1.0,
		"moves": [["sweep", "slam", "fan"], ["summon", "charge"], ["cross"]]}
