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
var bracer := Color(0.55, 0.32, 0.17)
var glove := Color(0.93, 0.76, 0.62)
var l1 := 6.5                           # shoulder to elbow
var l2 := 6.5                           # elbow to wrist
var width := 4.0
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
		d = reach_max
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
	shoulder = s
	hand = to
	elbow = e1 if _bend > 0.0 else e2
	queue_redraw()


func _draw() -> void:
	if not shown:
		return
	var s := shoulder.round()
	var e := elbow.round()
	var h := hand.round()
	var w := width
	draw_line(s, e, OUT, w + 2.0)                              # the outline first (as the painted body has one)
	draw_line(e, h, OUT, w + 1.0)
	draw_circle(e, w * 0.5 + 1.0, OUT)
	draw_circle(h, 4.0, OUT)
	draw_line(s, e, sleeve, w)                                 # the sleeve
	draw_line(s + Vector2(0, -1), e + Vector2(0, -1), sleeve_hi, 1.0)
	draw_circle(e, w * 0.5, sleeve)
	draw_line(e, h, bracer, w - 1.0)                           # the bracer
	draw_circle(h, 3.0, glove)                                 # the fist
	draw_circle(h + Vector2(-1, -1), 1.2, glove.lightened(0.3))
