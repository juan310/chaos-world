extends Node2D
## Claude, 2026-12-10: an ember cask. It stands in dungeon rooms and in the Ember Pit. Strike it (a blow, a bolt,
## any blast) and its fuse burns for half a second - the ground shows how far it will reach - then it bursts:
## half the life of every plain foe in reach, less for elites and lords, and a fifth of the hero's if they stay.
## One cask sets off the next. A dash clears it.
##   combat.props holds every cask; combat.hit_arc and combat.explode find them there.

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
var _fuse := 0.0
var _t := 0.0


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
func hit(_dir: Vector2, _opts: Dictionary) -> void:
	light(FUSE)


func light(sec: float) -> void:
	if lit or dead:
		return
	lit = true
	_fuse = sec
	combat.telegraph(global_position, BLAST, sec)
	combat.sparks(global_position + Vector2(0, -body_h), Vector2.UP, Color(1.0, 0.7, 0.3), 8, 1.0)
	combat.sfx("warn", 1.7)


func _process(delta: float) -> void:
	_t += delta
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


func _draw() -> void:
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
