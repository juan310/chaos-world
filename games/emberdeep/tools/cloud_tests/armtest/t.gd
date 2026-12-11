extends Node2D
const Parts = preload("res://hero_parts.gd")
const Arm = preload("res://arm.gd")
const Blade = preload("res://blade.gd")
var n := 0
func _ready():
	var tex: Texture2D = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites.png")))
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites.json"))
	var r: Array = meta["hero_side"]
	# Codex, 2026-12-11. Use the same head-only crop as the game.
	var hood := tex.get_image().get_region(Rect2i(r[0], r[1], r[2], 26))
	var bg := ColorRect.new()
	bg.size = Vector2(720, 360); bg.color = Color(0.35, 0.33, 0.36)
	add_child(bg)
	# Side cuts use the same hilt and guard drawings as the game.
	var poses: Array = Parts.CUTS["hero_side"]
	var free: Array = Parts.SIDE_GUARD
	for i in 6:
		var root := Node2D.new()
		root.position = Vector2(90 + i % 3 * 240, 151 + floor(i / 3.0) * 179)
		root.scale = Vector2(2.2, 2.2)
		root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(root)
		var body := Parts.new()
		root.add_child(body)
		body.prepare("hero_side", hood.duplicate())
		var pose: Vector3 = poses[i / 3][[0,2,3][i % 3]]
		var load_back := 1.0 if i == 0 else 0.0
		var drive := 1.0 - load_back
		var hip := Vector2(-1,-13) if i == 0 else Vector2(3,-14)
		var lean := -0.06 if i == 0 else 0.12
		body.pose("hero_side", false, hip, lean, Vector2.RIGHT, load_back,drive,0,drive,0,1)
		var arm2 = Arm.new(); root.add_child(arm2)
		var blade = Blade.new(); root.add_child(blade)
		var arm = Arm.new(); root.add_child(arm)
		var sh := hip + Vector2(2.5 + drive * 2.0,-16).rotated(lean)
		var hb := (hip + Vector2(pose.x,pose.y + 14).rotated(lean)).round()
		arm.reach(sh, hb, 1.0)
		arm2.reach(Vector2(1,-29), free[1 if i == 0 else 2], -1.0)
		root.move_child(arm2, 0)
		blade.pose(hb, deg_to_rad(pose.z), false)
		root.move_child(arm, root.get_child_count() - 1)
func _process(_d):
	n += 1
	if n == 6:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/armtest.png")
		get_tree().quit()
