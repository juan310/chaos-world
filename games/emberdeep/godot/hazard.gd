extends Node2D
## Claude, 2026-12-10: an ember cask. It stands in dungeon rooms and in the Ember Pit. Strike it (a blow, a bolt,
## any blast) and its fuse burns for half a second - the ground shows how far it will reach - then it bursts:
## half the life of every plain foe in reach, less for elites and lords, and a fifth of the hero's if they stay.
## One cask sets off the next. A dash clears it.
##   combat.props holds every cask; combat.hit_arc and combat.explode find them there.
##
## Two more things stand in dungeon rooms (`kind`):
##   * a BRAZIER: strike it and it tips over the way the blow went, spilling a lane of coals that burns five seconds.
##     Foes in the lane lose 7% of their life a second (elites and lords less), the hero 6% - so knock it toward them
##   * a GLOAM SHARD: strike it and it rings: every foe near is stunned (2.5 s; elites half; lords only falter), and
##     the hero's Ember rises by 25. It goes dull, and rings again after 18 seconds

const BLAST := 84.0
const FUSE := 0.55

var combat
var radius := 15.0
var body_h := 30.0
var lit := false
var dead := false
var shape: CollisionShape2D            # what stops feet (dungeon.gd adds it); gone when the cask is
var glow_in                            # the dungeon's list of lights, and this cask's own in it: it shows in the dark
var glow_l
var kind := "cask"                     # "cask", "brazier", "shard", "lever"
var on_pull: Callable                  # lever: what the dungeon does when it is thrown
var _fuse := 0.0
var _t := 0.0
var _burn := 0.0                       # brazier: seconds its spilled coals still burn
var _dir := Vector2.RIGHT              # ... and the way they spilled
var _tick := 0.0
var _regrow := 0.0                     # shard: seconds until it rings again

const LANE := 170.0                    # the coals' reach
const LANE_W := 30.0                   # ... and half their width
const BURN := 5.0
const CHIME_R := 130.0
const REGROW := 18.0
const LEVER_RESET := 14.0              # lever: seconds before it can be thrown again


func _ready() -> void:
	_t = fposmod(position.x * 0.013 + position.y * 0.007, 6.0)
	if combat != null and not combat.props.has(self):
		combat.props.append(self)


func _exit_tree() -> void:
	if combat != null:
		combat.props.erase(self)
	_dim()
	if shape != null and is_instance_valid(shape):
		shape.queue_free()
		shape = null


func _dim() -> void:
	if glow_in != null and glow_l != null:
		(glow_in as Array).erase(glow_l)
		glow_l = null


## a blow reached it
func hit(dir: Vector2, _opts: Dictionary) -> void:
	if kind == "brazier":
		tip(dir)
	elif kind == "shard":
		chime()
	elif kind == "lever":
		pull()
	else:
		light(FUSE)


## Claude, 2026-12-10: the lever is thrown: the dungeon slams this room's traps (dungeon.lever_pulled)
func pull() -> void:
	if lit or dead:
		return
	lit = true
	_regrow = LEVER_RESET
	combat.sfx("parry", 0.55)
	combat.sparks(global_position + Vector2(0, -14), Vector2.UP, Color(1.0, 0.8, 0.45), 6, 0.8)
	if glow_l != null:
		glow_l[3] = 0.15
	if on_pull.is_valid():
		on_pull.call()
	queue_redraw()


## the brazier goes over: a lane of coals the way the blow went
func tip(dir: Vector2) -> void:
	if lit or dead:
		return
	lit = true
	_dir = dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT.rotated(randf() * TAU)
	_burn = BURN
	_tick = 0.0
	var col := Color(1.0, 0.55, 0.2)
	combat.sfx("boom", 1.4, -5.0)
	combat.sparks(global_position + Vector2(0, -body_h), _dir, Color(1.0, 0.75, 0.3), 14, 1.2)
	combat.telegraph_lane(global_position + _dir * 8.0, _dir, LANE, LANE_W * 2.0, 0.25)
	combat.trauma = minf(1.0, combat.trauma + 0.15)
	for i in 5:
		combat.scorch(global_position + _dir * (24.0 + i * 34.0), 22.0, BURN + 2.0)
	if glow_l != null:                               # its light lies along the floor now
		glow_l[0] = glow_l[0] + _dir * LANE * 0.5 + Vector2(0, 14)
	queue_redraw()


## how far a point is from the lane of coals (inf if beyond its ends)
func _off_lane(p: Vector2) -> float:
	var rel := p - global_position
	var along := rel.dot(_dir)
	if along < -10.0 or along > LANE + 10.0:
		return INF
	return absf(rel.dot(_dir.orthogonal()))


