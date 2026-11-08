extends SceneTree
## r100 with the SAT ground and the room bed, shot from close range along the road: eye level, a
## low three-quarter and a grazing pass, the same three views the r101 check used.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g100/"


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
		"room_works": true})
	if not res.get("ok", false):
		print("G build failed: %s" % str(res.get("error")))
		return
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame
	await process_frame

	var parts := 0
	var box := AABB()
	var first := true
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		parts += 1
		var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	print("G meshes=%d box=%s err=%d" % [parts, str(box),
			(res["stats"]["errors"] as Array).size()])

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
	print("G ground box=%s" % str(gbox))
	var c3: Vector3 = gbox.get_center()
	var y: float = gbox.position.y
	print("G ground centre=%s base_y=%.2f" % [str(c3), y])

	await _shot(Vector3(c3.x - 34.0, 3.2, c3.z + 26.0), Vector3(c3.x + 10.0, 0.8, c3.z - 6.0),
			64.0, OUT + "g_eye.png")
	await _shot(Vector3(c3.x + 22.0, 4.0, c3.z - 22.0), Vector3(c3.x - 18.0, 0.4, c3.z + 8.0),
			68.0, OUT + "g_low.png")
	await _shot(Vector3(c3.x - 10.0, 13.0, c3.z + 38.0), Vector3(c3.x, -1.0, c3.z),
			58.0, OUT + "g_graze.png")
	print("G done")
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
	print("G shot %s pos=%s" % [path.get_file(), str(pos)])
	cam.queue_free()
