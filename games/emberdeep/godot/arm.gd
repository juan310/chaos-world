extends Node2D
## Claude, 2026-12-11: an arm and a hand for the hero (Sir: "there's no hand movement, it's dull").
## Until now only the blade moved: it floated through its swing with nothing holding it. This draws one arm - a sleeve,
## a bracer and a fist - from a shoulder on the body to wherever the hand is wanted, with two-bone IK (the elbow bends
## down and out, the way a real sword arm does), so the hand visibly travels the whole arc: drawn back in the wind-up,
## thrown through the strike, carried on past the mark. When the reach is more than the arm has, the shoulder gives
## (a shrug toward the blow) before the arm stretches. hero.gd owns two of these (the sword hand and the free hand) and
## poses them every frame, after the blade, in hero space (the same space the blade is posed in).
## Why this and not frame-by-frame art: the hero's painted body is one still picture per view, so an arm painted into it
## cannot swing; a drawn arm can follow a blade that sweeps any angle (see: Spine's "holding a two-handed weapon" - the
## weapon is its own bone and the arm IK reaches for the grip; Godot's SkeletonModification2DTwoBoneIK is the same idea).

const OUT := Color(0.06, 0.05, 0.09)

var sleeve := Color(0.10, 0.38, 0.33)
var sleeve_hi := Color(0.20, 0.55, 0.47)
# Codex, 2026-12-11. Pixel gloves and cuff share the tunic palette.
const Parts := preload("res://hero_parts.gd")
var open := false
var mirror := false
var l1 := 6.5                           # shoulder to elbow
var l2 := 6.5                           # elbow to wrist

var shown := true
var shoulder := Vector2.ZERO            # where it ends up this frame (hero space)
var elbow := Vector2.ZERO
var hand := Vector2.ZERO
var _bend := 1.0                        # +1 / -1: which way the elbow points (kept until the other is clearly better)


## Reach from a shoulder `sh` for a hand `to`; `out` is the way (-1 / +1) the elbow likes to point sideways.
func reach(sh: Vector2, to: Vector2, out: float) -> void:
	var reach_max := l1 + l2
	var d := sh.distance_to(to)
	var s := sh
	var k1 := l1
	var k2 := l2
	if d > reach_max * 0.88:                                  # too far: the shoulder gives toward the hand first...
		var give := minf(d - reach_max * 0.88, 5.0) * 0.6
		s = sh + (to - sh) / maxf(d, 0.001) * give
		d = s.distance_to(to)
	if d > reach_max:                                         # ...then the arm itself stretches a little
		var st := d / reach_max
		k1 = l1 * st
		k2 = l2 * st
		# At full reach the bones are collinear. Using the old reach here
		# would put a spurious bend in even the longest straight thrust.
	d = maxf(d, 0.5)
	var u := (to - s) / maxf(s.distance_to(to), 0.001)
	var a := (k1 * k1 - k2 * k2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(k1 * k1 - a * a, 0.0))
	var perp := Vector2(-u.y, u.x)
	var e1 := s + u * a + perp * h
	var e2 := s + u * a - perp * h
	var sc1 := e1.y + 0.5 * out * e1.x                        # "down and out" is the better elbow
	var sc2 := e2.y + 0.5 * out * e2.x
	if _bend > 0.0 and sc2 > sc1 + 1.5:
		_bend = -1.0
	elif _bend < 0.0 and sc1 > sc2 + 1.5:
		_bend = 1.0
	shoulder = sh
	hand = to
	var choice := e1 if _bend > 0.0 else e2
	# Project the elbow under the shoulder for foreshortened poses.
	# Fade the bend near the flip plane instead of popping between poles.
	elbow = (s + to) * 0.5 + (choice - (s + to) * 0.5) * smoothstep(0.0, 5.0, absf(sc1 - sc2))
	mirror = out < 0.0
	queue_redraw()


# Codex, 2026-12-11. Stamp on integer pixels along the bones. The dark
# silhouette is a single pass so the elbow never gets a black seam.
func _band(a: Vector2, b: Vector2, radius: int, col: Color) -> void:
	var delta := (b - a).abs()
	var n := maxi(1, ceili(maxf(delta.x, delta.y)))
	for i in n + 1:
		var at := a.lerp(b, float(i) / n).round()
		draw_rect(Rect2(at - Vector2.ONE * radius, Vector2.ONE * (2 * radius + 1)), col)


func _draw() -> void:
	if not shown:
		return
	var s := shoulder.round()
	var e := elbow.round()
	var h := hand.round()
	_band(s, e, 3, OUT)
	_band(e, h, 2, OUT)
	_band(s, e, 2, sleeve)
	_band(s + Vector2(-1,-2), e + Vector2(0,-2), 0, sleeve_hi)
	_band(s + Vector2(0,2), e + Vector2(0,2), 0, Color("0d3936"))
	# Codex, 2026-12-11. A continuous slate wrap, with only one warm
	# leather silhouette at the end. A second gold stamp read as a fist.
	_band(e, h, 1, Color("26343e"))
	_band(e + Vector2.UP, h + Vector2.UP, 0, Color("506672"))
	draw_set_transform(h, 0, Vector2(-1 if mirror else 1, 1))
	draw_texture(Parts.pixel(Parts.OPEN if open else Parts.MITT), Vector2(-3 if mirror else -2, -2))