func _burning(delta: float) -> void:
	_burn -= delta
	_tick -= delta
	var col := Color(1.0, 0.55, 0.2)
	if randf() < delta * 14.0:
		combat.flames(global_position + _dir * randf_range(14.0, LANE) + _dir.orthogonal() * randf_range(-12.0, 12.0), 14.0, 2, col, 0.5)
	if _tick <= 0.0:
		_tick = 0.5
		for e in combat.enemies.duplicate():
			if not is_instance_valid(e) or e.dead or _off_lane(e.global_position) > LANE_W + e.radius:
				continue
			var share := 0.008 if e.boss else (0.018 if (e.elite or e.has_meta("chief")) else 0.035)
			combat.dot(e, maxf(2.0, roundf(e.hp_max * share)), col)
		var h = combat.hero
		if h != null and _off_lane(h.global_position) < LANE_W:
			combat.hurt_hero(roundf(combat.hp_max * 0.03), global_position)
	if _burn <= 0.0:
		if glow_in != null and glow_l != null:
			glow_l[3] = 0.25                           # embers only
		queue_redraw()


## the shard rings: foes near are stunned, the hero's Ember rises
func chime() -> void:
	if lit or dead:
		return
	lit = true
	_regrow = REGROW
	var at := global_position
	var col := Color(0.7, 0.5, 1.0)
	combat.ring(at + Vector2(0, -10), CHIME_R, col, 0.5, 8.0)
	combat.ring(at + Vector2(0, -10), CHIME_R * 0.6, Color(0.9, 0.8, 1.0), 0.35, 4.0)
	combat.bloom(at + Vector2(0, -24), 70.0, col, 0.4)
	combat.sfx("parry", 1.7)
	combat.sfx("gong", 2.0, -6.0)
	combat.trauma = minf(1.0, combat.trauma + 0.15)
	for e in combat.enemies.duplicate():
		if is_instance_valid(e) and not e.dead and combat.in_ellipse(at, e.global_position, CHIME_R + e.radius) and e.has_method("afflict"):
			e.afflict("stun", 2.5)
	combat.ember = minf(100.0, combat.ember + 25.0)
	if combat.hero != null:
		combat.number(combat.hero.global_position + Vector2(0, -70), "+25 Ember", Color(1.0, 0.7, 0.45), false)
	if glow_l != null:
		glow_l[3] = 0.2
	queue_redraw()


func light(sec: float) -> void:
	if lit or dead or kind == "lever":               # (a lever wants a hand or a blade, not a blast)
		return
	if kind == "brazier":                            # a blast knocks it over, any way
		tip(Vector2.ZERO)
		return
	if kind == "shard":
		chime()
		return
	lit = true
	_fuse = sec
	combat.telegraph(global_position, BLAST, sec)
	combat.sparks(global_position + Vector2(0, -body_h), Vector2.UP, Color(1.0, 0.7, 0.3), 8, 1.0)
	combat.sfx("warn", 1.7)


func _process(delta: float) -> void:
	_t += delta
	if kind == "brazier":
		if lit and _burn > 0.0:
			_burning(delta)
		queue_redraw()
		return
	if kind == "shard":
		if lit:
			_regrow -= delta
			if _regrow <= 0.0:
				lit = false
				if glow_l != null:
					glow_l[3] = 0.8
				combat.sparks(global_position + Vector2(0, -body_h), Vector2.UP, Color(0.8, 0.6, 1.0), 6, 0.8)
		queue_redraw()
		return
	if kind == "lever":
		if lit:
			_regrow -= delta
			if _regrow <= 0.0:                          # it swings back, ready again
				lit = false
				if glow_l != null:
					glow_l[3] = 0.5
				combat.sfx("menu", 0.7, -6.0)
		queue_redraw()
		return
	if lit and not dead:
		_fuse -= delta
		if _fuse <= 0.0:
			_blow()
			return
	queue_redraw()


func _blow() -> void:
	dead = true
	combat.props.erase(self)
	_dim()
	var at := global_position
	var col := Color(1.0, 0.55, 0.2)
	combat.explode(at + Vector2(0, -12), col, BLAST * 0.8)
	combat.flames(at, BLAST * 0.7, 9, col, 0.6)
	combat.scorch(at, BLAST * 0.6, 8.0)
	combat.trauma = minf(1.0, combat.trauma + 0.4)
	for e in combat.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or not combat.in_ellipse(at, e.global_position, BLAST + e.radius):
			continue
		var share := 0.08 if e.boss else (0.22 if (e.elite or e.has_meta("chief")) else 0.5)
		combat.dot(e, maxf(4.0, roundf(e.hp_max * share)), col)
		if is_instance_valid(e) and not e.dead and e.has_method("afflict"):
			e.afflict("stun", 1.2)
	var h = combat.hero
	if h != null and combat.in_ellipse(at, h.global_position, BLAST):
		combat.hurt_hero(roundf(combat.hp_max * 0.22), at)
	queue_free()                                     # (combat.explode has lit the casks near it)


