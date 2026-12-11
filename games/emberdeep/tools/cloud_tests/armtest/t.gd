extends Node2D
const Parts = preload("res://hero_parts.gd")
const Arm = preload("res://arm.gd")
const Blade = preload("res://blade.gd")
var n := 0
func _ready():
	var tex: Texture2D = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites.png")))
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	var r: Array = meta["hero_side"]
	# Codex, 2026-12-11. Test the same handless layer the game uses.
	var blank := Parts.unarmed("hero_side", tex.get_image().get_region(Rect2i(r[0], r[1], r[2], r[3])))
	var torso := ImageTexture.create_from_image(blank)
	var bg := ColorRect.new()
	bg.size = Vector2(720, 360); bg.color = Color(0.35, 0.33, 0.36)
	add_child(bg)
	# six poses: hand target relative to shoulder (side view, facing right)
	var poses := [Vector2(10, 6), Vector2(18, -2), Vector2(-14, 4), Vector2(0, 18), Vector2(26, -10), Vector2(6, -12)]
	for i in poses.size():
		var root := Node2D.new()
		root.position = Vector2(90 + i % 3 * 240, 151 + floor(i / 3.0) * 179)
		root.scale = Vector2(2.5, 2.5)
		root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(root)
		var sp := Sprite2D.new(); sp.texture = torso; sp.centered = false; sp.offset = Vector2(-r[2] * 0.5, -r[3]); sp.position = Vector2(0, 2)
		root.add_child(sp)
		var arm2 = Arm.new(); root.add_child(arm2)
		var blade = Blade.new(); root.add_child(blade)
		var arm = Arm.new(); root.add_child(arm)
		var sh := Vector2(2.5, -30)
		var hb: Vector2 = sh + poses[i]
		arm.reach(sh, hb, 1.0)
		arm2.reach(Vector2(-1.5, -30), Vector2(-8 - i * 2.0, -20 + i), -1.0)
		blade.pose(hb, 0.3 * i - 0.5, false)
		root.move_child(arm, root.get_child_count() - 1)
func _process(_d):
	n += 1
	if n == 6:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/armtest.png")
		get_tree().quit()
