extends Node2D
const A=preload("res://abyss.gd")
const Art=preload("res://lord_art.gd")
static var atlas:Texture2D
static var tiles:Texture2D
var d
var sky:Sprite2D
var color:Color
var chart:Node2D
var mote:Node2D
var age:=0.
var seen:={}
var parchment:Texture2D
var area:=-1

static func panel(i:int)->Texture2D:
	if atlas==null:
		var img:=Image.new()
		img.load_webp_from_buffer(Marshalls.base64_to_raw(preload("res://abyss_vistas.gd").DATA))
		atlas=ImageTexture.create_from_image(img)
		var tex:=Image.new()
		tex.load_webp_from_buffer(Marshalls.base64_to_raw(preload("res://abyss_vistas.gd").COURTS))
		tiles=ImageTexture.create_from_image(tex)
	var a:=AtlasTexture.new()
	a.atlas=atlas
	var v:Vector2=atlas.get_size()/Vector2(2,4)
	a.region=Rect2(v*Vector2(i%2,i/2)+Vector2(5,6),v-Vector2(10,12))
	a.filter_clip=true
	return a

func _ready():
	d=get_parent()
	color=Color(A.Flames[d.domain])
	sky=Sprite2D.new()
	sky.texture=panel(d.domain)
	sky.z_index=-5
	sky.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sky)
	mote=Node2D.new()
	mote.z_index=42
	mote.draw.connect(_drift)
	add_child(mote)
	var grid:=Image.create(d.W,d.H,false,Image.FORMAT_RGBA8)
	for y in d.H:
		for x in d.W:
			if d.is_floor(x,y): grid.set_pixel(x,y,Color("82768e"))
	parchment=ImageTexture.create_from_image(grid)
	var canvas:=CanvasLayer.new()
	canvas.layer=0
	add_child(canvas)
	chart=Node2D.new()
	chart.draw.connect(_chart)
	canvas.add_child(chart)
	_process(0.)

func _process(dt:float):
	age+=dt
	var cam:Camera2D=d.main.cam
	var view:=get_viewport_rect().size
	var size:Vector2=view/cam.zoom
	var center:Vector2=cam.get_screen_center_position()-d.global_position
	var scale_s:=maxf(size.x/sky.texture.get_width(),size.y/sky.texture.get_height())
	sky.scale=Vector2.ONE*scale_s*1.065
	var drift:=Vector2(sin(center.x*.00095)*.024,.5-center.y/(d.H*d.T))
	sky.position=center+Vector2(drift.x*size.x,(sky.texture.get_height()*sky.scale.y-size.y)*.40+drift.y*size.y*.025)
	var p:Vector2=d.main.hero.global_position-d.global_position
	var room:int=d._room_of(Vector2i(p/d.T))
	if room>=0:
		area=room
		seen[room]=true
	sky.modulate=Color.WHITE*(1.0 if area==0 else .65)
	sky.modulate.a=1.
	mote.position=center
	mote.queue_redraw()
	chart.position=Vector2(view.x-101,view.y*.18)
	chart.visible=not d.main.play._menu_open and not d.main.play.sheet.open and not d.main.play._journal and (area!=1 or d.kind=="realm") and not d.main.fireside.visible
	chart.queue_redraw()

func _drift():
	var size:Vector2=get_viewport_rect().size/d.main.cam.zoom
	for i in 50:
		var f:=.5+sin(age*1.75+i*6.11)*.38
		var v:Vector2=Vector2(fposmod(i*97.4+sin(age+i)*13,size.x),fposmod(i*53.4+age*(13+i%12)*(1 if d.domain in [1,3,5] else -1),size.y))-size*.5
		mote.draw_texture_rect(d._glow,Rect2(v-Vector2.ONE*5,Vector2.ONE*10),false,Color(color,f*.45))
		mote.draw_rect(Rect2(v,Vector2(1.3,2.3)),Color(color.lightened(.5),f))

func _chart():
	var f:=ThemeDB.fallback_font
	var h:float=d.H*.8
	chart.draw_rect(Rect2(-84,-17,168,h+42),Color("100d20d9"))
	chart.draw_rect(Rect2(-84,-17,168,h+42),Color(color,.64),false,1)
	chart.draw_string(f,Vector2(-82,1),d.place_name if d.kind=="realm" else A.Districts[d.domain][clampi(3*maxi(0,area-2)/d.last_hall,0,2)],HORIZONTAL_ALIGNMENT_CENTER,164,14,color.lightened(.5))
	chart.draw_texture_rect(parchment,Rect2(-77,7,d.W,h),false)
	for i in d.rooms.size():
		var v:Vector2=Vector2(d._mid(i))*Vector2(1,.8)+Vector2(-77,7)
		if seen.has(i): chart.draw_circle(v,4,color)
		if d.kind=="realm":
			chart.draw_circle(v,4.,[Color("ad8cff"),Color("ff4545"),Color("55faff")][i] if i<3 else (Color("907c67") if d.opened.has(100+i) else Color("ffcf65")))
		elif i==1 or i in d.vaults or (i==d.last_hall-2 and not d.has_key):
			chart.draw_circle(v,3.6,Color("ff575c") if i==1 else Color("ffcf65"))
	var p:Vector2=(d.main.hero.global_position-d.global_position)/d.T
	chart.draw_circle(p*Vector2(1,.8)+Vector2(-77,7),3.7,Color.WHITE)
	chart.draw_string(f,Vector2(-80,h+18),"%d / %d explored"%[seen.size(),d.rooms.size()],HORIZONTAL_ALIGNMENT_CENTER,160,13)

