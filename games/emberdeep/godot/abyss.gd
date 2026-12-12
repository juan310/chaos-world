extends RefCounted
# Six stolen hours of sunlight. Their jailer wears the night between them.
const Mark=preload("res://hellbound.gd")
const Levels=[40,43,46,49,52,56,60]
const Places=["The Furnace March","Cathedral of Tides","The Thorn Maw","Palace of Still Glass","The Sun Engine","Belfry of Blood","The Hollow Eclipse"]
const Lords=["Varruk the Crucible","Neris of the Undertow","Ossik the Hollow","Ilyra of Still Glass","Orasan the False Sun","Vael the Last Toll","Azrath the Unlit"]
const Flames=["ff7228","22efeb","b4ff3b","91baff","ffc350","ff325e","d065ff"]
const Floors=["91483e","27667f","486737","5d6498","997246","863348","643e86"]
const Districts=[
	["Slag Docks","Chain Foundry","Citadel of Coals"],
	["Flooded Quay","Sunken Cloister","Choir of Salt"],
	["Orchid Road","Ossuary Garden","Vault of Teeth"],
	["Mirror Steps","Aurora Prison","Crystal Spire"],
	["Cloud Arcade","Pendulum Cells","Solar Orrery"],
	["Red Aqueduct","Hanging Gaol","Carillon Keep"],
	["Fallen Sky","Graves of Stars","Throne of Night"]]
const Stories=[
	"I hammered the first hour of dawn into these chains. Break them if you can.",
	"Every bell that sank still rings here. Listen under the tide.",
	"The third hour feeds my orchard. So will you.",
	"In one mirror dawn survived. Which one did you see?",
	"Your goddess was late. I built the world a better sun.",
	"Six bells called the night. The seventh will bury you.",
	"You brought all six hours back to me. Now watch them go dark."]
const Moves=[
	[["slam","sweep","pools"],["charge","rain"],["pull","doom"]],
	[["fan","pull","sweep"],["pools","spiral"],["blink","doom"]],
	[["charge","breath","summon"],["slam","pools"],["pull","sweep","doom"]],
	[["blink","cross","fan"],["charge","nova"],["spiral","doom"]],
	[["cross","rain","nova"],["spiral","breath"],["pull","doom"]],
	[["summon","blink","fan"],["sweep","pull","rain"],["cross","doom"]],
	[["slam","blink","nova","sweep"],["pull","rain","cross"],["spiral","charge","doom"]]]
const Host=["knight","lich","wolf","knight","gargoyle","lich","knight"]
const Gear=[
	["arms","Crucible Gauntlets",{"hp":90,"dmg":.22,"critx":.25}],
	["legs","Undertow Greaves",{"hp":180,"harm":.06,"ember":.15}],
	["waist","Thornheart Coil",{"hp":120,"crit":.065,"dmg":.18}],
	["cloak","Stillglass Mantle",{"hp":155,"harm":.06,"critx":.42}],
	["charm","Sunwheel Gorget",{"hp":110,"crit":.12,"ember":.35}],
	["armour","Bloodbell Cuirass",{"hp":550,"harm":.12,"dmg":.25}],
	["helmet","Crown of the Unlit",{"hp":225,"crit":.08,"critx":.6,"dmg":.31}]]

static func crown(i:int)->Dictionary:
	var d:={"name":Lords[i],"kind":Host[i],"col":Color(Flames[i]),"size":2.25 if i!=6 else 2.65,
		"hp":1.75+.092*i+(.6 if i==6 else 0.),"dmg":1.33+.08*i,"speed":78+i*2,"cd":1.14-i*.049,
		"moves":Moves[i],"doom":["MELTDOWN","KING TIDE","RAVENOUS BLOOM","SHATTER","HIGH NOON","DEATH KNELL","TOTAL ECLIPSE"][i],
		"cries":[Stories[i],"The seal on "+str(Gear[i][1])+" is breaking!"]}
	if i==3: d.chill=1.3
	return d

static func prize(i:int)->Dictionary:
	return {"slot":Gear[i][0],"name":Gear[i][1],"aff":Gear[i][2].duplicate(),"r":4,"lv":Levels[i],"sock":2,"seal":i,"value":1800+i*200}

static func unlocked(p,i:int)->bool:
	if i<0 or i>=7 or p.combat.level<Levels[i]: return false
	if i==6:
		for j in 6:
			if not p.cleared.has(Places[j]): return false
	return true

static func gate(p,i:int):
	if not unlocked(p,i) or p.main.indoors(): return
	p.main._enter_dungeon([p.hero.global_position-Vector2(0,40),0,0,0,{"name":Places[i],"kind":"dungeon","abyss":i}])

static func buy(p):
	var it:=whip(int(p.combat.level))
	p.loot.give(it,p.hero.global_position)
	p._say("Chain Whip   •   Equip in Bag or claim from Cache. Aim straight for a long, narrow strike.")
	p.save_game()

