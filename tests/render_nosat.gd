extends SceneTree
## The same three cameras on r100 with the generated SAT ground and without it: if the dark sheets
## over the road belong to the ground we build, they must vanish in the second build.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const BASE := "/home/user/workspace/frames/nosat/"
# the ground box measured on r100: held fixed so both passes use identical cameras
const C3 := Vector3(-13.26778, -1.188839, -9.848631)


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(BASE)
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

	await _pass("with", true)
	await _pass("without", false)
	print("N done")
	quit()


func _pass(tag: String, ground: bool) -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var opts := {"block_area": 1, "textures": true,
		"sat_ground": ground, "sat_ground_slopes": true, "sat_ground_tile": 8,
		"sat_collision": false, "room_works": true, "dedupe_overlap": 0.6}
	var res: Dictionary = RS.build(st, opts)
	if not res.get("ok", false):
		print("N build failed: %s" % str(res.get("error")))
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
	print("N %s meshes=%d box=%s err=%d" % [tag, parts, str(box),
			(res["stats"]["errors"] as Array).size()])
	await _shot(Vector3(C3.x - 34.0, 3.2, C3.z + 26.0), Vector3(C3.x + 10.0, 0.8, C3.z - 6.0),
			64.0, BASE + tag + "_eye.png")
	await _shot(Vector3(C3.x + 22.0, 4.0, C3.z - 22.0), Vector3(C3.x - 18.0, 0.4, C3.z + 8.0),
			68.0, BASE + tag + "_low.png")
	root.queue_free()
	await process_frame
	await process_frame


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
	print("N shot %s" % path.get_file())
	cam.queue_free()
