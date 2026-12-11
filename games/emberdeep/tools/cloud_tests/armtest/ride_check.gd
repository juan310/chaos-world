extends SceneTree
const Hero=preload("res://hero.gd")
const Mounts=preload("res://mounts.gd")
const Combat=preload("res://combat.gd")
class Mock:
	extends RefCounted
	var _room=null
	var _dun=null
	var society=null
	var _fallen=0.0
	var play=null
	var hero
	var combat
const Foe = preload("res://critter.gd")
const DT := 1.0/60.0

func _initialize():
	call_deferred("check")

func check():
	var h = Hero.new()
	h.auto_process = false
	root.add_child(h)
	var c = Combat.new()
	c.hero = h
	h.combat = c
	root.add_child(c)
	c.level = 30
	var m = Mounts.new()
	root.add_child(m)
	var model = Mock.new()
	model.hero = h
	model.combat = c
	m.setup(model)
	m.atlas = load("res://assets/under.png")
	m.rects = JSON.parse_string(FileAccess.get_file_as_string("res://assets/under.json"))
	h.set_weapon({"name":"Glaive","r":4})
	for id in Mounts.ORDER:
		m.owned[id] = true
		m.choose(id)
		h.face(Vector2.RIGHT)
		m.toggle()
		assert(m.riding and not h._blade.visible)
		assert(h.mount_mul == Mounts.MOUNTS[id][3])
		if id in ["horse","grey"]:
			assert(m._spr is Mounts.Horse)
			for dir in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN]:
				h.set_move_input(dir)
				var at = h.position
				for k in 30:
					h.step(DT)
					m._process(DT)
					assert(not h._blade.visible)
					assert(h._parts.horseback and h.ride_bob == roundf(m._spr.rise))
				assert((h.position - at).dot(dir) > 30.0)
				if dir.x != 0: assert(m._left == (dir.x < 0))
			h.want_attack(Vector2.DOWN)
			assert(m._charge_t > 0)
			for k in 32:
				h.step(DT)
				m._process(DT)
			assert(m._charge_t <= 0 and not h._blade.visible)
			h.set_move_input(Vector2.ZERO)
			for k in 30: h.step(DT)
			var beat = m._spr.cycle
			h.step(DT)
			assert(m._spr.cycle == beat and m._spr.effort == 0)
			m._charge_cd = 0
		m.toggle()
		h.step(DT)
		assert(not m.riding and not h._blade.visible and not h._parts.seated)
		if id in ["horse","grey"]: assert(m._stand is Mounts.Horse)
	print("All seven mounts OK. Both horse gaits, charge, rest and dismount OK.")
	var e = Foe.new()
	e.position = h.position + Vector2(95,0)
	c.enemies.append(e)
	for k in 12: h.step(DT)
	assert(not h._blade.visible)
	e.state = "chase"
	for k in 12: h.step(DT)
	assert(h._blade.visible)
	c.enemies.clear()
	e.free()
	for k in 80: h.step(DT)
	assert(not h._blade.visible)
	for look in h.Blade.LOOKS:
		h._blade.set_look(look,4)
		h.want_attack(Vector2.RIGHT)
		h.step(DT)
		assert(h._blade.visible and h.act != "")
		for k in 200: h.step(DT)
		assert(not h._blade.visible and h.weapon_kind() == look and h._blade.rarity == 4)
	c.last_fight = c._clock
	h.step(DT)
	assert(h._blade.visible)
	c._clock += 4.1
	for k in 20: h.step(DT)
	assert(not h._blade.visible)
	h.want_guard(Vector2.RIGHT)
	h.step(DT)
	assert(h._blade.visible)
	print("PASS threats, first strike, guard, recent hits, stow and all nine weapon looks.")
	quit()
