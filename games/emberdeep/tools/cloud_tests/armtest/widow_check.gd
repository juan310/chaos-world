extends SceneTree
const D = preload("res://dungeon.gd")
const H = preload("res://hero.gd")
const C = preload("res://combat.gd")
const Main = preload("res://main.gd")
class Trial:
	extends RefCounted
	var combat
	var hero
	var play
	var cleared := 0
	func is_elite_kind(_k): return false
	func _kind_for(_r,_i): return "skel"
	func special_for(_r,_i): return "spider"
	func dungeon_cleared(_n,_k): cleared+=1

func _initialize(): call_deferred("run")

func run():
	seed(1001)
	var m = Trial.new()
	m.play=m
	var h=H.new()
	m.hero=h
	h.auto_process=false
	root.add_child(h)
	var c=C.new()
	c.hero=h
	h.combat=c
	m.combat=c
	root.add_child(c)
	c.hp_max=5000
	c.hp=c.hp_max
	c.snd=null
	var dn=D.new()
	dn.main=m
	dn.place_name=D.Widow.CAVE
	dn.seed_n=absi(hash(dn.place_name))%1000003+1
	dn.position=Vector2(-90000,-60000)
	dn.region=3
	dn.level=18
	dn.sheet=load("res://assets/sprites.png")
	dn.meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	dn.atlas=ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://assets/interior.png")))
	dn.rects=JSON.parse_string(FileAccess.get_file_as_string("res://assets/interior.json"))
	dn.shader_code=Main.DARK_SHADER
	root.add_child(dn)
	dn.setup()
	var w=dn.boss
	assert(w is D.Widow)
	assert(dn.keybearer!=null)
	h.reparent(dn.actors)
	var mid=w.hall.get_center()
	var cam=Camera2D.new()
	root.add_child(cam)
	cam.zoom=Vector2(1.52,1.52)
	cam.position=mid-Vector2(0,39)
	h.position=mid+Vector2(0,100)
	h.face(Vector2.UP)
	var seen={}
	var hits := [0,0,0,0]
	var sent := [0,0,0,0]
	var falls := 0
	var prev := ""
	var remaining := 0
	var next_shot := 0
	print("Stats ",w.level," ",w.hp_max," ",w.dmg)
	for i in 2100:
		if i==612: assert(w.brood.size()>0 or w.eggs.size()>0)
		if i==635: c.dot(w,w.hp_max,Color.WHITE)
		if w.mode=="perch" and prev!="perch":
			remaining=4 if w.phase==2 else 6
			assert(w.grip==remaining)
			var hp=w.hp
			c.hit_arc(w.position-Vector2(0,26),Vector2.UP,54,360,{"mult":100})
			c.hit_arc(w.position-Vector2(0,26),Vector2.UP,54,360,{"airborne":true,"ally":true})
			assert(w.hp==hp and w.grip==remaining)
			next_shot=i+10
		if prev=="perch" and w.grip!=remaining:
			assert(w.grip==remaining-1)
			hits[w.phase]+=1
			remaining=w.grip
			assert(w.mode==("perch" if remaining>0 else "drop"))
		if w.mode=="perch" and i>=next_shot:
			assert(sent[w.phase]==hits[w.phase])
			if w.phase==2 and w.grip==4:
				h.position=w.pearls[0]
			else:
				var at=h.position-Vector2(0,22)
				var dir=at.direction_to(w.position-Vector2(0,32))
				# Simultaneous overpowered arrows must still tear only one strand.
				for j in (3 if w.phase==2 else 1):
					c.bolt(at,dir,780,0,true,Color.WHITE,{"arrow":w.phase==2,"fire":w.phase==3,"pierce":true,"mult":100})
			sent[w.phase]+=1
			next_shot=i+60
		if w.mode=="drop" and prev=="perch":
			falls+=1
			print("Drop ",falls," hits ",hits[w.phase])
			h.position=mid+Vector2(0,90)
		if w.is_broken() and w.elapsed>0.4:
			c.dot(w,w.hp_max,Color.WHITE)
			if falls==2:
				assert(dn.cleared and m.cleared==1 and dn.chests[-1][2])
				break
		prev=w.mode
		seen[w.mode]=true
		h.step(1.0/60)
		dn.shade(h.position-dn.position,true)
		await process_frame
	assert(seen.has("hatch") and seen.has("spit") and seen.has("spin_web") and seen.has("pounce"))
	assert(falls==2 and hits==[0,0,4,6] and dn.cleared)
	print("PASS 4 + 6 hits, melee and ally immunity, pearl, arrow volleys, spells, summons, two falls and chest")
	m.play=null
	quit()
