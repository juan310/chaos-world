extends SceneTree
## Run only on an isolated imported project. The outfit and weapons below
## use their actual game nodes and inventory textures.
const H = preload("res://hero.gd")
const L = preload("res://loot.gd")
const Icons = preload("res://armour_icons.gd")
const Blade = preload("res://blade.gd")
func _initialize(): call_deferred("run")

func label_at(text:String, x:int, y:int, w:int):
	var font:=Label.new()
	font.position=Vector2(x,y)
	font.size=Vector2(w,28)
	font.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	font.text=text
	font.add_theme_font_size_override("font_size",19)
	font.modulate=Color("ffdea4")
	root.add_child(font)

func shot(name:String):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+name+".png"))==OK)
	for child in root.get_children(): child.queue_free()
	await process_frame

func run():
	root.content_scale_size=Vector2i.ZERO
	root.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	RenderingServer.set_default_clear_color(Color("252534"))
	var l=L.new()
	for col in 3:
		var id: String = l.Sets.RELICS.keys()[col]
		var kit: Dictionary={}
		var x:=155+col*316
		label_at(l.Sets.DATA[id].title,x-125,14,250)
		for slot in l.SILK:
			kit[slot]=l.Sets.piece(id,slot,33)
			var icon:=Sprite2D.new()
			icon.texture=Icons.fitted(kit[slot])
			icon.position=Vector2(x-90+l.SILK.keys().find(slot)*45,937)
			icon.scale=Vector2.ONE*1.4
			root.add_child(icon)
		for row in 4:
			var h=H.new()
			h.auto_process=false
			root.add_child(h)
			h.scale=Vector2.ONE*3
			h.position=Vector2(x-(48 if row==3 else 0),235+row*214)
			h.face([Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.RIGHT][row])
			h.set_armour(kit)
			if row==3:
				h.set_weapon({"name":l.Sets.RELICS[id][0],"r":4})
				h.act="a1"
				h._ad=h.ACTS.a1
				h._s=h._ad.s
				h.act_t=h._s+h._ad.a*0.55
				h._sweep=h._swing_direction(h.act)
			for i in 10: h._show()
	await shot("Knight-orders")
	quit()
