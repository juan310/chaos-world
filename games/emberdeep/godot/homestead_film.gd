extends RefCounted
var c:=Vector2i.ZERO
static func shots()->Array:
	var film=new()
	var out:=[]
	for i in 4:
		out.append(["Homestead",1.54 if i<3 else 2.3,0.43,Vector2.ZERO,["Quote","Plan","Lodge","Inside"][i],{"plot":film,"phase":i}])
	return out

func test(label:String,ok:bool):
	print("PLOT ",label," ", "PASS" if ok else "FAIL")

func patch_of_land(b)->Vector2i:
	var h:Vector2i=b._home_cell()-Vector2i(4,4)
	var level:int=b.main.world.level_at(b.base.centre)
	for radius in 11:
		for dy in range(-radius,radius+1):
			for dx in range(-radius,radius+1):
				var start:=h+Vector2i(dx,dy)
				var clear:=true
				for y in range(-1,11):
					for x in range(-1,10):
						var tile:=start+Vector2i(x,y)
						if not b.on_land(tile) or b._ground_ok(tile,level)!="":
							clear=false
							break
					if not clear: break
				if clear: return start
	return h

func run(m,f)->bool:
	m._film_t+=1
	var b=m.base.builder
	var p=b.plans
	if m._film_t==12:
		if f.phase==0:
			if not m.base.claimed: m.base.claim()
			c=patch_of_land(b)
		m.hero.global_position=(Vector2(c)+Vector2(4.5,[8.5,8.5,8.5,4.5][f.phase]))*m.T
		m._region_t=0.0
		m.cam.position=m.hero.global_position
		m.cam.reset_smoothing()
		if f.phase==0:
			var key:=InputEventKey.new()
			key.pressed=true
			key.keycode=KEY_B
			b.handle_input(key)
			test("B",b.active)
			m.play._banner_t=0.0
			var start:=[b.wood,b.stone,m.play.gold]
			p.switch(b,3)
			b.ghost=c
			p.commit(b)
			b.ghost=c+Vector2i(4,3)
			test("starter cottage",p.commit(b) and b.items.size()==54)
			print("PLOT starting stock ",start," remaining ",[b.wood,b.stone]," ",b.why)
			p.undo(b)
			test("refund",start==[b.wood,b.stone,m.play.gold] and b.items.is_empty())
			for tool in [1,2]:
				p.switch(b,tool)
				b.ghost=c
				p.commit(b)
				b.ghost=c+Vector2i(2,1)
				test("paint "+str(tool),p.commit(b) and b.items.size()==tool*3)
				p.undo(b)
			p.style=1
			p.switch(b,3)
			var door:=c+Vector2i(4,7)
			b.place("fence_wood",door,true)
			b.ghost=c
			p.commit(b)
			b.ghost=c+Vector2i(8,6)
			test("door",not p.commit(b) and p.bad==door)
			if b._grid.thing.has(door): b.remove_item(b._grid.thing[door],true)
			test("short stock",not p.commit(b) and b.items.is_empty() and start==[b.wood,b.stone,m.play.gold])
			b._refresh()
		if f.phase==1:
			b.wood=500
			b.stone=500
			m.play.gold=500
			b.ghost=c+Vector2i(8,6)
			b._refresh()
		if f.phase==2:
			b.ghost=c+Vector2i(8,6)
			var price:Array=p.cost.duplicate()
			test("paid lodge",p.commit(b) and b.items.size()==154 and [500-m.play.gold,500-b.wood,500-b.stone]==price)
			print("PLOT price ",price," ",b.why)
			for it in [["i_bed",2,2],["i_hearth",5,1],["i_chest",7,1],["i_table",5,3],["i_chair",6,4],["i_rug",5,5],["i_candles",7,4],["i_plant",1,5],["k_p_lamp",2,8],["k_b_flowers",6,8]]:
				test(it[0],b.place(it[0],c+Vector2i(it[1],it[2]),true))
			for x in range(-1,10):
				b.place("gate_wood" if x==4 else "fence_wood",c+Vector2i(x,10),true)
			b.toggle(false)
			var state:Dictionary=b.save_state()
			b.load_state(JSON.parse_string(JSON.stringify(state)))
			test("reload",b.save_state()==state and b.items.size()==175)
		if f.phase==3:
			for resource in ["wood","stone"]:
				var prior:int=b.wood if resource=="wood" else b.stone
				for row in b._res.values():
					if b.RES[row[1]][0]==resource and is_instance_valid(row[0]):
						b.on_blow(row[0].global_position-Vector2(30,18),Vector2.RIGHT,36,70,{})
						break
				test("gather "+resource,(b.wood if resource=="wood" else b.stone)>prior)
	return m._film_t>=72
