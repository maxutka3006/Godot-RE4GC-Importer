extends SceneTree
## Only the 2108 triangle model stays visible: ten copies were counted in r100. An aerial frame of
## them alone shows whether they stand at different places along the road or repeat one bridge.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g102a/"
const WANT := 2108


func _initialize() -> void:
	await _run()


func _shot(cam: Camera3D, pos: Vector3, target: Vector3, fov: float, name: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(pos, target, Vector3.UP)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	img.save_png(OUT + name)
	print("B shot ", name)


func _tris(mi: MeshInstance3D) -> int:
	if mi.mesh == null:
		return 0
	var n := 0
	for s in mi.mesh.get_surface_count():
		@warning_ignore("integer_division")
		n += int(mi.mesh.surface_get_array_index_len(s)) / 3
	return n


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"room_works": true})
	if not bool(r.get("ok", false)):
		print("B build failed")
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)
	await process_frame
	var all: Array = root.find_children("*", "MeshInstance3D", true, false)
	var keep: Array = []
	for mi in all:
		if _tris(mi) == WANT:
			keep.append(mi)
		else:
			mi.visible = false
	print("B keep=%d of %d" % [keep.size(), all.size()])
	for mi in keep:
		var p: Vector3 = mi.global_transform.origin
		print("B %s pos=(%.1f, %.1f, %.1f)" % [mi.name, p.x, p.y, p.z])
	var cam := Camera3D.new()
	get_root().add_child(cam)
	cam.current = true
	cam.far = 900.0
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	light.light_energy = 1.1
	get_root().add_child(light)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.42, 0.55, 0.72)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	we.environment.ambient_light_energy = 0.65
	get_root().add_child(we)
	await process_frame
	await _shot(cam, Vector3(-20.0, 260.0, 0.0), Vector3(-20.0, 0.0, 0.0), 60.0, "bridges_air.png")
	await _shot(cam, Vector3(40.0, 45.0, 60.0), Vector3(10.0, 0.0, -15.0), 70.0, "bridges_persp.png")
	print("B done")
	quit()
