extends RefCounted
## Hand-pixelled brasswork. The dial and wheel rows go from rim to axle.
const INKS={"x":"23192d","b":"733438","c":"ba6138","o":"f29c48","h":"ffe39b","w":"ffffdc","n":"15223a","s":"204162","a":"25868a","t":"65ebda","r":"b03545","p":"fa6755"}
const DIAL = [
"..............xxx",".............xhoh","..........xxxboho","........xxhhhcbbb","......xxhooccxhhh",
".....xhocbbxhaaaa","....xhoooxhatnnnh","....xocxhaannnnnh","...xocxatnhnnssso",
"...xocxannohnsssn","..xocxanhnnnsnnnn","..xocxannnnsnnnan",".xhoxtnnnnnsnnaat",
".xocxannnnsnnntnn",".xocxannnnsnnnnnn","xhooxannnnsnnnnxx","xohoxtwhhhsnnnxoh"]
const GEAR = [
"......xxxx",".....xwhho",".....xhooc","..xx.xhocc",".xwhxhhooc","xwhooobbbx",
"xhoocbxxxo",".xocbx..xo","..xobx.xho","..xobxxhow"]
const PENNANT = [
"...hh...........", "..hooc..........","...oc...........","...ohhhhhhhhhoox",
"...oxwppprrrrbb.","...oxwpohhorrb..","...oxwphwhhrb...","...oxwpohhorrb..",
"...oxwppprrrrbb.","...oxbbbbbbbbbbx","...ob...........","...ob...........",
"...ob...........","...ob...........","...ob...........","...ob...........",
"...ob...........","...ob...........","...ob...........","..hooc..........",".xobbbx........."]
const PEARL=["....hh....","..xottox..",".xottwtto.",".hwwtttta.","xhttttttao","xotttraaso",".caaaasoc.",".bcsssocb.","..bhoocb..","...xbbx..."]
static func stamp(rows:Array, reflect:=false)->Image:
	var w:int=rows[0].length()
	var h:=rows.size()
	var im:=Image.create(w*2-1 if reflect else w,h*2-1 if reflect else h,false,Image.FORMAT_RGBA8)
	for y in im.get_height():
		for x in im.get_width():
			var line:String=rows[mini(y,im.get_height()-1-y) if reflect else y]
			var k:=line.substr(mini(x,im.get_width()-1-x) if reflect else x,1)
			if INKS.has(k): im.set_pixel(x,y,Color(INKS[k]))
	return im

static func dial()->Image:
	var im:=stamp(DIAL,true)
	for i in 12:
		var p:=Vector2.from_angle(i*TAU/12)
		for j in range(9,12):
			im.set_pixelv(Vector2i((Vector2(16,16)+p*j).round()),Color(INKS.h))
	return im

static func wheel()->Image:
	var im:=stamp(GEAR,true)
	for i in 19:
		for j in 19:
			var d:=Vector2(i-9,j-9).length()
			if d>5.4 and d<7.1: im.set_pixel(i,j,Color(INKS.o if i+j<18 else INKS.c))
			if d<2.3: im.set_pixel(i,j,Color(INKS.t if d<1.5 else INKS.n))
	return im

static func pointer()->Image:
	return stamp([".w.","hwh","oho",".h.",".o.",".o.",".o.",".o.",".o.",".o.",".o.","obo","hwh","obo"])

static func plank()->Image:
	var im:=Image.create(32,32,false,Image.FORMAT_RGBA8)
	for i in 4:
		var y:=i*8
		im.fill_rect(Rect2i(0,y,32,8),Color("472933"))
		im.fill_rect(Rect2i(0,y,32,6),Color(["b86b44","a8553d","b76441","99503a"][i]))
		im.fill_rect(Rect2i(0,y,32,1),Color("dc9258"))
		im.fill_rect(Rect2i((i*9)%18,y+3,12,1),Color("8c4936"))
		for x in [3,28]: im.set_pixel(x,y+2,Color("54313a"))
	return im
