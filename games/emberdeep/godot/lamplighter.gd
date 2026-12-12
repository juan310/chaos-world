extends Node
const Art = preload("res://lamplight_art.gd")
const WICK := "Wick's End"
const PORTS := {"solmere":"Solmere","lumen":"Lumenhollow","bell":"Bellwater"}
const KINDS := ["city","town","port","castle","village"]
const SHARDS := ["hearth","bell","tide","forge","glass","thorn","pearl","storm"]
const REACH := 103.0
var m
var towns := {}
var torches := {}
var current := ""
var ward := false
var _tick := 0.
var _pulse := 0.
var _wave := 0.
var _wave_origin := Vector2.ZERO
var _wave_town := ""
var _room
var _frame := 0
var count := 0
var ending := ""

func setup(main):
	m=main
	for p in m.play._places:
		if p[1] not in KINDS: continue
		var name_key:String=p[0]
		var center:Vector2=p[2]
		var box=m.ed.get("boxes",{}).get(name_key)
		var bounds:=Rect2()
		if box!=null:
			bounds=Rect2(Vector2(box[0],box[1])*m.T,Vector2(box[2]-box[0],box[3]-box[1])*m.T).grow(m.T)
		towns[name_key]=[center,p[3]+112.,false,bounds]
		# Pick existing walkable land, favouring gaps beside the roads. Never add collision.
		var sockets:Array=[]
		var offsets:=[Vector2(1,1),Vector2(-.67,.15)*p[3]/32.,Vector2(.65,-.22)*p[3]/32.]
		if name_key==WICK: offsets=[Vector2(2,-1),Vector2(-5,2),Vector2(5,2)]
		for bias in offsets:
			var best:=Vector2.INF
			var score:=INF
			for y in range(-4,5):
				for x in range(-4,5):
					var at:Vector2=((center/m.T+bias).floor()+Vector2(x+.5,y+.5))*m.T
					if at.distance_to(center)>p[3]+20 or m.world.water_at(at)>0 or m.world.is_blocked(at): continue
					var v:=float(x*x+y*y)
					if name_key!=WICK and m.world.on_road(at): v+=4.
					for pt in sockets:
						if at.distance_to(pt)<100.: v=INF
					if v<score:
						best=at
						score=v
			if best!=Vector2.INF:
				sockets.append(best)
				place(m.world._entities,name_key,best)
	for town in PORTS.values(): towns[town]=[Vector2.ZERO,0.,true]
	sync()

func sync():
	count=0
	for k in SHARDS:
		if m.story.shards.has(k): count+=1
	ending=m.story.choices.get("ending","")
	# An earlier save may already have seen the relighting at Wick's End.
	if m.story.shards.has("hearth"): _remember(WICK)

func _remember(town:String):
	if not m.story.choices.has("fires"): m.story.choices.fires={}
	m.story.choices.fires[town]=true

func lit(town:String)->bool:
	return town=="" or ending in ["dawn","hearths","twins"] or m.story.choices.get("fires",{}).has(town)

func place(parent:Node2D,town:String,at:Vector2):
	var b:=Sprite2D.new()
	parent.add_child(b)
	b.global_position=at
	Art.dress(b,"torch",-1)
	if not torches.has(town): torches[town]=[]
	torches[town].append(b)

func city_arrival():
	var town:String=PORTS[m._city_id]
	if not torches.has(town):
		place(m.city.actors,town,m.hero.global_position+Vector2(68,-12))
	current=town
	refresh()

func district(at:Vector2)->String:
	var nearest:=""
	var d:=INF
	for town in towns:
		var row:Array=towns[town]
		if row[2]: continue
		var distance:=at.distance_squared_to(row[0])
		if distance<d and (distance<=row[1]*row[1] or row[3].has_point(at)):
			nearest=town
			d=distance
	return nearest

func location()->String:
	if m._dun!=null: return ""
	if m._in_city: return PORTS[m._city_id]
	return district(m.outside_at())

func nearest_fire(town:String):
	var best=null
	var dist:=INF
	for b in torches.get(town,[]):
		var d:float=m.hero.global_position.distance_to(b.global_position)
		if d<dist:
			best=b
			dist=d
	return best

func by_hearth()->bool:
	return m._room!=null and not m._use_here.is_empty() and m._use_here[1]=="warm"

func near_fire(town:String)->bool:
	if town=="" or m._dun!=null: return false
	if m._room!=null: return by_hearth()
	var b=nearest_fire(town)
	return b!=null and b.global_position.distance_to(m.hero.global_position)<=REACH

