extends SceneTree
const B=preload("res://boss.gd")
const H=preload("res://hero.gd")
const C=preload("res://combat.gd")
func _initialize(): call_deferred("run")

func run():
	seed(46)
	var h=H.new()
	h.auto_process=false
	root.add_child(h)
	var c=C.new()
	c.hero=h
	h.combat=c
	root.add_child(c)
	c.hp_max=90000
	c.hp=c.hp_max
	c.snd=null
	var atlas=load("res://assets/sprites.png")
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	var n:=0
	for def in B.DEEP.values()+B.LORDS.values()+B.DUELS.values():
		if def.kind=="spider": continue
		var b=B.new()
		b.kind=def.kind
		b.combat=c
		b.hero=h
		b.level=17
		b.position=Vector2(400,400)
		b.home=b.position
		root.add_child(b)
		b.setup(atlas,data)
		b.crown(def)
		var o=b.ordeal
		assert(o!=null and b.model.visible and not b._spr.visible)
		for level in [1,2,3]:
			b.phase=level
			h.position=b.position+Vector2.DOWN*130
			b._challenge_due=true
			b._begin_tell(h.position-b.position)
			assert(o.live and o.prompt()!="")
			assert(o.center==b.position and o.global_position==Vector2.ZERO)
			b.break_poise(1000)
			assert(o.live)
			for frame in 600:
				if not o.live: break
				b._st=frame/60.0
				match o.key:
					"seal","verdict": h.position=o.sites[0]
					"ebb","lantern": h.position=o.moving()
					"bell","roots","nest","crown","heartfire","gnaw","regent":
						if o.count<o.need: h.position=o.sites[o.count]
						else: b.challenge_hit({})
					"tears","pearl": h.position=o.pearl(o.count)
					"oath":
						h.position=o.center+Vector2.RIGHT*60
						if o.lock: b.challenge_hit({})
					"glass": h.position=o.sites[o.true_index]
					"rod","quench","wreck":
						h.position=o.sites[0] if not o.lock else o.center
					"frost","wind": h.position=o.sites[1]
					"briar","duel","ossuary","flank":
						h.position=o.center-Vector2.DOWN*55
						b.challenge_hit({"ally":true})
						assert(o.live)
						b.challenge_hit({})
					"anchor","heart","maw":
						h.position=o.center+Vector2.RIGHT*194
						if o.count>0: b.challenge_hit({})
					"mire","ice": h.position=o.center+Vector2.from_angle(b._st)*140
					"pack","cinder": h.position=o.center+Vector2.RIGHT*46
				if o.live: o.step(1.0/60.0)
				if o.live and b._st>=o.total: b._attack_start()
			assert(b.broken_t>0 and not o.live and b.state=="stun",o.key)
			b.broken_t=0
			h.position=b.position+Vector2.DOWN*104
			b._challenge_due=true
			b._begin_tell(h.position-b.position)
			b._drop_tel()
			assert(not o.visible and not o.live)
			b._challenge_due=true
			b._begin_tell(h.position-b.position)
			h.position=b.position+Vector2.LEFT*260
			if o.key in ["mire","ice"]: o.resolve(false)
			else: b._attack_start()
			assert(b.state=="recover" and not o.live,o.key)
			b._to_state("chase")
			b._begin_tell(Vector2(0,144))
			assert(b._move!="trial" and b.state=="tell")
			b._drop_tel()
		b.phase=1
		b.hp=b.hp_max
		b._roar_t=0
		b.take_hit(b.cap_blow(1e7),Vector2.RIGHT,0,false,0)
		assert(b.phase==2 and b.cap_blow(1e7)==0)
		b._roar_t=0
		b.take_hit(b.cap_blow(1e7),Vector2.RIGHT,0,false,0)
		assert(b.phase==3)
		print("PASS ",b.display_name," ",o.key)
		n+=1
		b.free()
		for i in 2: await process_frame
	assert(n==31)
	print("ALL 31 PASSED")
	quit()