# Carved stone voussoirs, lit lancets and the ruler's personal crest.
static func dress(d):
	var c:Node2D=d._floor
	var tint:=Color(A.Flames[d.domain])
	var rock:=Color(A.Floors[d.domain])
	var face:Array=Art.SHEETS[A.Lords[d.domain]]
	var ink:=Art.inks(face)
	var mask:PackedStringArray=face[4].split(" ")
	for i in d.rooms.size():
		var r:Rect2i=d.rooms[i]
		var mid:Vector2=d.room_centre(i)
		var w:=r.size.x*16.
		var top:=Vector2(mid.x,r.position.y*d.T)
		# A bridge can join from the north. Split the facade around it.
		var open_top:bool=d.is_floor(d._mid(i).x,r.position.y-1)
		var unit:=tiles.get_width()/4.
		var box:=Vector2(d.domain%2*2,d.domain/2)*unit
		var source:=Rect2(box+Vector2.ONE*3,Vector2.ONE*(unit-6))
		var count:=maxi(1,roundi(w/71.))
		var width:=w*2/count
		for j in count:
			var x:float=top.x-w+width*j
			if open_top and x<top.x+48 and x+width>top.x-48: continue
			var h:=108. if i==1 else (72. if i==0 else 89.)
			c.draw_texture_rect_region(tiles,Rect2(x,top.y-h,width,h),source)
			c.draw_rect(Rect2(x,top.y-3,width,4),Color("110d20"))
		# Project the visible retaining wall down from each ledge.
		for x in range(r.position.x,r.end.x):
			var p:=Vector2(x*d.T,r.end.y*d.T)
			if d.is_floor(x,r.end.y): continue
			var lip:=Rect2(p,Vector2(32,49))
			c.draw_texture_rect_region(tiles,lip,Rect2(box+Vector2(5,unit*.52),Vector2(81,unit*.46)),Color(.53,.48,.58))
			c.draw_rect(Rect2(p,Vector2(32,4)),rock.lightened(.21))
			c.draw_rect(Rect2(p+Vector2(0,4),Vector2(32,2)),Color("110c19"))
			c.draw_rect(Rect2(p+Vector2(0,45),Vector2(32,4)),Color("0f081d"))
			if x%2==0:
				c.draw_rect(Rect2(p+Vector2(0,1),Vector2(8,56)),rock.darkened(.28))
				c.draw_rect(Rect2(p+Vector2(2,3),Vector2(2,43)),tint)
		for side in [-1,1]:
			var tower:=top+Vector2(side*(w-24),0)
			var high:=108 if i in [0,1] else 76
			for j in high/8:
				var left:=tower+Vector2(-16,-8-j*8)
				c.draw_rect(Rect2(left,Vector2(32,8)),rock.darkened(.7))
				for b in 3:
					var brick_width:=8 if b!=1 else 16
					c.draw_rect(Rect2(left+Vector2([0,8,24][b],0),Vector2(brick_width-1,7)),rock.darkened(.13+absf(b-1)*.27+(j%2)*.07))
			for j in 7:
				var ctr:=tower-Vector2(0,high+j*5)
				var hw:=21.-j*3
				c.draw_rect(Rect2(ctr-Vector2(hw,4),Vector2(hw*2,5)),rock.darkened(.53))
				c.draw_rect(Rect2(ctr-Vector2(hw,4),Vector2(hw,4)),rock.lightened(.05))
				c.draw_rect(Rect2(ctr-Vector2(hw,4),Vector2(2,4)),tint)
			for j in [24,56]:
				var p:=tower-Vector2(0,j)
				c.draw_rect(Rect2(p-Vector2(5,12),Vector2(10,22)),Color("120b22"))
				c.draw_rect(Rect2(p-Vector2(3,10),Vector2(6,18)),tint)
				c.draw_rect(Rect2(p-Vector2(1,11),Vector2(2,17)),Color.WHITE)
				c.draw_texture_rect(d._glow,Rect2(p-Vector2.ONE*28,Vector2.ONE*56),false,Color(tint,.55))
			var pennant:=tower+Vector2(-side*31,-42)
			c.draw_rect(Rect2(pennant-Vector2(13,16),Vector2(26,47)),rock.darkened(.65))
			for y in mask.size():
				for x in mask[y].length():
					var code:=mask[y][x]
					if ink.has(code):
						for s in [-1,1]: c.draw_rect(Rect2(pennant+Vector2(s*(8-x)*1.3,y*2-9),Vector2(1.5,2)),ink[code])
		var radius:=minf(w,r.size.y*16)*.68
		for ring in [radius,radius-6]:
			c.draw_arc(mid,ring,0,TAU,72,Color(tint,.42),1.4)
		for j in 12:
			var u:=Vector2.from_angle(TAU*j/12)
			c.draw_line(mid+u*(radius-12),mid+u*radius,Color(tint,.52),3)
