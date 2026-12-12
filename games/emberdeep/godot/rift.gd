extends Node2D
const Bank=preload("res://realm_atlas.gd")
const A=preload("res://abyss.gd")
static var stock:={}
var index:int
var home:Vector2
var time:=0.
var active:=true

static func tile(group:String,n:int)->Texture2D:
	if not stock.has(group):
		var img:=Image.new()
		img.load_webp_from_buffer(Marshalls.base64_to_raw({"CASTLES":Bank.CASTLES,"GROVES":Bank.GROVES,"FIELDS":Bank.FIELDS,"PORTRAITS":Bank.PORTRAITS}[group]))
		stock[group]=ImageTexture.create_from_image(img)
	var cut:=AtlasTexture.new()
	cut.atlas=stock[group]
	var s:=cut.atlas.get_size()
	var cols:=4 if group in ["GROVES","PORTRAITS"] else 2
	var lines:Array=[0.,.25,.5,.75,1.]
	if group=="CASTLES": lines=[0.,.244,.487,.735,1.]
	if group=="GROVES": lines=[0.,.248,.492,.745,1.]
	if group=="PORTRAITS": lines=[0.,.5,1.]
	var row:=n/cols
	var pad:=4. if group in ["FIELDS","PORTRAITS"] else 1.
	cut.region=Rect2(Vector2(s.x/cols*(n%cols),lines[row]*s.y)+Vector2.ONE*pad,Vector2(s.x/cols,s.y*(lines[row+1]-lines[row]))-Vector2.ONE*pad*2)
	cut.filter_clip=true
	return cut

static func site(m,origin:Vector2)->Vector2:
	for radius in [110,82,64]:
		for i in 16:
			var target:Vector2=origin+Vector2.UP.rotated(TAU*i/16.)*radius
			var ok:=true
			for j in range(1,9):
				var p:=origin.lerp(target,j/8.)
				if m.world.is_blocked(p) or m.world.water_at(p)!=0 or m.world.level_at(p)!=m.world.level_at(origin):
					ok=false
					break
			if ok: return target
	return Vector2.INF

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	z_index=3

func _process(dt):
	time+=dt
	queue_redraw()

func _draw():
	var c:=Color(A.Flames[index])
	for j in 3:
		var k:=fposmod(time*.55+j/3.,1.)
		draw_set_transform(Vector2.ZERO,0,Vector2(1,.28))
		draw_arc(Vector2.ZERO,45+34*k,0,TAU,50,Color(c,1-k),2.)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(tile("CASTLES",7),Rect2(-82,-106,164,110),false)
	for j in 36:
		var pos:=Vector2(0,-42)+Vector2.from_angle(time*1.7+j*.91)*Vector2(23,30)*(.65+.35*sin(time+j))
		draw_circle(pos,1.1+sin(j*1.2+time)*.6,c.lightened(.45))
	var f:=ThemeDB.fallback_font
	var label:String=A.Places[index] if active else "Return rift"
	draw_string_outline(f,Vector2(-140,-110),label,HORIZONTAL_ALIGNMENT_CENTER,280,14,4,Color("140e22"))
	draw_string(f,Vector2(-140,-110),label,HORIZONTAL_ALIGNMENT_CENTER,280,14,c.lightened(.55))
