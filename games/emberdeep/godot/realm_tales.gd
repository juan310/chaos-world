extends RefCounted
const A=preload("res://abyss.gd")
const View=preload("res://abyss_view.gd")
# Title, witness, the lord's public promise, testimony, optional tactical memory,
# last offer at the throne, Aurel's answer, the first sound after the fall.
const TALES=[
	["The Last Shift","Talla • Foundry hand",
	"Feed me one morning and I will keep the sea of fire from your children's beds.",
	"I was eight when he put me on the bellows. The river cooled years ago. He kept us here making chains for the next town.",
	"He fears the cooling vent. Stand over it until he raises the hammer, then get out of the way.",
	"Your hands have held a blade all your life. Tell me, Aurel, who forged it?",
	"A girl who should have been outside playing. Open the doors, Varruk.",
	"Listen. That's the end-of-shift whistle. I always wondered what it sounded like. Come on, little ones. We're going outside."],
	["A Song in a Shell","Nim • Ferryman",
	"Give me the second hour. No mother on these shores will ever hear the sea take her child again.",
	"She took our voices. My boy went overboard and I couldn't call for help. All I could do was throw him this pearl.",
	"Follow the pearl. Inside its light even the strongest current can't drag you under. Keep moving with it.",
	"Do you know what the drowned ask for? A little quiet.",
	"Then let them ask me themselves. Give them back their voices.",
	"Someone's singing the counting song on the other bank. He's getting the words wrong. That's my boy. Hold this rope!"],
	["An Orchard of Names","Sen • Seed keeper",
	"Plant your dead beneath my trees. In the third hour they will speak again.",
	"I buried my sister here. Every fruit says my name in her voice. Yesterday one begged me to bring it somebody living.",
	"The roots drink through their pale tips. Run across each tip before it slips back underground.",
	"One bite. You could hear the name you bore before the goddess brought you back.",
	"I'd rather hear what Sen's sister had to say before you took her.",
	"The last fruit split. Inside was a note in her hand. 'You always overwater the beans.' Oh, I missed her."],
	["The Thaw","Eris • Glassblower",
	"I have saved one perfect morning in glass. No one inside it will grow old.",
	"My wife is on the other side of that pane. Every morning she lifts a cup to her lips. In forty years she's never had a sip.",
	"Watch the first mirror to flash. That's the true one. The others only copy it.",
	"Break my fourth hour and all those years will catch up to them. Are you willing to do that?",
	"She scratched a word into the glass with her ring. It says 'yes'.",
	"Her hair went silver all at once. Then she spat out the tea. Of course it was cold. We're making a fresh pot."],
	["The Borrowed Sun","Tev • Clockmaker",
	"My sun never sets. Beneath it there will be bread for every hungry mouth.",
	"He sold us daylight by the minute. When our money ran out he took time off our lives. My little brother is older than I am.",
	"His scales weigh the years you owe. Stand still on them until the verdict falls. Moving starts it over.",
	"Look out there. A thousand fields of gold. Will you let them starve for the sake of an hour?",
	"Your wheat has turned to brass. Let the fifth hour go. These fields need rain.",
	"A drop on the back of my hand. And another. My brother's laughing. He's forgotten how to close an umbrella."],
	["The Empty Bell","Ro • Bell captain",
	"At the sixth hour I will ring once for every soul we lost. Until then, keep watch.",
	"We gave him a list of our dead. He added the living. Every time a bell rings, another house goes dark.",
	"Echo the bells in the order he rings them. It sends the toll back up the rope.",
	"The next name is yours. It has been on this list since the day you died.",
	"Ring it. I've got a whole town waiting to answer.",
	"Every window just lit up. They're calling names from door to door. This time I'm crossing them off."],
	["The Hour Between","Aurel • A former life",
	"You carried six hours through the dark. Come home, lantern bearer. You have done exactly as I asked.",
	"I was you. The first time we stood here, I begged him for one more night with the people I'd lost. He split the dawn in six.",
	"The seals close over his eye. Break them first. When it opens, strike before the dark knits back together.",
	"Leave the lantern here. I can give you that night again. Every face, every voice, just as you remember.",
	"I'll remember them in the morning.",
	"Six little flames, all burning in the same lantern. I thought we'd disappear when the sun came up. I can still feel its warmth."]]

static func check(f,d)->bool:
	var i:int=d.domain
	var t:Array=TALES[i]
	var k:="rift%d_"%i
	var local:Vector2=f.m.hero.global_position-d.global_position
	if d.kind=="realm" and not (f.m.play.cleared.has(A.Places[i]) and f.known(k+"throne") and not f.known(k+"dawn")):
		if f.begin(k+"arrival",[
			["voice",t[2],"Who said that?"],
			["light","That was "+A.Lords[i]+". Someone left a memory in the blue stone. Find it to open the castle.","Follow the blue mark."]]): return true
		if local.distance_to(d.room_centre(2))<84.:
			return f.begin(k+"witness",[
				["echo",t[3],"I'll face the lord.","How can I win?",["echo",t[4],"I'll remember."]],
				["light","The gate is open. Follow the red mark to "+A.Places[i]+". Inside, find the Keybearer.","To the castle."]])
	elif d.cleared or d.kind=="realm":
		return f.begin(k+"dawn",[
			["echo",t[7],"Raise the lantern."],
			["light",("The six stolen hours belong to the world again." if i==6 else "One more hour burns free.")+" The "+A.Gear[i][1]+" is yours.","Carry the light."]])
	elif d.has_key and d._room_of(Vector2i(local/d.T)) in [1,d.last_hall] and is_instance_valid(d.boss):
		return f.begin(k+"throne",[["lord",t[5],"Answer."],["hero",t[6],"Fight."]])
	return false

static func backdrop(f):
	var i:int=f.m._dun.domain
	var u:Control=f.ui
	var vp:=u.size
	var img:=View.panel(i)
	var c:=Color(A.Flames[i]).lightened(.45)
	var sec:float=f.elapsed
	var zoom:=maxf(vp.x/img.get_width(),vp.y/img.get_height())*(1.+.075*(1.-exp(-sec*.23)))
	var sz:=img.get_size()*zoom
	var offset:=(vp-sz)*.5
	u.draw_texture_rect(img,Rect2(offset,sz),false)
	var end:bool=f.key.ends_with("_dawn")
	u.draw_rect(Rect2(Vector2.ZERO,vp),Color("ffcd6d30") if end else Color("100b2f36"))
	for j in 65:
		var p:=Vector2(fposmod(j*353.+sin(sec+j)*14.,vp.x),fposmod(j*97.-sec*(11+j%32),vp.y))
		u.draw_circle(p,1.+j%3,Color(c,.5+.34*sin(j+sec*2.)))
	var font:=ThemeDB.fallback_font
	u.draw_rect(Rect2(0,0,vp.x,95),Color("0b0716e9"))
	u.draw_rect(Rect2(0,94,vp.x,2),c)
	u.draw_string(font,Vector2(0,33),A.Places[i].to_upper(),HORIZONTAL_ALIGNMENT_CENTER,vp.x,19,c)
	u.draw_string(font,Vector2(0,76),TALES[i][0],HORIZONTAL_ALIGNMENT_CENTER,vp.x,37,Color("fff4d7"))
