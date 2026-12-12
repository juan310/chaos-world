extends RefCounted
## Wick's End reuses the settlement, street network, market actors and clock.
const HOME:="Wick's End"
const WAVES:=[
	[["wolf",-148,108],["wolf",150,108]],
	[["charger",-181,8],["skel",165,38]]
]
var m
var center:Vector2
var stage:=-1
var _pieces:={}
var _props:=[]
var attackers:={}
var _delay:=0.
var _refresh:=0.

func setup(main):
	m=main
	center=m.lamps.towns[HOME][0]
	for i in m.world.pieces.size():
		var key:String=m.world.pieces[i].name
		if key.begins_with("p_") or key.begins_with("h_stall") or key=="b_flowers_0": _pieces[key]=i

func growth()->int:
	if not m.lamps.lit(HOME): return 0
	var days:=int(m.day_n)-int(m.story.choices.get("wick_day",m.day_n))
	if days>=3 or m.lamps.count>=5: return 3
	if days>=1 or m.lamps.count>=3: return 2
	return 1

func raid_rate(town:String)->float:
	if town==HOME:
		if m.story.ch==0 or m.story.choices.has("wick_wave"): return 0.
		return [1.,.57,.36,.2][growth()]
	return .6 if m.lamps.lit(town) else 1.

func greeting(town:String,role:String,usual:String)->String:
	if town!=HOME: return usual
	if m.story.choices.has("wick_wave"): return "They're in the square! Please help the watch!"
	if stage<=0:
		if m.story.ch==2: return "You've brought it back! Raise your lantern by the well, or light a fireplace inside."
		if m.story.ch==1: return "Find the Hearthshard in the Emberdeep. The Gloam Warden stole it. Without it, we won't last another winter."
		return usual
	if role in ["captain","scholar","crier"] and m.story.ch==3:
		return m.story.road_tip()
	match role:
		"merchant","herbalist": return "For the hero of Wick's End? Five gold off every draught. My family owes you more."
		"guard","captain": return "We used to lose someone every watch. Now the howls turn away from your fire."
		"bard": return "The children shout your name before I even get to the wolves."
		"farmer": return "First harvest since the wolves. Take a look by the lamps!" if stage==3 else "We're sowing again, hero. The fire keeps the wolves away."
		_: return "Welcome home, hero. We still light our candles from your flame."

func _prop(key:String,x:int,y:int):
	var i:int=_pieces[key]
	var art:=Sprite2D.new()
	art.texture=m.world._atlas_tex(i,0)
	art.centered=false
	var feet:Array=m.world.pieces[i].feet
	art.offset=-Vector2(feet[0],feet[1])
	art.position=center+Vector2(x,y)
	m.world._entities.add_child(art)
	_props.append(art)
	if key.begins_with("h_stall"):
		var counter:=StaticBody2D.new()
		var solid:=CollisionShape2D.new()
		var base:=RectangleShape2D.new()
		base.size=Vector2(46 if key=="h_stall_0" else 61,20)
		solid.shape=base
		counter.position=Vector2(0 if key=="h_stall_0" else -9,-10)
		counter.add_child(solid)
		art.add_child(counter)

func _rebuild(next:int):
	for prop in _props: prop.queue_free()
	_props.clear()
	stage=next
	_prop("p_cart_0" if stage==0 else "h_stall_0",-216,15)
	_prop("p_woodpile_1" if stage<2 else "h_stall_1",239,15)
	if stage>=1:
		_prop("p_crates_0",-261,22)
		for sign_x in [-1,1]: _prop("p_banner_0",sign_x*166,-42)
	if stage>=2: _prop("p_barrels_0",295,23)
	if stage==3:
		for sign_x in [-1,1]:
			_prop("p_garden_3" if sign_x<0 else "p_garden_2",sign_x*234,227)
			_prop("p_planter_0",sign_x*184,201)
			for i in 8: _prop("b_flowers_0",sign_x*(176+i*14),226+int(sin(i*3.7)*8.))

