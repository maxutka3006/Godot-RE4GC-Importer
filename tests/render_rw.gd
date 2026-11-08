extends SceneTree
## r100 built twice from the same archive: once with the room-level SMD works placed,
## once without, shot from identical cameras so the difference is only the toggle.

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
	e.background_color = Color(0.40, 0.47, 0.57)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.58, 0.61, 0.66)
	e.ambient_light_energy = 0.85
	we.environment = e
	get_root().add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46.0, -120.0, 0.0)
	sun.light_energy = 1.20
	sun.shadow_enabled = false
	get_root().add_child(sun)

	var st: Dictionary = SL.load_stage(PATH)
	for rw in [true, false]:
		var res: Dictionary = RS.build(st, {
			"block_area": 1, "textures": true,
			"sat_ground": true, "sat_ground_slopes": true, "sat_ground_tile": 8,
			"room_works": rw, "dedupe_overlap": 0.6})
		if not res.get("ok", false):
			print("R build failed rw=%s err=%s" % [str(rw), str(res.get("error"))])
			continue
		var root: Node3D = res["root"]
		get_root().add_child(root)
		await process_frame
		await process_frame
		var tag: String = "rw" if rw else "no"
		var stats: Dictionary = res["stats"]
		print("R %s meshes=%d nodes=%d deduped=%d err=%d" % [
			tag, int(stats.get("meshes", 0)), _count(root),
			int(stats.get("deduped", 0)), (stats.get("errors", []) as Array).size()])
		await _shot(Vector3(-47.27, 3.2, 16.15), Vector3(-3.27, 0.8, -15.85), 64.0,
			OUT + tag + "_eye.png")
		await _shot(Vector3(8.73, 4.0, -31.85), Vector3(-31.27, 0.4, -1.85), 68.0,
			OUT + tag + "_low.png")
		root.queue_free()
		await process_frame
		print("R %s done" % tag)
	print("R all done")
	quit()


func _count(n: Node) -> int:
	var c := 0
	for ch in n.get_children():
		c += 1
		c += _count(ch)
	return c


func _shot(pos: Vector3, tgt: Vector3, fov: float, path: String) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	cam.near = 0.05
	cam.far = 900.0
	get_root().add_child(cam)
	cam.global_position = pos
	cam.look_at(tgt, Vector3.UP)
	cam.current = true
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	var img := get_root().get_viewport().get_texture().get_image()
	img.save_png(path)
	cam.queue_free()