func _draw_brazier() -> void:
	var sh := PackedVector2Array()
	for i in 17:
		var a := TAU * i / 16.0
		sh.append(Vector2(cos(a) * 14.0, sin(a) * 5.5 + 1.0))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.35))
	var iron := Color(0.3, 0.28, 0.3)
	var dark := Color(0.14, 0.12, 0.14)
	if lit:                                          # on its side, the bowl empty, coals along the floor
		var d := _dir
		var side := d.orthogonal()
		draw_line(Vector2(-6, -2), Vector2(-6, -2) + d * 22.0, iron, 4.0)
		draw_circle(d * 24.0 + Vector2(0, -4), 9.0, dark)
		draw_arc(d * 24.0 + Vector2(0, -4), 9.0, 0.0, TAU, 16, iron, 2.0)
		var hot := clampf(_burn / BURN, 0.0, 1.0)
		for i in 9:
			var u := (i + 0.5) / 9.0
			var p := d * (20.0 + u * (LANE - 24.0)) + side * (sin(i * 2.4) * 12.0)
			var fl := 0.6 + 0.4 * sin(_t * 9.0 + i)
			draw_circle(p, 3.0 + (i % 3), Color(0.25 + 0.75 * hot * fl, 0.1 + 0.4 * hot * fl, 0.06, 0.9))
			if hot > 0.0:
				draw_circle(p, 9.0, Color(1.0, 0.5, 0.15, 0.16 * hot * fl))
		return
	draw_line(Vector2(-8, 0), Vector2(-3, -18), iron, 3.0)       # three legs
	draw_line(Vector2(8, 0), Vector2(3, -18), iron, 3.0)
	draw_line(Vector2(0, 2), Vector2(0, -18), iron, 3.0)
	var bowl := PackedVector2Array([Vector2(-12, -26), Vector2(-9, -17), Vector2(9, -17), Vector2(12, -26)])
	draw_colored_polygon(bowl, dark)
	draw_polyline(PackedVector2Array([bowl[0], bowl[1], bowl[2], bowl[3]]), iron, 2.0)
	var f := 0.7 + 0.3 * sin(_t * 8.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-9, -26), Vector2(-4, -36.0 - 5.0 * f), Vector2(0, -30), Vector2(4, -40.0 - 6.0 * f),
		Vector2(9, -26)]), Color(1.0, 0.55, 0.15, 0.95))
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -26), Vector2(0, -33.0 - 4.0 * f), Vector2(5, -26)]), Color(1.0, 0.9, 0.5, 0.95))
	draw_circle(Vector2(0, -30), 16.0 + 3.0 * f, Color(1.0, 0.55, 0.2, 0.14))


func _draw_shard() -> void:
	var sh := PackedVector2Array()
	for i in 17:
		var a := TAU * i / 16.0
		sh.append(Vector2(cos(a) * 13.0, sin(a) * 5.0 + 1.0))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.35))
	var k := 0.25 if lit else (0.75 + 0.25 * sin(_t * 2.6))
	var body := Color(0.35 + 0.3 * k, 0.22 + 0.2 * k, 0.6 + 0.35 * k)
	var edge := Color(0.85, 0.7, 1.0, 0.5 + 0.5 * k)
	for s in [[-7.0, -20.0, 5.0], [0.0, -34.0, 7.0], [7.0, -24.0, 5.0]]:
		var x: float = s[0]
		var top: float = s[1]
		var w: float = s[2]
		var poly := PackedVector2Array([Vector2(x - w, 0), Vector2(x - w * 0.6, top * 0.7), Vector2(x, top), Vector2(x + w * 0.6, top * 0.7),
			Vector2(x + w, 0)])
		draw_colored_polygon(poly, body)
		draw_polyline(poly, edge, 1.2)
		draw_line(Vector2(x, top), Vector2(x, 0), Color(1.0, 0.95, 1.0, 0.35 * k), 1.0)
	if not lit:
		draw_circle(Vector2(0, -18), 22.0 + 3.0 * k, Color(0.7, 0.45, 1.0, 0.13 * k))


