extends RefCounted
# Amber lamp oil in cobalt glass and Cinder's brass travel lantern.
const INKS:={"x":"180f20","k":"33203a","d":"49283a","c":"894433","t":"bd6334","g":"ffae3d","h":"ffe69c","w":"fff9e8","a":"264467","b":"3d8296","p":"84e1dc","r":"df4025","f":"ff772a"}
const FLASK:=[
".....xxxxxx.....",
".....xhtgcx.....",
".....xgtccx.....",
"....xkggttkx....",
"....xwppbbax....",
".....xpbkax.....",
"....xpbbaakx....",
"...xwppbaakkx...",
"..xwpbbppbaakx..",
"..xphhhhggggkx..",
".xpwggggggftckx.",
".xbwhgggffftckx.",
".xbpggggffftckx.",
"..xbgffftttckx..",
"..xabbttccddkx..",
"...xapppbaakx...",
"....xxxxxxxx...."]
const CINDER:=[
"..........xxxxx..........",
".........xhggtcx.........",
"........xgtxxxccx........",
"........xhc...xtx........",
"........xgc...xcx........",
".........xgxxxkx.........",
"........xxhgtccxx........",
"......xxhhgtttccdxx......",
".....xhhgtccccccdddx.....",
"....xggttcddxxddccddx....",
"...xhhggggttttttccttcx...",
"..xggtcccddddddddccdddx..",
".xwhhhhhggggggggttttccdx.",
"..xcccxxxxxxxxxxxxxdddx..",
"...xgtxappbbbbbbaxxtcx...",
"...xhtxbbabbaaaakxxtcx...",
"...xggxpbaaaaraakxxtcx...",
"...xhtxpbbaafraakxxtcx...",
"...xgtxpbbrgfraakxxtcx...",
"...xgtxbbrghgrarkxxtcx...",
"...xgtxbbrghhgrrkxxtcx...",
"...xgtxbrghwhhgfrxxtcx...",
"...xgtxbrgwwwhgfrxxtcx...",
"...xgtxrfhwwwhhfrxxtcx...",
"...xgtxrfhwwwwhgrxxtcx...",
"...xgtxkrghhhhgfkxxtcx...",
"...xgtxkkrrffrrkkxxtcx...",
"..xhhggggggggggggtttccx..",
".xggttcccttggttcccccdddx.",
".xtcdddxxcthhgcxxxdddddx.",
"..xggttttccgtccttttccdx..",
"...xxxxxxxxxxxxxxxxxxx..."]
static var icons:={}
static func icon(id:String)->Texture2D:
	if icons.has(id): return icons[id]
	var rows:Array=FLASK if id=="oil" else CINDER
	var img:=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var ch:String=rows[y][x]
			if ch!=".": img.set_pixel(x,y,Color(INKS[ch]))
	icons[id]=ImageTexture.create_from_image(img)
	return icons[id]
