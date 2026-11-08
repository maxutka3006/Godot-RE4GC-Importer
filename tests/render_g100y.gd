extends SceneTree
## The house did not appear with the area-0 block set. Build every block of r100 plus the room
## works and shoot the start point, a wide view over the bridge and the whole room from above,
## so the missing house shows up if it is in block 3 or 4 or among the DAS works.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g100y/"


func _initialize() -> void:
	await _run()


func _shot(cam: Camera3D, pos: Vector3, target: Vector3, fov: float, name: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(pos, target, Vector3.UP)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	img.save_png(OUT + name)
	print("Y shot %s" % name)


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area": -1, "room_works": true, "dedupe_overlap": -1})
	if not bool(r.get("ok", false)):
		print("Y build failed")
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)

	for ch in root.get_children():
		if ch is Node3D and str(ch.name).begins_with("Block"):
			var n := 0
			for mi in ch.find_children("*", "MeshInstance3D", true, false):
				n += 1
			print("Y %s meshes=%d" % [ch.name, n])

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.72, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.82)
	e.ambient_light_energy = 0.9
	env.environment = e
	root.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = false
	root.add_child(sun)

	var cam := Camera3D.new()
	cam.far = 500.0
	root.add_child(cam)
	cam.current = true

	var start := Vector3(-99.685, 1.2, -1.343)
	await _shot(cam, start, start + Vector3(0.2, -0.25, 1.0) * 30.0, 60.0, "y_start.png")
	await _shot(cam, start + Vector3(8, 22, 18), start + Vector3(-34, 2, 6), 62.0, "y_wide.png")
	await _shot(cam, Vector3(-13, 150, -14), Vector3(-13.5, 0, -15.5), 70.0, "y_air.png")

	var stats: Dictionary = r.get("stats", {})
	print("Y all placed=%d meshes=%d tris=%s" % [int(stats.get("placed", -1)), int(stats.get("meshes", -1)), str(stats.get("triangles", "-"))])
	print("Y done")
