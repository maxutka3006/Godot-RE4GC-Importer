extends SceneTree
## r100 with its own .das SMD tables switched on: the five .dat blocks place 281 works, the two
## archive-level tables add 31 more. The 31 are painted red so the camera shows where they stand.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/rw/"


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
	var res: Dictionary = RS.build(st, {"block_area": 1, "room_works": true, "textures": true})
	if not res.get("ok", false):
		print("H build failed: %s" % str(res.get("error")))
		quit()
		return
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame

	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.95, 0.20, 0.15)
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var hl := 0
	var room_box := AABB()
	var first_room := true
	for n in root.get_children():
		if not str(n.name).begins_with("BlockDAS"):
			continue
		for c in n.get_children():
			var mi := c as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			for si in mi.mesh.get_surface_count():
				mi.set_surface_override_material(si, red)
			hl += 1
			var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
			room_box = bb if first_room else room_box.merge(bb)
			first_room = false
	print("H highlighted=%d placed=%d meshes=%d" % [hl, int(res["stats"]["placed"]),
			int(res["stats"].get("meshes", 0))])
	print("H room_box pos=%s size=%s" % [str(room_box.position), str(room_box.size)])

	var box := AABB()
	var first := true
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	print("H all_box pos=%s size=%s" % [str(box.position), str(box.size)])

	await _shot(box, OUT + "rw_iso.png", false)
	await _shot(room_box, OUT + "rw_close.png", false)
	await _shot(box, OUT + "rw_top.png", true)
	print("H done")
	quit()


func _shot(box: AABB, out: String, top: bool) -> void:
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 4000.0
	var c: Vector3 = box.get_center()
	var r: float = maxf(8.0, maxf(box.size.x, maxf(box.size.y, box.size.z)))
	if top:
		cam.position = c + Vector3(0.01, r * 1.35, 0.01)
	else:
		cam.position = c + Vector3(-r * 0.72, r * 0.55, r * 0.82)
	get_root().add_child(cam)
	cam.look_at(c, Vector3(0.0, 0.0, -1.0) if top else Vector3.UP)
	cam.current = true
	await process_frame
	await process_frame
	get_root().get_viewport().get_texture().get_image().save_png(out)
	cam.queue_free()
	await process_frame
