extends Node2D
## Local puzzle geometry lives on the ground in world coordinates.
## Completion opens the same poise window as a normal guard break.
const A=preload("res://lord_art.gd")
const SAFE:=Color("64ffe1")
const HOT:=Color("ff6045")
const GOLD:=Color("ffd370")
const Myth=preload("res://myths.gd")
const RULES={
	"oath":["Oathbreaker","Dodge his cleave, then strike while his sword is down",5.5],
	"regent":["Ashen court","Break the two crowns, then strike Maelis",6.8],
	"seal":["Twilight seal","Stand in the seal until it shines",5.0],
	"nest":["Hatch rush","Trample the eggs before they hatch",6.8],
	"crown":["King's ransom","Collect the gold from both tombs",5.6],
	"bell":["Funeral peal","Ring the bells in the glowing order",7.0],
	"tears":["Last lament","Catch the tears before she drinks them",6.0],
	"mire":["Bog fever","Keep moving. Leave the poison blooms",5.2],
	"anchor":["Deadweight","Run out past the chain to snap it",5.0],
	"quench":["Molten anvil","Bait the hammer onto the cooling vent, then leave",5.3],
	"frost":["Whiteout","Take cover behind the ice fang",5.5],
	"verdict":["Final verdict","Stand still on the scales to plead your case",5.8],
	"cinder":["Eruption","Cross the cooling lava into the inner circle",4.8],
	"briar":["Briarheart","Strike twice from inside the thorns",5.2],
	"roots":["Root tunnel","Follow the roots and stomp the glowing tips",6.5],
	"ossuary":["Bone tithe","Strike down the ward before the dead rise",5.2],
	"flank":["Sepulchral guard","Get behind the shield and land a hit",5.6],
	"heart":["Blood vow","Break her tether, then rush back to strike",6.8],
	"heartfire":["Black star","Shatter the seals, then strike the exposed eye",8.4],
	"rod":["Lightning rod","Lead the bolt to the crystal, then dodge away",5.5],
	"ebb":["Undertow","Follow the tide into the moving pearl",6.0],
	"gnaw":["Scavenger","Grab the bait, then hit Grisk",5.8],
	"lantern":["Lights out","Stay in the orbiting lantern light",6.4],
	"wreck":["Powder keg","Lure the blast to the keg, then move",5.0],
	"ice":["Cold trail","Keep outside the frost trail and its echoes",6.0],
	"glass":["Mirror trap","Touch the true sigil. Watch the first flash",5.3],
	"pack":["Wolf circle","Duck inside the pack before it closes",4.8],
	"duel":["Last salute","Match his challenge with three separate strikes",5.8],
	"maw":["Devouring void","Escape the pull and stay beyond the jaws",5.4],
	"wind":["Thunderhead","Shelter behind the feather against the gale",5.5],
	"pearl":["Pearl theft","Steal the pearls before they return",6.5]
}
var boss
var key: String
var rule: Array
var live:=false
var elapsed:=0.0
var total:=0.0
var progress:=0.0
var count:=0
var need:=0
var start:=Vector2.ZERO
var axis:=Vector2.DOWN
var sites: Array[Vector2]=[]
var hazards: Array=[]
var mark:=Vector2.ZERO
var lock:=false
var miss:=false
var hit_lock:=0.0
var next:=0.0
var center:=Vector2.ZERO
var tier:=1
var previous:=Vector2.ZERO
var true_index:=0
var ink: Dictionary
var crest: Texture2D

func setup(owner_boss,design: Array) -> void:
	boss=owner_boss
	key=design[3]
	if key in ["deadfall","threefold"]: z_index=-1
	rule=Myth.RULES[key] if Myth.RULES.has(key) else RULES[key]
	ink=A.inks(design)
	top_level=true
	visible=false
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var tile:=Image.create_empty(10,7,false,Image.FORMAT_RGBA8)
	var y:=0
	var symbol:String=Myth.Art.SIGILS[key] if Myth.RULES.has(key) else A.CRESTS[key]
	for line in symbol.split(" "):
		for x in line.length():
			if line[x]!=".":
				tile.set_pixel(5-line.length()+x,y,ink[line[x]])
				tile.set_pixel(4+line.length()-x,y,ink[line[x]])
		y+=1
	crest=ImageTexture.create_from_image(tile)

