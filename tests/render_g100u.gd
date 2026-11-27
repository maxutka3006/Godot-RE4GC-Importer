extends SceneTree
## Top-down colour map: one unique albedo per mesh so a pixel under any point names the work.
## The original r100 holds one bridge; our area-0 build shows three. This tells which works are the extras.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g100u"


func _initialize() -> void:
	await _run()


func _run() -> void:
	get_root().size = Vector2i(1152, 648)
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area": 0, "room_works": true})
	if not bool(r.get("ok", false)):
		print("U build failed")
		quit()
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 1.0
	env.environment = e
	get_root().add_child(env)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 4000.0
	get_root().add_child(cam)
	var box: AABB = r.get("box", AABB())
	var c: Vector3 = box.get_center()
	cam.position = c + Vector3(0, 210, 0.01)
	cam.look_at(c, Vector3(0, 0, -1))
	cam.current = true
	var i := 0
	var lines := PackedStringArray()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		i += 1
		var cr: int = i % 251 + 1
		@warning_ignore("integer_division")
		var cg: int = (i / 251) % 251
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color8(cr, cg, 0)
		mi.material_override = m
		lines.append("U %d %d %s" % [cr, cg, mi.name])
	for l in lines:
		print(l)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = get_root().get_texture()
	if tex == null:
		print("U no texture")
		quit()
		return
	var img: Image = tex.get_image()
	img.save_png(OUT + "/u_top.png")
	print("U shot %dx%d meshes=%d" % [img.get_width(), img.get_height(), i])
	quit()
