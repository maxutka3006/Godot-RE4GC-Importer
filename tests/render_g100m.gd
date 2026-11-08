extends SceneTree
## Which geometry paints the black dome? A flat white unshaded override over a green sky shows
## every surface as a silhouette and leaves the empty space green; then the biggest meshes are
## hidden to see which of them the dome was.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g100m/"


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
		"sat_ground": true, "sat_ground_slopes": true, "sat_ground_tile": 8,
		"room_works": true, "dedupe_overlap": 0.6})
	if not res.get("ok", false):
		print("M build failed: %s" % str(res.get("error")))
		return
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame
	await process_frame

	var gbox := AABB()
	var gn: Node = root.find_child("SATGround", true, false)
	if gn != null:
		var gf := true
		for c in gn.find_children("*", "MeshInstance3D", true, false):
			var mi2 := c as MeshInstance3D
			if mi2.mesh == null:
				continue
			var bb2: AABB = mi2.global_transform * mi2.mesh.get_aabb()
			gbox = bb2 if gf else gbox.merge(bb2)
			gf = false
	var c3: Vector3 = gbox.get_center()
	var low_pos := Vector3(c3.x + 22.0, 4.0, c3.z - 22.0)
	var low_tgt := Vector3(c3.x - 18.0, 0.4, c3.z + 8.0)
	print("M ground box=%s centre=%s" % [str(gbox), str(c3)])
	await _shot(low_pos, low_tgt, 68.0, OUT + "g_low.png")

	e.background_color = Color(0.0, 0.8, 0.0)
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color = Color.WHITE
	flat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var n := 0
	var big: Array = []
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		mi.material_override = flat
		var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
		if bb.size.length() > 75.0:
			big.append(mi)
			print("M big %s size=%s" % [mi.name, str(bb.size)])
		n += 1
	print("M flat meshes=%d big=%d" % [n, big.size()])
	await _shot(low_pos, low_tgt, 68.0, OUT + "g_flat.png")

	for mi3 in big:
		(mi3 as MeshInstance3D).visible = false
	await _shot(low_pos, low_tgt, 68.0, OUT + "g_nobig.png")
	print("M done")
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
	print("M shot %s" % path.get_file())
	cam.queue_free()