func open(p: Vector2) -> bool:
	if boss.world==null or not boss.world.has_method("is_blocked"): return true
	for delta in [Vector2.ZERO,Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
		if boss.world.is_blocked(p+delta*10): return false
	return true

func site(angle: float,radius: float) -> Vector2:
	# Stay in the player's reachable clearing. Never put a seal across a wall.
	for scale_n in [1.0,0.77,0.55,0.35]:
		for offset in [0.0,0.38,-0.38,0.78,-0.78,1.55,-1.55,PI]:
			var p: Vector2=center+axis.rotated(angle+offset)*radius*scale_n
			var valid:=true
			for existing in sites:
				if p.distance_to(existing)<50: valid=false
			if not valid: continue
			for j in range(1,9):
				if not open(center.lerp(p,j/8.0)):
					valid=false
					break
			if valid: return p
	return start

func begin() -> float:
	center=boss.global_position
	start=boss.hero.global_position
	previous=start
	tier=boss.phase
	axis=center.direction_to(start)
	if axis==Vector2.ZERO: axis=Vector2.DOWN
	live=true
	visible=true
	elapsed=0
	progress=0
	count=0
	next=.52
	hit_lock=0
	miss=false
	lock=false
	mark=start
	total=float(rule[2])-.14*(tier-1)
	sites.clear()
	hazards.clear()
	need=1
	match key:
		"deadfall":
			sites.append(site(0,118))
			axis=center.direction_to(sites[0])
			mark=center+axis*118
		"threefold":
			need=3
		"nest","bell","roots","glass","crown","heartfire","regent":
			need=3 if key in ["bell","glass"] or (tier==3 and key not in ["crown","regent"]) else 2
			for i in need:
				sites.append(site([-0.96,0.93,0.0][i],138 if i==2 else 104))
			if key=="glass":
				true_index=randi()%3
				need=1
		"tears","pearl":
			need=2 if tier==1 else 3
			for i in need: sites.append(site([-.62,.62,0.0][i],155))
		"briar","duel","ossuary":
			need=2 if key=="briar" else (3 if key=="duel" else 2+tier)
		"frost","wind":
			var point:=site(.74 if key=="frost" else -.84,148)
			sites.append(center.lerp(point,.62))
			sites.append(point)
		"seal","verdict","quench","rod","wreck","gnaw":
			sites.append(site(.72 if tier%2 else -.72,113))
		"ebb","lantern":
			for i in 3: sites.append(site([-.62,.66,0.0][i],107))
		"anchor","heart","maw":
			sites.append(site(0,184))
	queue_redraw()
	return total

func cancel() -> void:
	live=false
	visible=false
	hazards.clear()

func prompt() -> String:
	if not live: return ""
	var msg:String=rule[1]
	if key=="deadfall":
		if elapsed>=impact(): return "Club buried!   ·   Hit Ossur now"
		if lock: return "Dodge clear of the club!"
	if key=="gaze" and elapsed>total-.9: return "Look away!   ·   Keep your back to Stheno"
	if key in ["quench","rod","wreck"] and lock: msg="Clear the red impact!"
	if (key in ["heart","gnaw"] and count>0) or (key in ["heartfire","regent"] and count==need): msg="Strike the exposed heart!"
	var score: String="   %d/%d"%[count,need] if need>1 else ""
	return "%s    %.1fs%s   ·   %s" % [rule[0],maxf(0,total-elapsed),score,msg]

func _take(p:Vector2) -> void:
	count+=1
	boss.combat.burst(p,SAFE,10,14,true)
	boss.combat.ring(p,34,SAFE,.32,3)
	boss.combat.sfx("pickup",1.0+.1*count)

func strike() -> void:
	if not live or hit_lock>0: return
	var v:Vector2=boss.hero.global_position-center
	match key:
		"deadfall":
			if elapsed>=impact() and not miss: resolve(true)
		"oath":
			if lock and not miss: resolve(true)
		"flank":
			if v.normalized().dot(axis)<-.28: resolve(true)
		"briar","duel","ossuary":
			if key=="briar" and v.length()>79: return
			_take(center+Vector2.UP*boss.body_h*.56)
			hit_lock=.24 if key=="duel" else .16
			if count>=need: resolve(true)
		"heart","heartfire","gnaw","regent":
			if count==need: resolve(true)

func pearl(idx: int) -> Vector2:
	return sites[idx].lerp(center,clampf(elapsed/total,0,1)*.84)

func moving() -> Vector2:
	var a:=elapsed/total
	var f:=.5-.5*cos(a*TAU*(1.3 if key=="lantern" else 1.0))
	return sites[0].lerp(sites[2],f*2) if f<.5 else sites[2].lerp(sites[1],f*2-1)

func limit() -> float:
	return minf(163,center.distance_to(sites[0])*.9)

func period()->float:
	return .94-.085*(tier-1)

func impact()->float:
	return 2.32-.13*(tier-1)

func step(dt: float) -> void:
	elapsed=boss._st
	hit_lock=maxf(0,hit_lock-dt)
	var p: Vector2=boss.hero.global_position
	var r:=p.distance_to(center)
	var motion:=p.distance_to(previous)
	previous=p
	match key:
		"deadfall":
			if not lock:
				if r>8: axis=center.direction_to(p)
				mark=center+axis*118
				if center.direction_to(sites[0]).dot(axis)>.985: mark=sites[0]
				if elapsed>=impact()-.72:
					lock=true
					boss.combat.sfx("gong",.68)
			if lock and count==0:
				# The camera foreshortens blows along Y. Step with the free
				# knuckles and keep the grounded club head on the fracture.
				var step_in:=smoothstep(impact()-.41,impact(),elapsed)
				var aim:=center+Vector2(0,axis.y*85.)*step_in
				boss._try_move(aim-boss.global_position)
			if elapsed>=impact() and count==0:
				count=1
				boss.combat.explode(mark,GOLD,64.)
				boss.combat.ring(mark,76.,ink.e,.36,5.)
				boss.combat.trauma=.62
				boss.combat.sfx("crit",.65)
				var caught:bool=p.distance_to(mark)<70. and not boss.hero.invulnerable
				if caught: boss._hurt(boss.dmg*1.55,mark)
				miss=caught or mark.distance_to(sites[0])>46.
				if miss: resolve(false,false)
				else: boss.combat.number(mark,"STUCK",SAFE,true)
		"threefold":
			if count<3 and elapsed>=1.25+count*period():
				var dir:=axis.rotated((count-1)*.65)
				boss.combat.streaks(center,dir,325.,ink.e,12)
				for j in range(1,9):
					boss.combat.flames(center+dir*j*39.,31.,5,ink.e,.38)
				var along:float=(p-center).dot(dir)
				if along>=0 and along<325 and absf(dir.cross(p-center))<35. and not boss.hero.invulnerable:
					boss._hurt(boss.dmg*.85,center)
					miss=true
				count+=1
			if count==3 and elapsed>=1.64+2.*period(): resolve(not miss,false)
		"gaze":
			if elapsed>total-.9:
				var facing:Vector2=boss.hero._facing_vec()
				if facing.dot(center.direction_to(p))>.25: progress+=dt
				else: progress=0.
		"seal","verdict","ebb","lantern":
			var target:=moving() if key in ["ebb","lantern"] else sites[0]
			var inside:=p.distance_to(target)<40 and (key!="verdict" or motion<dt*18)
			progress=clampf(progress+(dt if inside else -dt*.65),0,2)
			if progress>=(1.3 if key=="lantern" else .84): resolve(true)
		"bell","roots","nest","crown","heartfire","regent","gnaw","tears","pearl":
			if count<need:
				var goal:=pearl(count) if key in ["tears","pearl"] else sites[count]
				if p.distance_to(goal)<30:
					_take(goal)
					if count==need and key not in ["heartfire","gnaw","regent"]: resolve(true)
		"oath":
			if elapsed>=1.75 and not lock:
				lock=true
				boss.combat.slash(center+Vector2.UP*32,axis,22,159,145,HOT,.28)
				miss=r<159 and (p-center).normalized().dot(axis)>.30 and not boss.hero.invulnerable
				if miss: resolve(false)
		"glass":
			if elapsed>1.2:
				for i in sites.size():
					if p.distance_to(sites[i])<26:
						resolve(i==true_index)
						break
		"quench","rod","wreck":
			if not lock:
				mark=p
				lock=elapsed>=total-(1.32 if key=="quench" else 1.04)
				if lock: boss.combat.telegraph(mark,61,total-elapsed)
		"mire","ice":
			if elapsed>=next and total-elapsed>1.08:
				next=elapsed+(1.10-.1*tier)
				hazards.append([p,elapsed+.89])
			for hazard in hazards:
				if elapsed>=hazard[1] and p.distance_to(hazard[0])<41:
					miss=true
					resolve(false)
					return
			if key=="mire": hazards=hazards.filter(func(h): return elapsed<h[1]+.3)
		"anchor","heart","maw":
			if key=="maw":
				if r>limit(): progress+=dt
				if progress>1.2: resolve(true)
				elif r>12 and elapsed>=next:
					boss.combat.shove_hero(p.direction_to(center)*31)
					next=elapsed+1.18
			elif count==0 and r>=limit():
				_take(p)
				if key=="anchor": resolve(true)
		"wind":
			if r>0 and elapsed>1 and elapsed>=next and total-elapsed>1.0:
				boss.combat.shove_hero(center.direction_to(p)*33)
				next=elapsed+1.25
		"pack","cinder":
			if elapsed>total*.55 and r<67: progress+=dt
			else: progress=0
			if progress>.52: resolve(true)
	queue_redraw()

func timeout() -> void:
	var p:Vector2=boss.hero.global_position
	match key:
		"deadfall": resolve(false,false)
		"threefold": resolve(not miss,false)
		"gaze":
			if progress<.55:
				boss.combat.shove_hero(Vector2.ZERO,2.6)
				boss.combat.burst(p,Color("aeaea3"),20,22,true)
			resolve(progress>=.55)
		"rod","wreck","quench":
			boss.combat.explode(mark,ink.e,65)
			boss.combat.trauma=minf(.85,boss.combat.trauma+.34)
			if p.distance_to(mark)<61: boss._hurt(boss.dmg*1.4,mark)
			resolve(mark.distance_to(sites[0])<=39 and p.distance_to(mark)>=61,false)
		"frost","wind":
			boss.combat.ring(center,240,ink.e,.45,16)
			resolve(p.distance_to(sites[1])<=36)
		"mire","ice": resolve(not miss)
		_: resolve(false)

func resolve(win: bool, punish:=true) -> void:
	if not live: return
	cancel()
	var c=boss.combat
	boss._cd=1
	boss._next=""
	if win:
		boss.poise=0
		boss.broken_t=2.8
		boss._to_state("stun")
		c.burst(center,SAFE,22,34,true)
		c.ring(center,102,SAFE,.36,6)
		c.number(center-Vector2(0,boss.body_h+16),"EXPOSED",SAFE,true)
		c.sfx("gong",1.18)
	else:
		if key in ["nest","ossuary","pack","gnaw"]: boss._call_kin(2)
		if key in ["tears","pearl","heart"]: boss.hp=minf(boss.hp_max,boss.hp+boss.hp_max*.05)
		c.ring(center,330,ink.e,.5,10)
		if punish and boss.hero.global_position.distance_to(center)<510: boss._hurt(boss.dmg*1.32,center)
		boss._to_state("recover")
	boss.combat.release_token(boss)

func rune(p: Vector2, r:float, dye: Color, fill:=0.0, symbol:=true) -> void:
	draw_circle(p,r,Color(dye,.14))
	draw_arc(p,r,0,TAU,48,Color(dye,.65),1.6)
	if fill>0: draw_arc(p,r-4,-PI/2,TAU*minf(1,fill)-PI/2,42,dye,3.5)
	for i in 4:
		var a:=PI*.5*i+elapsed*.9
		draw_arc(p,r+3,a,a+.35,6,dye,2)
	if symbol:
		var at:=p+Vector2(0,-7+sin(elapsed*4)*3)
		draw_texture_rect(crest,Rect2(at-Vector2(15,10),Vector2(30,21)),false)
		for i in 4:
			var h:=fposmod(i*.27+elapsed*.6,1)
			draw_rect(Rect2(at+Vector2(sin(i*4)*16,-26*h),Vector2.ONE*2),Color(dye,1-h))

func _draw() -> void:
	if not live: return
	var t:=elapsed/total
	var glow:Color=ink.e
	var core:=center-Vector2(0,boss.body_h*.6)
	var hero:Vector2=boss.hero.global_position
	match key:
		"deadfall":
			rune(sites[0],42,SAFE,1.-t)
			for j in 8:
				var a:=Vector2.from_angle(j*TAU/8.)
				var q:Vector2=sites[0]+a*20
				draw_line(sites[0],q,SAFE,2.)
				draw_line(q,q+a.rotated(.52)*16.,SAFE,1.7)
			if elapsed<impact():
				draw_line(center,mark,Color(HOT,.53),3.)
				rune(mark,70,HOT if lock else GOLD,elapsed/impact(),false)
			else:
				draw_arc(boss.global_position,42,0,TAU*clampf(1.-(elapsed-impact())/(total-impact()),0.,1.),38,SAFE,2.5)
				for j in 7:
					var ray:=Vector2.from_angle(j*.93)
					var split:=mark+ray*36.
					draw_line(mark,split,Color("140c16"),4.)
					draw_line(split,split+ray.rotated(.5)*27,Color("140c16"),3.)
		"threefold":
			for j in range(count,3):
				var dir:=axis.rotated((j-1)*.65)
				var across:=dir.orthogonal()*35
				var tip:=center+dir*325
				var shade:=HOT if j==count else GOLD
				draw_colored_polygon(PackedVector2Array([center-across,center+across,tip+across,tip-across]),Color(shade,.23 if j==count else .09))
				for side in [-1,1]: draw_line(center+across*side,tip+across*side,Color(shade,.75),2.)
				rune(tip,17,shade,clampf(1.+elapsed-(1.25+j*period()),0.,1.))
		"gaze":
			var safe:bool=boss.hero._facing_vec().dot(center.direction_to(hero))>.25
			var eye:=core-Vector2(0,88)
			var dye:=SAFE if safe else HOT
			draw_line(eye,hero-Vector2(0,35),Color(dye,.52),2.)
			rune(eye,33,dye,t)
			rune(hero,28,dye,progress/.55,false)
		"seal","verdict","ebb","lantern":
			var target:=moving() if key in ["ebb","lantern"] else sites[0]
			draw_dashed_line(center,target,Color(glow,.6),1.7,7)
			rune(target,40,SAFE,progress/(1.3 if key=="lantern" else .84))
		"tears","pearl":
			for i in range(count,need):
				var p:=pearl(i)
				draw_dashed_line(p,center,Color(glow,.6),1.8,8)
				rune(p,25 if i==count else 16,SAFE if i==count else glow)
		"nest","bell","crown","roots","heartfire","regent","gnaw","glass":
			for i in range(count,sites.size()):
				var active:=i==count
				if key=="glass": active=elapsed<1.2 and i==true_index
				if i>0 and key in ["bell","roots","heartfire","regent"]:
					draw_dashed_line(sites[i-1],sites[i],Color(glow,.64),2,8)
				rune(sites[i],28,SAFE if active else glow,1-t if active else 0.0)
		"rod","quench","wreck":
			rune(sites[0],39,SAFE,1-t)
			draw_dashed_line(core,mark,Color(HOT,.7),2,7)
			rune(mark,61,HOT,t,false)
			if lock:
				var head:=mark-Vector2(0,(1-t)*500)
				draw_line(head+Vector2.UP*65,head,glow,4)
				draw_texture_rect(crest,Rect2(head-Vector2(25,17),Vector2(50,34)),false)
		"frost","wind":
			var spine:=center.direction_to(sites[0])
			draw_line(sites[0],sites[1],Color(SAFE,.2),54)
			rune(sites[1],36,SAFE,1-t,false)
			var ice:=sites[0]
			draw_colored_polygon(PackedVector2Array([ice+Vector2(-18,0),ice+Vector2(1,-55),ice+Vector2(18,1),ice+Vector2(1,8)]),glow)
			draw_colored_polygon(PackedVector2Array([ice+Vector2(-18,0),ice+Vector2(1,-55),ice+Vector2(2,5)]),glow.lightened(.67))
			for i in 12:
				var q:=center+spine.rotated(sin(i*3.8)*.84)*fposmod(i*17+elapsed*93,85)
				draw_line(q,q+spine*11,Color(glow,.8),2)
		"oath":
			if not lock:
				draw_arc(center,159,axis.angle()-1.27,axis.angle()+1.27,42,HOT,4)
				for s in [-1,1]:
					draw_line(center,center+axis.rotated(s*1.27)*159,HOT,2)
			else: rune(center,42,SAFE)
		"flank":
			draw_arc(center,61,axis.angle()-1.86,axis.angle()+1.86,36,HOT,7)
			draw_arc(center,61,axis.angle()+1.86,axis.angle()+TAU-1.86,36,SAFE,6)
			rune(center-axis*53,17,SAFE)
		"mire","ice":
			for h in hazards:
				rune(h[0],41,HOT if elapsed<h[1] else glow,1-(h[1]-elapsed),false)
				if elapsed>=h[1]: draw_circle(h[0],41,Color(glow,.36))
		"maw","anchor","heart":
			if count==0:
				draw_arc(center,limit(),0,TAU,80,HOT,3)
				var tension:=hero.distance_to(center)/maxf(1,limit())
				for i in 13:
					var link:=core.lerp(hero-Vector2(0,20),float(i)/12)
					draw_arc(link,4,0,TAU,7,glow.lerp(SAFE,clampf(tension,0,1)),2)
		"cinder","pack":
			rune(center,67,SAFE if t>.55 else GOLD,progress/.52,false)
			for i in 9:
				var p:=center+Vector2.from_angle(TAU*i/9+t*2)*(172-100*t)
				rune(p,17,HOT)
		"briar","duel","ossuary":
			if key=="briar": draw_arc(center,79,0,TAU,48,SAFE,3)
			for i in need-count:
				var a:=TAU*i/need+elapsed*2
				rune(core+Vector2(cos(a)*48,sin(a)*21),14,glow)
