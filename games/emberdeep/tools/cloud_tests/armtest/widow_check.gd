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
	for i in 1550:
		if i==612:
			assert(w.brood.size()>0 or w.eggs.size()>0)
		if i==635: c.dot(w,w.hp_max,Color.WHITE)
		if i==750:
			assert(w.grip==2 and w.phase==2)
			var hp=w.hp
			c.hit_arc(w.position-Vector2(0,26),Vector2.UP,54,360,{"mult":100})
			assert(w.hp==hp and w.grip==2)
			h.position=w.pearls[0]
		if i==830:
			assert(w.grip==1)
			var at=h.position-Vector2(0,20)
			c.bolt(at,at.direction_to(w.position-Vector2(0,32)),780,0,true,Color.WHITE,{"arrow":true,"pierce":true})
		if i==943:
			h.position=mid+Vector2(0,90)
			assert(w.is_broken())
			c.dot(w,w.hp_max,Color.WHITE)
		if i in [1050,1100,1150]:
			print(i," ",w.phase," ",w.grip," ",w.mode," ",w.hp/w.hp_max)
			assert(w.grip>0 and w.phase==3)
			var at=h.position-Vector2(0,20)
			c.bolt(at,at.direction_to(w.position-Vector2(0,32)),520,0,true,Color.ORANGE,{"fire":true,"pierce":true})
		if i==1290:
			assert(w.is_broken())
			c.dot(w,w.hp_max,Color.WHITE)
			assert(dn.cleared and m.cleared==1 and dn.chests[-1][2])
			print("PASS three phases, spiderlings, wall immunity, pearl, arrow, fire spells, two knockdowns, clear and great chest")
			break
		h.step(1.0/60)
		if not seen.has(w.mode):
			print(i," ",w.mode," ",w.phase," ",w.grip)
			seen[w.mode]=true
		dn.shade(h.position-dn.position,true)
		await process_frame
	assert(seen.has("hatch") and seen.has("spit") and seen.has("spin_web") and seen.has("pounce"))
	m.play=null
	quit()
