extends SceneTree
## One of the repeated 35.8 x 4.4 x 17 m modules on its own, framed from three sides: the deck
## list calls it a bridge deck, but a 17 m wide plank does not exist. Nothing else is drawn.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g100q/"
const TARGET := "w057"
const PARENT := "Block01"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.12, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.65, 0.66, 0.70)
	e.ambient_light_energy = 1.0
	we.environment = e
	get_root().add_child(we)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	dl.light_energy = 1.1
	get_root().add_child(dl)

	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"block_area": 1, "textures": true,
		"sat_ground": false, "room_works": false})
	if not res.get("ok", false):
		print("Q build failed: %s" % str(res.get("error")))
		return
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame
	await process_frame
	await process_frame

	var target: MeshInstance3D = null
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		if String(mi.name) == TARGET and mi.get_parent() != null \
				and String(mi.get_parent().name) == PARENT:
			target = mi
			break
	if target == null:
		print("Q no target %s/%s" % [PARENT, TARGET])
		quit()
		return

	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi2 := c as MeshInstance3D
		if mi2 != target:
			mi2.visible = false

	var bb: AABB = target.global_transform * target.mesh.get_aabb()
	var sz: Vector3 = bb.size
	var c3: Vector3 = bb.get_center()
	print("Q target=%s/%s box=%s size=%s center=%s surfaces=%d" %
			[PARENT, TARGET, str(bb), str(sz), str(c3), target.mesh.get_surface_count()])
	for i in target.mesh.get_surface_count():
		var mat: Material = target.mesh.surface_get_material(i)
		if mat is StandardMaterial3D:
			var s := mat as StandardMaterial3D
			var t: Texture2D = s.albedo_texture
			print("Q surf%d alb=%s shade=%d trans=%d tex=%s" % [i, str(s.albedo_color),
					int(s.shading_mode), int(s.transparency),
					"%dx%d" % [t.get_width(), t.get_height()] if t != null else "none"])

	var d: float = maxf(sz.x, maxf(sz.y, sz.z))
	await _shot(c3 + Vector3(0.0, d * 0.55, d * 1.15), c3, 55.0, OUT + "q_front.png")
	await _shot(c3 + Vector3(0.02, d * 1.55, 0.02), c3, 55.0, OUT + "q_top.png")
	await _shot(c3 + Vector3(d * 1.25, d * 0.30, 0.0), c3, 55.0, OUT + "q_side.png")
	print("Q done")
	quit()


func _shot(pos: Vector3, target: Vector3, fov: float, path: String) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	cam.far = 4000.0
	get_root().add_child(cam)
	cam.global_position = pos
	cam.look_at(target, Vector3.UP)
	await process_frame
	await process_frame
	await process_frame
	var img := get_root().get_viewport().get_texture().get_image()
	img.save_png(path)
	print("Q shot %s" % path.get_file())
	cam.queue_free()
