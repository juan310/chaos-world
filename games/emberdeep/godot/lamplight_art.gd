extends RefCounted
# Two little masonry elevations. One character is one pixel, left edge to keystone.
# Light comes from the centre. The open fire sits between the back and the grate.
const PALETTE={
	"x":"191322","d":"31283a","m":"544556","s":"837079","h":"b9a293","w":"ead0a8",
	"b":"45202b","r":"82402a","a":"c77b36","g":"ffc55e","y":"fff0a1","o":"301b1c",
	"k":"170f19","l":"56312a","e":"98532a","t":"793f31"}
const FIREPLACE=[
"........xxxxx",".......xhhwhh",".......xsmsmd","........xdmms",
"........xmsmd","........xsssx","........xmdxm",".......xhhsgy",
"......xssmagr",".....xssmraag","....xdmmmbbrg","...xxxxxxxxxx",
".xxhhhhwwhhhh",".xsaagggggggg",".xdbrarbrarar","..xmdxxxxsssh",
"..xsxhhsshxsh","..xmxmsmmxdmm","..xdrgmdxxxxx","..xsxdmxxkkkk",
"..xmxsmxkkkoo","..xdxdxkkkool","..xsxmxkkoolk","..xhxmxkklooo",
"..xmxmxkolkoo","..xdxdxkkooll","..xmsdxkkkool","..xsssxkkkkoo",
".xxdddxkkkkoo",".xhhhhxxltttt",".xsmmmxxxxxxxx","xhhhhhshhsshh",
"xsdmdxsmmsmxd","xxxxxxxxxxxxx"]
const TORCH=[
"..........","..........","..........","..........","..........",
"..........","..........","..........","..........","..........",
"..........","..........","..........","..........","..........",
"..x.......",".xax.....x",".xgrxx.xxx",".xgaaaaggg","..xrdddbrg",
"..xshmmxrg","...xasmmbr","....xxdddb",".....xraaa","......xdxm",
"......xshs",".......xmm",".......xsa",".......xmg",".......xda",
".......xms",".......xms","......xhhw",".....xshhm",".....xdmms",
"....xhhhsh","....xsmmdx","....xxxxxx"]
# Flame tongues are animated independently from the brass and stone.
const FLAMES=[
[".....a.....",".....ra....",".....rr....","....ara....","...arg.....",
"...arg..a..",".a.rgga.ra.",".argygr.rr.",".rggyygagr.","..agyyygra.","..rayyyga..","...arrra..."],
["...........",".......a...","......a....","...a.arg...","...rarra...",
"...ragg..a.","...agyg..a.","..rgyygara.",".argyyggr..",".agyyyga...","..rgyygga..","...arrra..."],
["....a......",".....a.....",".....ra....",".....rra...","..a..agr...",
"..a..agr...",".arraggrr..",".agggyyga..",".ragyyygr..","..rgyyygga.","..aryyygr..","...arrra..."],
["...........","...a.......","...ra......","...ar......","...rra..a..",
"...agra.a..","..ragg.rr..","..agyyagr..",".rggyyggra.",".agyyyggr..","..agyygra..","...arrra..."]]
static var cache:Dictionary={}

static func tile(kind:String,frame:int=-1)->Texture2D:
	var key:=kind+str(frame)
	if cache.has(key): return cache[key]
	var rows:Array=FIREPLACE if kind=="fireplace" else TORCH
	var half:int=rows[0].length()
	var im:=Image.create(half*2-1,rows.size(),false,Image.FORMAT_RGBA8)
	var origin:=Vector2i(half-1,29 if kind=="fireplace" else 18)
	for y in rows.size():
		for x in rows[y].length():
			var ch:String=rows[y][x]
			if ch==".": continue
			var c:=Color(PALETTE[ch])
			if frame<0 and ch in "rgaey": c=c.darkened(.31)
			im.set_pixel(x,y,c)
			im.set_pixel(half*2-2-x,y,c.darkened(.12 if x<half-1 else 0.))
	if frame>=0:
		var lit:Array=FLAMES[frame%4]
		for y in im.get_height():
			for x in im.get_width():
				var c:=im.get_pixel(x,y)
				if c.a>0.0:
					var k:=1.-smoothstep(0.,11.,Vector2(x,y).distance_to(Vector2(origin)-Vector2(0,4)))
					im.set_pixel(x,y,c.lerp(Color("ff7725"),.43*k))
		for y in lit.size():
			for x in lit[y].length():
				var ch:String=lit[y][x]
				if ch!=".": im.set_pixelv(origin+Vector2i(x-5,y-11),Color(PALETTE[ch]))
	if kind=="fireplace":
		for x in range(7,18):
			im.set_pixel(x,29,Color("381e28"))
			im.set_pixel(x,28,Color("935335" if frame>=0 else "584250"))
			if x%3==0: im.set_pixel(x,27,Color("342030"))
	var tex:=ImageTexture.create_from_image(im)
	cache[key]=tex
	return tex

static func dress(s:Sprite2D,kind:String,frame:int):
	var pic:=tile(kind,frame)
	if s.texture==pic: return
	s.texture=pic
	s.scale=Vector2.ONE*(1.8 if kind=="fireplace" else 1.62)
	s.centered=false
	s.offset=Vector2(-pic.get_width()*.5,-pic.get_height())
	s.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
