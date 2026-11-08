extends SceneTree
## r101 with the SAT ground, shot from close range: eye level, a low three-quarter and a grazing
## pass just above the floor polygons, which is where the ground mesh either holds together or
## shows its seams.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/gclose/"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.11, 0.13, 0.17)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.68, 0.69, 0.73)
	e.ambient_light_energy = 1.0
	we.environment = e
	get_root().add_child(we)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-48.0, -34.0, 0.0)
	dl.light_energy = 1.15
	get_root().add_child(dl)

	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": true, "sat_ground": true,
		"sat_ground_slopes": true, "sat_ground_tile": 8})
	if not res.get("ok", false):
		print("G build failed: %s" % str(res.get("error")))
		quit()
		return
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame

	var parts: int = 0
	var gbox := AABB()
	var first := true
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		parts += 1
		if str(mi.get_parent().name) == "SATGround":
			var gb: AABB = mi.global_transform * mi.mesh.get_aabb()
			gbox = gb if first else gbox.merge(gb)
			first = false
	var s: Dictionary = res["stats"]
	print("G meshes=%d ground_polys=%d ground_box=%s" % [parts,
			int(s.get("sat_ground_polys", 0)), str(gbox)])

	var c: Vector3 = gbox.get_center()
	var y: float = gbox.position.y
	print("G ground centre=%s base_y=%.2f" % [str(c), y])
	await _shot(Vector3(c.x, y + 1.60, c.z + 26.0), Vector3(c.x, y + 1.10, c.z), 58.0,
			OUT + "g_eye.png")
	await _shot(Vector3(c.x + 20.0, y + 1.10, c.z - 20.0), Vector3(c.x - 2.0, y + 0.90, c.z + 2.0),
			66.0, OUT + "g_low.png")
	await _shot(Vector3(c.x + 2.0, y + 0.40, c.z + 13.0), Vector3(c.x - 10.0, y + 0.50, c.z - 6.0),
			72.0, OUT + "g_graze.png")
	print("G done")
	quit()


func _shot(pos: Vector3, target: Vector3, fov: float, out: String) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	cam.far = 4000.0
	cam.near = 0.05
	get_root().add_child(cam)
	cam.position = pos
	cam.look_at(target, Vector3.UP)
	cam.current = true
	await process_frame
	await process_frame
	var img := get_root().get_viewport().get_texture().get_image()
	img.save_png(out)
	print("G shot %s pos=%s" % [out.get_file(), str(pos)])
	cam.queue_free()
	await process_frame