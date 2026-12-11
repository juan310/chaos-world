extends SceneTree
const Hero = preload("res://hero.gd")
func _initialize():
	call_deferred("run")
func run():
	var h = Hero.new()
	h.auto_process = false
	root.add_child(h)
	var poses := 0
	var failed := 0
	for dir in [0,4,0]:
		h.facing = dir
		h._aim = Vector2.RIGHT if dir == 0 else Vector2.LEFT
		for move in ["a1","a2","a3","h1","h2","fin","a1"]:
			h.act = move
			h._ad = Hero.ACTS[move]
			h._s = h._ad.s
			h._entry_hand = h._blade_hand
			h._entry_angle = h._blade_ang
			h._sweep = h._swing_direction(move)
			for frame in 60:
				h.act_t = (h._s + h._ad.a + h._ad.r)*frame/59
				h._dt = (h._s + h._ad.a + h._ad.r)/59
				h._show()
				poses += 1
				var x1 = (h._arm.hand.x-h._hip.x)*h._aim.x
				var x2 = (h._arm2.hand.x-h._hip.x)*h._aim.x
				if x1 < 0 or x2 < -2 or (h._grip2 < 0.5 and h._arm2.get_index() >= h._parts.get_index()):
					if failed < 4: print(move, " ", frame, " ", x1, " ", x2)
					failed += 1
	print("Side swings ",poses," errors ",failed)
	quit(1 if failed else 0)
