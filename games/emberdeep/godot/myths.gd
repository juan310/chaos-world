extends RefCounted
const Art=preload("res://myth_art.gd")
const NAMES=["Ossur the Barrow King","Cerberus of the Cinders","Stheno the Unblinking"]
const HALLS=["Knucklebone Catacombs","The Threefold Pyre","The Marble Orchard"]
const LEVEL=[18,27,35]
const REGION=[3,4,7]
const HUES=["56ffda","ff9638","c5ff51"]
const HOST=["knight","wolf","lich"]
const PRIZE=["The Giant's Knuckle","Threefold Ember","Eye of Stheno"]
const STORY=[
	["They buried a king beneath the mountain. He stole the bones of a hundred apes to dig his way back out.","When he raises that club, lure him towards the cracked stone. Wait for his swing to lock, then dodge."],
	["I count three sets of teeth on this gate and only one chain. Whatever was holding the hound here has snapped.","Three heads. Three breaths. Each strip of flame comes alive in turn. Slip between them."],
	["Those marble trees are people. I can still see their footprints in the moss.","When the eye opens, turn your back until the green light fades. Even a glance can turn you to stone."]]
const DECKS=[
	[["slam","sweep","charge"],["pull"],["rain","doom"]],
	[["breath","charge","fan"],["pools","sweep"],["spiral","doom"]],
	[["fan","pools","blink"],["pull","spiral"],["cross","doom"]]]
const RULES={
	"deadfall":["Shatter the club","Stand on the fracture, then dodge when the ring locks",3.7],
	"threefold":["Three breaths","Cross each lane after its jaws snap",4.25],
	"gaze":["Stone gaze","Face away while the eye is open",4.05]}

static func crown(i:int)->Dictionary:
	return {"name":NAMES[i],"kind":HOST[i],"myth":i,"col":Color(HUES[i]),"size":[2.8,2.15,1.92][i],
		"hp":[1.65,1.52,1.45][i],"dmg":[1.42,1.29,1.27][i],"speed":[69,104,76][i],"cd":[1.48,1.19,1.22][i],
		"moves":DECKS[i],"doom":["BURIAL","HELLMOUTH","STONE GARDEN"][i],"kin":false,
		"cries":[["The dead rise with me!","I will bury the sun!"],["The second collar breaks!","The last chain melts away!"],["Such pretty eyes.","Hold still, little statue."]][i]}

static func spoils(i:int,lv:int)->Dictionary:
	var mod:Dictionary=[{"hp":95,"dmg":.19},{"crit":.085,"critx":.47},{"ember":.32,"harm":.1}][i]
	return {"slot":"charm","name":PRIZE[i],"lv":lv,"r":4,"sock":2,"value":700+300*i,"aff":mod.duplicate()}

static func hunt(p,i:int):
	if i<0 or i>=3 or p.main.indoors() or p.combat.level<LEVEL[i]: return
	p.main._enter_dungeon([p.hero.global_position-Vector2(0,40),0,0,0,{"name":HALLS[i],"kind":"crypt" if i==0 else "dungeon","myth":i}])

static func menu(p):
	var opts:=[]
	for i in 3:
		var label:="Rematch" if p.cleared.has(HALLS[i]) else "Hunt"
		if p.combat.level<LEVEL[i]: label="Locked"
		opts.append(["%s  ·  Lv %d  ·  %s  ·  %s"%[label,LEVEL[i],NAMES[i],PRIZE[i]],0,p.combat.level>=LEVEL[i],"call",hunt.bind(p,i)])
	opts.append(["Back",0,true,"call",p.travel_menu])
	p._open("Myth Hunts   ·   Legendary charms",opts)

static func scene(f,d)->bool:
	var i:int=d.myth
	var id:="myth%d_"%i
	if d.cleared:
		return f.begin(id+"victory",[
			["light",["Listen to all those bones settling. Each one can finally go back to its own grave.","The gates are shut. Look beneath that collar. Three sparks, still beating like a heart.","There. A leaf just unfolded. Give them time, Aurel. It's a long way back from stone."][i],"Take the charm."]])
	if f.begin(id+"entry",[["light",STORY[i][0],"How do I fight it?"],["light",STORY[i][1],"Find the Keybearer."]]): return true
	if d.has_key and d._room_of(Vector2i((f.m.hero.global_position-d.position)/d.T)) in [1,d.last_hall]:
		return f.begin(id+"gate",[["lord",["Another little skeleton, still wearing its skin. Come closer. I could use your hands.","One throat for your name. One for your shadow. One for the light you carry.","The last one who came this far makes a very fine fountain."][i],"Face "+NAMES[i].get_slice(" ",0)+"."]])
	return false

static func court(d):
	var c:Node2D=d._floor
	var origin:Vector2=d.room_centre(1)
	var ink:=Color(HUES[d.myth])
	var rift=preload("res://rift.gd")
	var rune:String=Art.SIGILS[Art.MODELS[d.myth][3]]
	for j in 2:
		c.draw_arc(origin,173.+j*19.,0,TAU,80,Color(ink,.32),2.)
	for j in 16:
		var angle:=j*TAU/16
		var p:=origin+Vector2.from_angle(angle)*182
		c.draw_set_transform(p,angle+PI/2)
		var y:=-6
		for line in rune.split(" "):
			for x in line.length():
				if line[x]!=".":
					for side in [-1,1]:
						c.draw_rect(Rect2((x-4.5)*side*2.,y,2.,2.),Color(ink,.53))
			y+=2
	c.draw_set_transform(Vector2.ZERO)
	var r:Rect2i=d.rooms[1]
	for side in [-1,1]:
		for j in 3:
			var p:=origin+Vector2(side*(86+j*99),-r.size.y*16.+12)
			var art:Texture2D=rift.tile("GROVES",[14,1,5][d.myth])
			c.draw_texture_rect(art,Rect2(p-Vector2(47,93),Vector2(94,94)),false)