static func whip(lv:int)->Dictionary:
	return {"slot":"weapon","name":"Dawn Chain Whip","lv":lv,"r":2,"aff":{"dmg":.12+.008*lv,"ember":.08},"sock":1,"value":20,"unique_hunt":true}

static func menu(p):
	var opts:=[]
	var cost:int=55+5*p.combat.level
	opts.append(["Dawn Chain Whip   ·   %d gold   ·   long reach"%cost,cost,true,"call",buy.bind(p)])
	for i in 7:
		var ready:=unlocked(p,i)
		var badge:="Rematch" if p.cleared.has(Places[i]) else ("Enter" if ready else "Locked")
		if i==6 and not ready: badge="Win six first"
		opts.append(["%s   Lv %d   %s   ·   %s"%[badge,Levels[i],Places[i],Gear[i][1]],0,ready,"call",gate.bind(p,i)])
	opts.append(["Back",0,true,"call",p.travel_menu])
	p._open("Demon Gates   ·   %d/7 seals worn"%p.loot.seal_count(),opts)

# A stable draw per eligible overworld spawn and day. Walking out of view
# doesn't turn an ordinary monster into a rare one by repeated loading.
static func hunt(pos:Vector2,day:int,lv:int)->int:
	if lv<12: return -1
	var ticket:=posmod(hash(Vector3i(int(pos.x),int(pos.y),day)),600)
	return ticket if ticket<3 else -1

static func bounty(p,e):
	var k:int=e.get_meta("infernal_hunt")
	var it:Dictionary=p.loot.make(int(e.level),"big",["weapon","armour","charm"][k],4)
	it.unique_hunt=true
	it.aff.hp=it.aff.get("hp",0)+2*int(e.level)
	it.name=["Ravager Whip","Drowned Plate","Ravel's Eye"][k]
	p.loot.give(it,e.global_position)
	p._banner("RARE HUNT",it.name+"   ·   Legendary")

# Each row is a landing at a new elevation. Ends are connected by a
# northbound bridge. Two optional side treasuries and a prison per keep.
const ROUTES=[
	[1,5,2,4,1,5,3],
	[5,2,4,1,5,2,3,1],
	[1,3,5,2,1,4,2,5],
	[5,1,3,5,1,3,1,4],
	[1,4,2,5,1,3,5,2,3],
	[5,3,4,1,5,3,1,4,2],
	[1,5,1,4,2,5,1,3,5,2]]
static func carve(d):
	var route:Array=ROUTES[d.domain]
	d.W=154
	d.H=route.size()*22+24
	d.grid.resize(d.W*d.H)
	d.grid.fill(0)
	d.rooms.clear()
	var sign_x:=1 if route[0]==1 else -1
	var foot:=Vector2i(77+(route[0]-3)*22,d.H-10)
	d.rooms.append(Rect2i(foot-Vector2i(4,3),Vector2i(9,7)))
	d.rooms.append(Rect2i(77+(route.back()-3)*22-10,4,21,16))
	var forks:=[]
	for row in range(1,route.size()):
		var xdir:=signi(route[row]-route[row-1])
		for col in range(route[row-1],route[row]+xdir,xdir):
			var center:=Vector2i(77+(col-3)*22,d.H-10-row*22)
			var dims:Vector2i=[Vector2i(15,11),Vector2i(11,15),Vector2i(17,13),Vector2i(11,9),Vector2i(13,13)][(col+row+d.domain)%5]
			if d.rooms.size()==6: dims=Vector2i(17,15)
			if col==route[row] and row%2==1:
				forks.append([d.rooms.size(),center+Vector2i(21*xdir,0)])
			d.rooms.append(Rect2i(center-dims/2,dims))
	d.last_hall=d.rooms.size()-1
	# Put the stair on a separate island to one side of the causeway.
	d.rooms[0].position.x-=sign_x*20
	for fork in forks:
		d.vaults.append(d.rooms.size())
		d.rooms.append(Rect2i(fork[1]-Vector2i(5,4),Vector2i(11,9)))
	for r in d.rooms:
		for y in range(r.position.y,r.end.y):
			for x in range(r.position.x,r.end.x): d._dig(x,y)
	d._passage(d._mid(0),foot)
	d._passage(foot,d._mid(2))
	for i in range(2,d.last_hall): d._passage(d._mid(i),d._mid(i+1))
	d._passage(d._mid(d.last_hall),d._mid(1))
	for j in forks.size(): d._passage(d._mid(forks[j][0]),d._mid(d.vaults[j]))
	d.door_col=d._mid(0).x
	for y in range(d.rooms[0].end.y,d.rooms[0].end.y+3):
		for x in range(d.door_col-1,d.door_col+2): d._dig(x,y)
