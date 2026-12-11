extends SceneTree
# Isolated rendering using the real Hero and Loot. Never opens the campaign.
const Hero = preload("res://hero.gd")
const Loot = preload("res://loot.gd")

func _initialize():
	call_deferred("run")

func run():
	root.content_scale_size=Vector2i.ZERO
	RenderingServer.set_default_clear_color(Color("35323e"))
	var l=Loot.new()
	var kit := {}
	var steel := {}
	for s in l.SILK:
		kit[s]=l.silk_piece(s,33)
		steel[s]={"r":1,"name":"Forged"}
	for row in 3:
		var face: Vector2 = [Vector2.DOWN,Vector2.RIGHT,Vector2.UP][row]
		for col in 6:
			var h = Hero.new()
			h.auto_process=false
			root.add_child(h)
			h.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
			h.scale=Vector2(4,4)
			h.position=Vector2(105+col*224,270+row*305)
			h.face(face)
			h.set_armour(kit)
			h.set_armour([{},steel,kit,kit,kit,kit][col])
			if col==3:
				h.moving=true
				h.phase=0.27
			if col>=4:
				h.act="a1"
				h._ad=h.ACTS.a1
				h._s=h._ad.s
				h.act_t=h._s*(0.86 if col==4 else 1.0)+(0.0 if col==4 else h._ad.a*0.67)
				h._sweep=h._swing_direction(h.act)
			for i in 15: h._show()
			assert(h._arm.armor_style==h._parts.kit.get("arms",-1))
			assert(h._arm.armor_style==h._arm2.armor_style)
			assert(h._parts._view==["hero_down","hero_side","hero_up"][row])
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Armour-Fittings.png"))
	print("PASS 18 real hero drawings")
	quit()
