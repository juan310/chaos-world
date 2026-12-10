extends Node
## Claude, 2026-12-10: the sky over the Ashen World changes. Every few minutes outdoors it is one of:
##   clear   nothing
##   rain    foes see a quarter less far; a herb patch gives one herb more
##   ash     ash falls: Ember comes back by itself
##   fog     foes see barely half as far
##   storm   rain, and lightning: a circle on the ground, a second later the bolt - it harms whatever stands in it,
##           foe or hero, and lights ember casks. None falls over a town.
## Indoors and underground there is no weather (the time still passes). The clock line names it (main.gd).
## Drawn on its own layer, under the HUD: streaks, flakes, drifting bands, a tint. play.gd owns it (play.weather).

const KINDS := ["clear", "rain", "ash", "fog", "storm"]
const ODDS := [46, 20, 14, 10, 10]
const WORDS := {"clear": "", "rain": "rain", "ash": "ashfall", "fog": "fog", "storm": "storm"}
const TINT := {"clear": Color(0, 0, 0, 0), "rain": Color(0.10, 0.14, 0.24, 0.20), "ash": Color(0.30, 0.24, 0.20, 0.14),
	"fog": Color(0.62, 0.64, 0.68, 0.26), "storm": Color(0.05, 0.07, 0.16, 0.34)}
const SIGHT := {"clear": 1.0, "rain": 0.75, "ash": 1.0, "fog": 0.55, "storm": 0.75}
const BOLT_R := 62.0
const TOWN_KINDS := ["town", "city", "port", "village", "start", "homestead", "castle", "keep", "camp"]

var play
var combat
var hero
var main
var kind := "clear"
var power := 0.0                       # 0..1: it comes in and goes out slowly
var left := 100.0                      # seconds of this weather still to come
var _next := ""                        # what it turns to once this has faded out
var _bolt_t := 6.0
var _strikes: Array = []               # [where, seconds until it lands]
var _sky: Control
var _layer: CanvasLayer
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _film := false


func setup(p) -> void:
	play = p
	combat = p.combat
	hero = p.hero
	main = p.get("main")
	_rng.randomize()
	_layer = CanvasLayer.new()
	_layer.layer = 2
	add_child(_layer)
	_sky = SkyDraw.new()
	_sky.w = self
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_sky)


func word() -> String:
	return WORDS[kind] if power > 0.3 else ""


func outdoors() -> bool:
	return main == null or not main.indoors()


## no lightning over a town's roofs: within 16 tiles of a settlement's heart the bolts hold off
func in_town() -> bool:
	if play.get("_places") == null or play.get("T") == null:
		return false
	var reach: float = 16.0 * float(play.get("T"))
	for p in play._places:
		if p[1] in TOWN_KINDS and (p[2] as Vector2).distance_to(hero.global_position) < reach:
			return true
	return false


## the weather, at once (the film, the tests)
func set_now(k: String, sec := 240.0) -> void:
	kind = k
	power = 1.0
	left = sec
	_next = ""
	_bolt_t = 1.0


func _pick() -> String:
	var roll := _rng.randi() % 100
	for i in KINDS.size():
		roll -= ODDS[i]
		if roll < 0:
			return KINDS[i]
	return "clear"


func _process(delta: float) -> void:
	if combat == null:
		return
	_t += delta
	if not _film:
		left -= delta
		if left <= 0.0 and _next == "":
			_next = _pick()
			if _next == kind:
				left = _rng.randf_range(120.0, 240.0)
				_next = ""
	if _next != "":                                  # fade out, change, fade in
		power = maxf(0.0, power - delta / 6.0)
		if power <= 0.0:
			kind = _next
			_next = ""
			left = _rng.randf_range(150.0, 300.0)
			_bolt_t = 6.0
	elif kind != "clear":
		power = minf(1.0, power + delta / 6.0)
	var out := outdoors()
	_sky.visible = out and kind != "clear" and power > 0.0
	combat.sight_mul = lerpf(1.0, float(SIGHT[kind]), power) if out else 1.0
	if out and kind == "ash" and power > 0.5 and combat.hp > 0.0:
		combat.ember = minf(100.0, combat.ember + 1.5 * delta)
	if out and kind == "storm" and power > 0.6 and hero != null and combat.hp > 0.0 and not play.menu_open() and not in_town():
		_bolt_t -= delta
		if _bolt_t <= 0.0:
			_bolt_t = _rng.randf_range(4.5, 8.5)
			_call_bolt()
	for s in _strikes.duplicate():
		s[1] -= delta
		if s[1] <= 0.0:
			_strikes.erase(s)
			if out:
				_land(s[0])
	if _sky.visible:
		_sky.queue_redraw()


