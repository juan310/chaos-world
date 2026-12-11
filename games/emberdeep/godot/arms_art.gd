extends RefCounted
## Drawn on the 62x17 combat grid. Each motif has its own origin and tip.
## X is ink, h/s/m are metal values, g and b brass, v is the rarity stone.
const METAL := {"x":"191521","h":"fffbea","s":"becfdf","m":"7284a4","p":"3a425f","g":"ffcd65","b":"aa5a32","w":"87472f","t":"57283a","f":"fff99e","o":"ff752b","r":"c62c29","a":"56fff5","u":"994dcc"}
const HEAD := {
"dawn":[7,0,36,[
	"g","hg","bhg...h",".bhg.ghh","..ghhghhhh........h",
	"..bgfhggfhhhhhhhhhhhhhhhhh","..ghggffffffffffffffffffhhhhh",
	".ghfgbbbgggggggoooggggggggghh","gfhhfghhfffofffofffoffffgggghh",
	".bgfgbbbgggggggoooggggggggghh","..bggooooooooooooooooooffhhhh",
	"..bgfhggfhhhhhhhhhhhhhhhhh","..ghhghhhh........h",".bhg.ghh","bhg...h","gg","g"]],
"tempest":[35,0,59,[
	"...h","...shh............h","....sash........hah",
	".....hhaah....haash","..h...shahhhhaahmp","..hsh..paahhahpppmhh",
	".shshhahppaaapmmsshahh","gppmsssaahhhahhhhaaaahh",
	"gvvpaaahhaaaahaaahhaaaahh","bppmshhhahpppmssssshh",
	"..hshmphaapmmhhh","...s..hmahhhs",".....haahh","....hah","...shh","...h"]],
"eclipse":[23,0,40,[
	"........h......h",".......sh.....sm","..h....phh..hhmp","..mh...pmuhhmup",
	"..pmhhhmuuuuup","...pmuhuppppumph","..hpsuupphuuppumsh","ggbppumphahauppug",
	"guvvghuphahahpuugh","bgppmuupphuuppumsh","..pmuhmuppppumph",
	"..mh...pmuuuup","..h....mmuhhmup",".......phh..hhmp",".......sh.....sm","........h......h"]],
"sword":[8,2,36,[
	"g","hg","bgb",".bgsh","..ghshhhhhhhhhhhhhhhhhhh",
	".gghsssssssssssssssssssssh","gvgbmppvmmmmmmmmmmmmmsssshshh",
	".bgmsmmmmmmmmmmmmmmmmmmmms","..bgssssssssssssssssssss",
	".bgpm","bgb","gg","b"]],
"falchion":[8,3,35,[
	"g..................hhhhhhh","sg.............hhhhsmmmsh","bg.........hhhhssmmpmmsh",
	".gghhhhhhhhssmmppppmmssh","..gsssmmpmmppttmmmmmssssh","gvgbpvgmmsssssssssssssssssh",
	".bgmssssssssssssssssssssshhh","..bggmmmmmsssssssssshhhhh",
	".bggbhhhhhhhhhhhhhhh","bg","g"]],
"dagger":[7,3,25,[
	".g","ghg",".bg..sh","..gghhhhhhhhhhh",".bghssmmmmmssssh",
	"gvgbmvpppmmmmmmsshh",".bgmsmmsssssssssh","..bgghhhhhhhhh",
	".bg..pm","gg","b"]],
"axe":[21,1,36,[
	"....hhhhhhhh....",".hhhsssssssshhh.","hhssmppmmppmsshh","hsmpssssssspmssh",
	".hmpmmpgggmpmmh",".smpppgsvsgppms","..pmmgbhvgbmmp","....phgggggmp",
	".....pbbgbbp","......pmsmp",".....pmsvsm",".....hssssh","....hmmmmmmh","....pppppppp"]],
"mace":[24,1,40,[
	".......sh","......shsm","..h...sghm...h","..sshhmgbmhhss","..hsmppgppmssh",
	".xgmmgshhhgmmp","xgshgsshvssgggs","xvvgbmvvhvvmbggsh","xbgmgmsvvsmgmmh",".pbmpgsssmgmmp",
	"..pmmppgppmmmp","..mmppmgpmppmm","..s...mgpm...s","......mspm",".......mp"]],
"warpick":[26,1,38,[
	".........shhh",".......hhssm",".....hssmm","....hssmm","...hssmp","..ghsmp",
	".xbgssgbp","ggpvggvgp","..bgppgb","...xmmmp","..bhhhhsg","..gsmmsmb","..hsssssh","..pmmmmmp"]],
"glaive":[36,2,59,[
	"...g............h","...gh........hhs","...gshh...hhhssh","...bgsshhhsssmsmhh",
	".ggbgmmmssmmpmmmsshh","gghghssvvppppmmssssshh","bvbgpvgggvmmmmmsssshsshh",
	"bbgbmppppppppmmmssshh","..gshsssssssssshhhh","..gsphhhhhhhhh","..bgh","..g"]],
"staff":[39,0,54,[
	"..........g","......gg..hg",".....ghsg.bbg","....gh..gg..b","...gh..gvvg..g",
	"..bg..gvoovg.g","..gsg.vvffov.sg","ggshg.voffov.gg","gvgbg.vvffvv.bgb","bbgsg.voofov.bg",
	"..bg..gvvovg.g","..bg...bvvb..g","...bg...gg..b","....bg..gg.gb",".....bggb.bb","......bb..gb",".........b"]],
"bow":[1,0,24,[
	"gg","hsghh","s.bwbggh","s...bbtgg","s.....btgg","s......bwg","s.....gwwbg",
	"s...bwwg...........hsh","s...bgbgmmmmmmmmmmmssshh","s...bwwg...........psp","s.....gwwbg","s......bwg",
	"s.....btgg","s...bbtgg","s.bwbggh","msghh","gb"]],
"ashbringer":[8,0,36,[
	"..g","..gg.........o","..hfg.......fo........o","g..gfg....offo....o..fo",
	"gg.bohhhhoffohhhhoffofohh",".ghggfffffooooooffooffffffh","..gfooorroorrrooorrooooooofh",
	".ggghbpppggbpppggbpppggoooof","gofgxfffbrrfffrrofffrrrrooofh",
	".bgohppggbpppggbpppggooooofh","..bgroorrrroooorrooooofffh",
	".ggbofffffooooooffffffffh","gb.bogghhhhhhhhhhhhhhh","b..gb....ro....r","..gg......r","..b"]],
"gloamcleaver":[20,0,36,[
	"h...............h","hsh...........hsh","hssshh.....hhsssh","shmummhhhhhmmumhs","hmpuppumsssupupph",
	".hpppmuaaaumppph",".hmppusahasuppmh","..pmgumavamuugp","....bguahahugb",
	".....mmuaaum","....shhuuuhhs","...shmpppppmhs","...hp..uuu..ph","...p...mam...p",".......phm","........s"]]
}
static func paint(kind: String, tint: Color) -> Image:
	var canvas := Image.create_empty(62,17,false,Image.FORMAT_RGBA8)
	var motif: Array = HEAD[kind]
	if kind!="bow":
		for x in range(1,maxi(9,motif[0]+3)):
			var wrap: bool = x in [1,2,9,10,18,26,34] or x==motif[0]-1
			canvas.set_pixel(x,7,Color(METAL["g" if wrap else "b"]))
			canvas.set_pixel(x,8,Color(METAL["b" if wrap else ("t" if x%3==1 else "w")]))
			canvas.set_pixel(x,9,Color(METAL["p" if wrap else "t"]))
		canvas.set_pixel(1,8,tint)
	var rows: Array = motif[3]
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key==".": continue
			var ink := tint if key=="v" else Color(METAL[key])
			if key=="h": ink=ink.lerp(tint,0.25)
			canvas.set_pixel(x+motif[0],y+motif[1],ink)
	return canvas
