extends RefCounted
# One letter per pixel. Parts are drawn back to front. Frames 0..3 cycle,
# then 4 wind-up, 5 impact and 6 release. Face right at rest.
const IDS:=["lanternmoth","saltspine","kilnhorn","crownwraith"]
const INK:={"#":"131022","a":"29203b","b":"483259","p":"824082","v":"cf609e","s":"ffa7b5",
	"g":"155364","t":"218482","l":"71dba1","m":"cdffaf","w":"fffbe1",
	"r":"7f2830","c":"bd4332","o":"f17a32","y":"ffcc55","f":"fff795",
	"d":"39456a","e":"617da2","i":"8fc7e5","u":"c9fafa","h":"b68461","k":"edcd91"}
const MOTH_WING=[
	".......###","....###lmw#","..##gtlmmw#",".#gttgggl#",".#tg#a#tl#","#gta#ya#g#","#gt#fyr#g#","#gta#r#g#","#atggtg#","#agglt#",".#dllg#",".#g#tg#","..#.#l#",".....#"]
const MOTH_LOW=[
	"....####","..##glmt#",".#ttgttlm#","#gt#ra#tl#","#ta#yf#gl#","#tg#oya#g#",".#gt##gt#","..#tagtg#","...#alg#","....#tg#",".....#l#","......#"]
const MOTH_BODY=[
	"#.......#",".#s...s#","..#v.v#","..#aba#",".#kg#gk#",".#mw#wm#","..#gkg#",".#hkfkh#",".#abha#","..#yo#","..#fw#","..#ym#","...##"]
const SALT_SHELL=[
	"........##","....##.#u#","....#u#ii###","....#iiiueeu#","..##iuuuiied#",".#uieuwwuiee#",".#ieuweeduid#","#ueuwedaeuid#","#ieuwedeuied#","#deiuuuuieed#",".#deiieeddba#",".#abddddba##","..########"]
const CRAB=[
	".....##..##","....#yw##yw#","...#rccrrcc#","..#orhhkkhcr#",".#orccorrccr#","#rcra#kkk#ra#",".#aa#ahhh#a#","..#########"]
const PINCH=[
	"..###..##",".#yo#.#y#","#yoc##oc#","#ocr#cc#","#occoor#",".#cccr#","..#rr#","...##"]
const OPEN_CLAW=[
	"..######",".#yooock#","#oocr###","#ocr#","#occ#..##",".#ccooooh#","..#rrccc#","...#####"]
const SHELL=[
	".......##","......#yy#..#","....##yoy###y#","...#oyyooyyyy#","..#oycooroyoc#",".#ycr#oc#cocrr#",".#or#ayr#ro#ar#","#cr#abocaro#ab#","#raabdcoabr#ba#","#aabddroyaba#r#",".#baabccoocrr#","..####rr####"]
const RAM=[
	".........##","........#f#",".......#fy#","....###yy#","..##ddhy#",".#dooohr#","#ab#wfyra#","#ddbrraaa#",".#abdhkh#","..######"]
const MASK=[
	"#....#....#","#y..#f#..y#","#yo.#y#.oy#",".#yoyyyoy#",".#hyvfvyk#",".#ab###ba#","#b#deded#b#","#a#wiaiw#a#","#a#u#a#u#a#",".#a#iui#a#",".#pa#i#ap#","..#psvsp#","...#bpb#"]
const MANTLE=[
	".....#####","...##vsssv##","..#bppvyvppb#",".#pvb##f##bvp#","#pspa#uyu#apsp#","#p#aab#i#baa#p#",".#abpba#abpba#",".#abvpa#apvba#","#abpspbabpspba#","#apspba#abpspa#","#ap#ba#.#ab#pa#","#b.#aa#.#ba#.b#",".#.#b#...#b#.#","...##.....##"]
const FIRE=["...#","..#y#",".#yo##","#ofyo#","#yfwy#",".#fy#","..##"]
const FOOT=["#d#",".#a#",".#bh#","..###"]
const STEP=["..#b#",".#a#","#bh#","###"]
static var cache:Dictionary={}

static func stamp(pic:Image,rows:Array,x:int,y:int,mirror:=false):
	for j in rows.size():
		var line:String=rows[j]
		for k in line.length():
			var pixel:=line[k]
			if INK.has(pixel):
				pic.set_pixel(x+(-k if mirror else k),y+j,Color(INK[pixel]))

static func paint(id:String,n:int)->Image:
	var pic:=Image.create(36,28,false,Image.FORMAT_RGBA8)
	var rise:int=[0,-1,0,1,-2,1,0][n]
	var push:int=[0,0,0,0,-2,3,1][n]
	match id:
		"lanternmoth":
			var open:=n in [0,1,4,6]
			var y:int=[6,2,8,13,1,13,7][n]
			var root:=15+push
			for dir in [-1,1]:
				stamp(pic,MOTH_WING if open else MOTH_LOW,root+dir*3,y,dir<0)
			stamp(pic,["#gggaggg#","#ttaaatt#"],root-4,13+rise)
			stamp(pic,MOTH_BODY,root-4,8+rise)
		"saltspine":
			var lift:int=[0,-1,0,-1,1,-4,-1][n]
			for leg in 3:
				var step:bool=n<4 and (n+leg)%2==1
				stamp(pic,STEP if step else FOOT,9+5*leg,23-(1 if step else 0)+mini(0,lift))
			stamp(pic,[".###........###","#crr########rrc#",".#rraaaaaaarrc#","..###########"],10+push,18+lift)
			if n==4: stamp(pic,[".#cc#",".#cr#","#cr#","#ar#"],20,15)
			stamp(pic,SALT_SHELL,7+push,6+lift)
			stamp(pic,CRAB,10+push,16+lift)
			stamp(pic,PINCH,11+push,15+lift,true)
			stamp(pic,OPEN_CLAW if n in [4,5] else PINCH,20+push,9 if n==4 else 14+lift)
		"kilnhorn":
			for leg in 3:
				var step:bool=n<4 and (n+leg)%2==1
				stamp(pic,STEP if step else FOOT,7+6*leg,23-(1 if step else 0))
			stamp(pic,[".#############","#abhhbaabbhaba#","#abbbbbaabbbba#",".#a#aa#aa#aa##"],6+push,20)
			stamp(pic,SHELL,5+push,11+mini(0,rise))
			stamp(pic,RAM,17+push,14+rise)
		"crownwraith":
			stamp(pic,MANTLE,10+push,12+rise)
			stamp(pic,MASK,13+push,2+rise)
			for side in [-1,1]:
				var x:int=15+push+side*(8 if n!=5 else 4)
				stamp(pic,FIRE,x,4 if n==4 else 11+side*rise)
	return pic

static func frames(id:String)->Array:
	if not cache.has(id):
		var poses:=[]
		for n in 7: poses.append(ImageTexture.create_from_image(paint(id,n)))
		cache[id]=poses
	return cache[id]