func _settle():
	var tw:Dictionary=m.people._towns.get(HOME,{})
	if tw.is_empty() or stage<1: return
	if not tw.has("wick_patrol"):
		tw.wick_patrol=true
		m.people._spawn(HOME,"guard",center+Vector2(-73,165),false)
	if m.is_night(): return
	for vendor in [["herbalist",1,-208],["merchant",2,222]]:
		if stage<vendor[1]: continue
		var keeper=null
		var post:=center+Vector2(vendor[2],49)
		for p in tw.people:
			if is_instance_valid(p) and not p.is_queued_for_deletion() and p.role==vendor[0]:
				keeper=p
				break
		if keeper==null: keeper=m.people._spawn(HOME,vendor[0],post,true)
		if keeper!=null and not keeper.has_meta("wick_stall"):
			keeper.post=post
			keeper.stand=true
			keeper.set_meta("wick_stall",true)

func target()->Vector2:
	for e in attackers.values():
		if is_instance_valid(e) and not e.dead: return e.global_position
	return center

func _leave():
	for e in attackers.values():
		if is_instance_valid(e) and not e.dead:
			e.calm()
			e.queue_free()
	attackers.clear()

func _attack(wave:int,mask:int):
	for i in WAVES[wave].size():
		if mask & (1<<i): continue
		var row:Array=WAVES[wave][i]
		var at:=center+Vector2(row[1],row[2])
		if at.distance_to(m.hero.global_position)<94.: at.y-=154.
		if m.world.is_blocked(at): at=center+Vector2(-64 if i==0 else 64,132)
		var e=m._spawn_enemy(row[0],at,1)
		attackers[i]=e
		if row[0]=="charger":
			e.hp_max=62.
			e.hp=e.hp_max
			e.dmg=10.
		e.engage()
	m.play._banner("WICK'S END  ·  %d / 2"%(wave+1),"Keep the wolves away from the well!" if wave==0 else "Dodge the charge, then strike while the beast recovers.")

func tick(delta:float):
	_refresh-=delta
	if _refresh<=0.:
		_refresh=.33
		var next:=growth()
		if stage!=next: _rebuild(next)
		_settle()
	var q:Dictionary=m.story.choices
	if not m.story.active or not q.has("wick_wave"):
		if not attackers.is_empty(): _leave()
		return
	if m.cut.playing or not m.story._queue.is_empty() or m.play.menu_open(): return
	if not m._film and q.wick_wave==0 and not m.fireside.known("square"): return
	var d:float=m.hero.global_position.distance_to(center)
	if m.indoors() or m.combat.hp<=0 or m._fallen>0 or d>540.:
		_leave()
		return
	_delay=maxf(0.,_delay-delta)
	var wave:=int(q.wick_wave)
	var mask:=int(q.get("wick_down",0))
	for i in attackers.keys():
		var e=attackers[i]
		if not is_instance_valid(e) or e.dead:
			mask|=1<<i
			q.wick_down=mask
			attackers.erase(i)
		elif d<240. and e.state in ["return","wander"]: e.engage()
	if not attackers.is_empty(): return
	if mask!=(1<<WAVES[wave].size())-1:
		if _delay<=0. and d<245.: _attack(wave,mask)
		return
	q.erase("wick_down")
	if wave+1<WAVES.size():
		q.wick_wave=wave+1
		_delay=1.6
		m._say("Pip: Another pair coming through!")
	else:
		q.erase("wick_wave")
		q.wick_saved=true
		m.society.add_renown(15,"defending Wick's End")
		m.play.potions=mini(m.play.potion_max,m.play.potions+1)
		m.play._banner("THE SQUARE IS SAFE","Pip: You saved us! Find the Warden in the Emberdeep and bring our light home.")
	m.play.save_game()