## where the next bolt falls: on a foe in the fight as often as not, else somewhere near the hero (never right on)
func _call_bolt() -> void:
	var at: Vector2 = hero.global_position + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(70.0, 190.0)
	var foes: Array = []
	for e in combat.enemies:
		if is_instance_valid(e) and not e.dead and e.global_position.distance_to(hero.global_position) < 380.0:
			foes.append(e)
	if not foes.is_empty() and _rng.randf() < 0.55:
		at = foes[_rng.randi() % foes.size()].global_position
	strike(at)


func strike(at: Vector2, sec := 1.0) -> void:
	combat.telegraph(at, BOLT_R, sec)
	_strikes.append([at, sec])


func _land(at: Vector2) -> void:
	var col := Color(0.8, 0.88, 1.0)
	combat.pillar(at, 22.0, 520.0, col, 0.28)
	combat.explode(at + Vector2(0, -10), col, BOLT_R * 0.8)
	combat.sfx("boom", 0.5, 2.0)
	combat.screen_flash(Color(0.85, 0.9, 1.0, 0.35), 0.25)
	combat.trauma = minf(1.0, combat.trauma + 0.3)
	for e in combat.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or not combat.in_ellipse(at, e.global_position, BOLT_R + e.radius):
			continue
		var share := 0.05 if e.boss else (0.12 if (e.elite or e.has_meta("chief")) else 0.3)
		combat.dot(e, maxf(3.0, roundf(e.hp_max * share)), col)
		if is_instance_valid(e) and not e.dead and e.has_method("afflict"):
			e.afflict("stun", 1.5)
	if hero != null and combat.in_ellipse(at, hero.global_position, BOLT_R):
		combat.hurt_hero(roundf(combat.hp_max * 0.15), at)


class SkyDraw extends Control:
	var w

	func _draw() -> void:
		var k: String = w.kind
		var p: float = w.power
		var sz := size
		var tint: Color = TINT[k]
		draw_rect(Rect2(Vector2.ZERO, sz), Color(tint.r, tint.g, tint.b, tint.a * p))
		var t: float = w._t
		if k == "rain" or k == "storm":
			var n := int((340.0 if k == "storm" else 220.0) * p)
			var slant := Vector2(-0.28, 1.0).normalized()
			var col := Color(0.74, 0.82, 0.97, 0.5)
			for i in n:
				var sx := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
				var sp := 900.0 + 500.0 * fposmod(sin(i * 78.233) * 12543.21, 1.0)
				var y := fposmod(t * sp + sx * 3000.0 + i * 37.0, sz.y + 80.0) - 40.0
				var x := fposmod(sx * (sz.x + 300.0) - y * 0.28, sz.x + 300.0) - 20.0
				var a := Vector2(x, y)
				draw_line(a, a + slant * (22.0 + 14.0 * fposmod(i * 0.37, 1.0)), col, 1.5)
		elif k == "ash":
			var n2 := int(170.0 * p)
			for i in n2:
				var sx2 := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
				var sp2 := 26.0 + 30.0 * fposmod(sin(i * 78.233) * 12543.21, 1.0)
				var sy2 := fposmod(sin(i * 39.3468) * 24634.6345, 1.0)
				var y2 := fposmod(t * sp2 + sy2 * (sz.y + 20.0), sz.y + 20.0) - 10.0
				var x2 := fposmod(sx2 * sz.x + sin(t * 0.8 + i) * 24.0 - t * 9.0, sz.x)
				var grey := 0.55 + 0.35 * fposmod(i * 0.61, 1.0)
				var r := 2.0 + 2.2 * fposmod(i * 0.23, 1.0)
				draw_rect(Rect2(Vector2(x2, y2), Vector2(r, r)), Color(grey, grey * 0.95, grey * 0.9, 0.85))
				if i % 9 == 0:                            # now and then one still glows
					draw_rect(Rect2(Vector2(x2, y2), Vector2(r, r)), Color(1.0, 0.55, 0.2, 0.8))
		elif k == "fog":
			for i in 7:
				var by := sz.y * (0.08 + 0.14 * i) + sin(t * 0.21 + i * 1.7) * 26.0
				var bx := fposmod(t * (10.0 + 4.0 * i) + i * 311.0, sz.x + 700.0) - 700.0
				for j in 2:
					var o := Vector2(bx + j * (sz.x * 0.5 + 350.0), by)
					for ring in 3:                           # three sizes, one in the other: a soft edge
						var m := 1.0 - 0.27 * ring
						var pts := PackedVector2Array()
						for q in 21:
							var ang := TAU * q / 20.0
							pts.append(o + Vector2(cos(ang) * 380.0 * m, sin(ang) * (40.0 + 12.0 * (i % 3)) * m))
						draw_colored_polygon(pts, Color(0.8, 0.82, 0.86, 0.055 * p))