## an iron lever in a floor plate: it leans left when ready (its knob glows), right while it winds back
func _draw_lever() -> void:
	var sh := PackedVector2Array()
	for i in 13:
		var a := TAU * i / 12.0
		sh.append(Vector2(cos(a) * 15.0, sin(a) * 5.0 + 1.0))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.35))
	draw_rect(Rect2(-13, -6, 26, 8), Color(0.16, 0.15, 0.17))
	draw_rect(Rect2(-13, -6, 26, 8), Color(0.42, 0.4, 0.42), false, 1.0)
	draw_rect(Rect2(-8, -4, 16, 3), Color(0.03, 0.03, 0.04))
	var lean := -0.62
	if lit:                                         # thrown: over to the right, creeping back as it winds
		lean = lerpf(0.62, -0.62, clampf(1.0 - _regrow / 1.2, 0.0, 1.0)) if _regrow < 1.2 else 0.62
	var tip_at := Vector2(0, -3) + Vector2(sin(lean), -cos(lean)) * 24.0
	draw_line(Vector2(0, -3), tip_at, Color(0.1, 0.09, 0.1), 5.0)
	draw_line(Vector2(0, -3), tip_at, Color(0.62, 0.6, 0.62), 2.5)
	var ready_c := Color(1.0, 0.72, 0.3)
	draw_circle(tip_at, 5.0, Color(0.1, 0.08, 0.08))
	draw_circle(tip_at, 3.8, Color(0.45, 0.42, 0.42) if lit else ready_c)
	if not lit:
		draw_circle(tip_at, 7.0 + 1.2 * sin(_t * 3.0), Color(1.0, 0.7, 0.3, 0.22))
	else:                                           # the wait, as a thin ring closing
		draw_arc(tip_at, 8.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - _regrow / LEVER_RESET), 20, Color(1.0, 0.8, 0.5, 0.6), 1.5)


func _draw() -> void:
	if kind == "lever":
		_draw_lever()
		return
	if kind == "brazier":
		_draw_brazier()
		return
	if kind == "shard":
		_draw_shard()
		return
	var glow := 0.55 + 0.25 * sin(_t * 2.4)
	var shake := Vector2.ZERO
	if lit:
		glow = 0.6 + 0.4 * sin(_t * 46.0)
		shake = Vector2(sin(_t * 71.0), 0.0) * 1.2
	draw_set_transform(shake, 0.0, Vector2.ONE)
	# a shadow, then the staves
	var sh := PackedVector2Array()
	for i in 17:
		var a := TAU * i / 16.0
		sh.append(Vector2(cos(a) * 15.0, sin(a) * 6.0 + 1.0))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.35))
	var wood := Color(0.34, 0.2, 0.13)
	var dark := Color(0.2, 0.11, 0.08)
	var body := PackedVector2Array([Vector2(-10, 0), Vector2(-13, -8), Vector2(-13, -20), Vector2(-10, -28),
		Vector2(10, -28), Vector2(13, -20), Vector2(13, -8), Vector2(10, 0)])
	draw_colored_polygon(body, wood)
	draw_polyline(PackedVector2Array([body[0], body[1], body[2], body[3], body[4], body[5], body[6], body[7], body[0]]), dark, 1.5)
	for x in [-6.0, 0.0, 6.0]:
		draw_line(Vector2(x, -27), Vector2(x * 1.15, -1), dark, 1.0)
	# the lid, and the ember under it showing through the cracks
	var lid := PackedVector2Array()
	for i in 13:
		var a := TAU * i / 12.0
		lid.append(Vector2(cos(a) * 10.0, -28.0 + sin(a) * 3.5))
	draw_colored_polygon(lid, Color(0.42, 0.26, 0.16))
	var ember := Color(1.0, 0.5 + 0.25 * glow, 0.15, 0.55 + 0.45 * glow)
	draw_line(Vector2(-13, -20), Vector2(13, -20), Color(0.5, 0.47, 0.44), 2.0)   # iron bands
	draw_line(Vector2(-13, -8), Vector2(13, -8), Color(0.5, 0.47, 0.44), 2.0)
	draw_line(Vector2(-5, -17), Vector2(-2, -11), ember, 2.0)                    # glowing cracks
	draw_line(Vector2(-2, -11), Vector2(-4, -5), ember, 2.0)
	draw_line(Vector2(5, -18), Vector2(7, -12), ember, 2.0)
	draw_circle(Vector2(0, -28.5), 2.6, ember)
	draw_circle(Vector2(0, -28.5), 6.0 + 3.0 * glow, Color(1.0, 0.55, 0.2, 0.16 * glow))
	if lit:
		draw_circle(Vector2(0, -14), 20.0, Color(1.0, 0.6, 0.2, 0.22 * glow))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