func kindling()->bool:
	if m._dun!=null: return m._dun.lantern_passage()
	var town:=location()
	if lit(town) or not near_fire(town): return false
	if town==WICK and m.story.choices.has("wick_wave"):
		m._say("Help the watch clear the square first.")
		return true
	if town==WICK and m.story.ch<2:
		m._say("Cinder needs the Hearthshard. Find the Warden in the Emberdeep.")
		return true
	if m.combat.in_fight() or m.combat.hp<=0.:
		m._say("Lose your pursuers before lighting the fire.")
		return true
	m.hero.lantern=true
	_remember(town)
	if town==WICK: m.story.choices.wick_day=m.day_n
	current=town
	_wave_town=town
	_wave=1.65
	_wave_origin=m.hero.global_position if by_hearth() else nearest_fire(town).global_position
	var start:Vector2=_wave_origin-Vector2(0,32)
	m.combat.ring(start,174.,Color("ffc660"),.85,3.)
	m.combat.burst(start,Color("ffdd8f"),20,52.)
	m.combat.sfx("gong",1.35,-5.)
	m.combat.heal(m.combat.hp_max*.25)
	m.combat.ember=100.
	m._light_t=0.
	refresh()
	m.play._banner(town.to_upper()+"  ·  FIRE RESTORED","The people tend the flames now. Rest here to recover health and Ember.")
	m.play.save_game()
	return true

func use_lantern():
	if not kindling():
		m.hero.lantern=not m.hero.lantern
		m._light_t=0.
		if m.hero.lantern: m.combat.burst(m.hero.global_position,Color("ffd079"),6,16.)

func hint()->String:
	if current==WICK and m.story.choices.has("wick_wave"): return ""
	if current=="" or lit(current) or m.combat.in_fight() or m._dun!=null: return ""
	if m._room!=null and not by_hearth(): return ""
	var b=nearest_fire(current)
	if b==null: return ""
	if not near_fire(current):
		var v:Vector2=b.global_position-m.hero.global_position
		return "Cold torch  ·  %d steps %s" % [ceili(v.length()/32.),m._dir_words(v).get_slice("to the ",1)]
	if current==WICK and m.story.ch<2: return "Cold hearth  ·  Recover the Hearthshard from the Warden"
	var key:="Lantern" if m.touch!=null and m.touch.active else ("E / L" if by_hearth() else "L / LT")
	return key+"  ·  Light "+current+" with your lantern"

func journal()->String:
	var n:=0
	for town in towns:
		if lit(town): n+=1
	return "Fires %d/%d  ·  %s" % [n,towns.size(),{"dawn":"True dawn","twins":"The Ninth Light","hearths":"Many Hearths","crowned":"Ember Crown"}.get(ending,"Carry the lantern to a cold torch or hearth")]

func refresh():
	for town in torches:
		for b in torches[town]:
			var d:float=m.hero.global_position.distance_to(b.global_position)
			if d>1900.: continue
			var on:=lit(town)
			if town==_wave_town and _wave>0. and b.global_position.distance_to(_wave_origin)<2000.:
				on=b.global_position.distance_to(_wave_origin)<(1.65-_wave)*580.+12.
			Art.dress(b,"torch",(_frame+int(b.position.x))%4 if on else -1)
	if m._room!=null: m._room.fireplace(lit(current),_frame%4)

func warmth(town:String,at:Vector2)->float:
	if not lit(town): return .055
	if town==_wave_town and _wave>0. and at.distance_to(_wave_origin)<2000.:
		return lerpf(.055,1.,smoothstep(-65.,32.,(1.65-_wave)*580.-at.distance_to(_wave_origin)))
	return 1.

func tick(delta:float):
	_wave=maxf(0.,_wave-delta)
	_tick-=delta
	if _tick<=0. or _room!=m._room:
		_tick=.12
		_room=m._room
		_frame+=1
		sync()
		current=location()
		refresh()
	ward=current!="" and lit(current) and m._dun==null
	if ward and not m.combat.in_fight() and m.combat.hp>0:
		m.combat.ember=minf(100.,m.combat.ember+delta*6.)
		m.combat.hp=minf(m.combat.hp_max,m.combat.hp+delta*m.combat.hp_max*.012)
		m.hero.chill_t=0.
	# Keep the old night roster and spawn times. Only outdoor wild attacks gain strength.
	m.combat.gloam_pressure=1.
	if not ward and not m.indoors() and m.is_night():
		var danger:=.14 if ending=="crowned" else (.04 if ending in ["twins","dawn"] else .12-.006*count)
		m.combat.gloam_pressure=1.+danger*(.5 if m.hero.lantern else 1.)
