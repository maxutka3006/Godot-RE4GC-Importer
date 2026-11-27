extends SceneTree
## Every one of the 18 bridge copies is its own work record, so the count is decided by the block
## set. This builds the area the start point falls in and counts the 2108 triangle model, then
## shoots the bridges alone from above and from the side.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const START := Vector3(-99.685, 1.2, -1.343)
const OUT := "/home/user/workspace/frames/g102c/"


func _initialize() -> void:
	await _run()


func _tris(mi: MeshInstance3D) -> int:
	var m: Mesh = mi.mesh
	if m == null:
		return 0
	var n := 0
	for s in range(m.get_surface_count()):
		var a: Array = m.surface_get_arrays(s)
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		if idx != null:
			@warning_ignore("integer_division")
			n += (idx as PackedInt32Array).size() / 3
		else:
			var v: Variant = a[Mesh.ARRAY_VERTEX]
			if v != null:
				@warning_ignore("integer_division")
				n += (v as PackedVector3Array).size() / 3
	return n


func _shot(cam: Camera3D, pos: Vector3, target: Vector3, fov: float, name: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(pos, target, Vector3.UP)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	img.save_png(OUT + name)
	print("A shot %s" % name)


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area_pos": START, "room_works": true, "dedupe_overlap": -1.0})
	if not bool(r.get("ok", false)):
		print("A build failed: %s" % str(r.get("errors", [])))
		quit()
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)
	await process_frame

	var list: Array = root.find_children("*", "MeshInstance3D", true, false)
	var keys: Array = []
	var total := 0
	for mi in list:
		var t := _tris(mi)
		if t == 2108:
			keys.append("%s/%s" % [mi.get_parent().name, mi.name])
			mi.visible = true
		else:
			mi.visible = false
		total += t
	print("A meshes=%d bridges=%d tris=%d" % [list.size(), keys.size(), total])
	print("A keys=%s" % str(keys))

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.62, 0.72)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.82)
	e.ambient_light_energy = 1.4
	env.environment = e
	get_root().add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = false
	get_root().add_child(sun)

	var cam := Camera3D.new()
	cam.far = 900.0
	get_root().add_child(cam)
	cam.current = true
	await _shot(cam, Vector3(-55.0, 160.0, 55.0), Vector3(-55.0, 0.0, -12.0), 45.0, "area_air.png")
	await _shot(cam, Vector3(-72.0, 14.0, 26.0), Vector3(-48.0, 2.0, -12.0), 50.0, "area_persp.png")
	print("A done")
	quit()
