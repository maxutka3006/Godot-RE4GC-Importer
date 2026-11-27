extends SceneTree
## The house is SMD geometry plus the ETC pieces that stand on it, so it has to be one of the
## works. List the works whose world box looks like a building (2-12 m tall, 3-30 m footprint),
## then draw the best candidate on its own so the question stops being a guess.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g101a/"


func _initialize() -> void:
	await _run()


func _shot(cam: Camera3D, pos: Vector3, target: Vector3, fov: float, name: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(pos, target, Vector3.UP)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	img.save_png(OUT + name)
	print("A shot %s" % name)


func _world_box(mi: MeshInstance3D) -> AABB:
	if mi.mesh == null:
		return AABB()
	return mi.global_transform * mi.mesh.get_aabb()


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area": -1, "room_works": true, "dedupe_overlap": -1})
	if not bool(r.get("ok", false)):
		print("A build failed")
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)
	await process_frame

	var all: Array = []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var box: AABB = _world_box(mi)
		var s: Vector3 = box.size
		var foot: float = maxf(s.x, s.z)
		var tris := 0
		for i in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(i)
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx != null:
				@warning_ignore("integer_division")
				tris += (idx as PackedInt32Array).size() / 3
		all.append({"mi": mi, "name": str(mi.name), "c": box.get_center(), "s": s, "foot": foot, "tris": tris})

	print("A meshes=%d" % all.size())
	var cand: Array = []
	for e in all:
		var s: Vector3 = e["s"]
		if float(s.y) < 2.0 or float(s.y) > 12.0:
			continue
		if float(e["foot"]) < 3.0 or float(e["foot"]) > 30.0:
			continue
		if int(e["tris"]) < 100:
			continue
		cand.append(e)
	cand.sort_custom(func(a, b): return float(a["s"].y) * float(a["foot"]) > float(b["s"].y) * float(b["foot"]))
	print("A candidates=%d" % cand.size())
	for i in mini(10, cand.size()):
		var e: Dictionary = cand[i]
		print("A %d %-16s c=(%.1f, %.1f, %.1f) s=(%.1f, %.1f, %.1f) tris=%d" % [
			i, str(e["name"]), e["c"].x, e["c"].y, e["c"].z, e["s"].x, e["s"].y, e["s"].z, int(e["tris"])])

	var env := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color(0.62, 0.72, 0.85)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.80, 0.83, 0.86)
	en.ambient_light_energy = 1.0
	env.environment = en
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

	if cand.is_empty():
		print("A no candidate")
		return

	var target: Dictionary = cand[0]
	var keep: MeshInstance3D = target["mi"]
	for e in all:
		if e["mi"] != keep:
			(e["mi"] as MeshInstance3D).visible = false
	print("A isolating %s" % str(target["name"]))

	var c: Vector3 = target["c"]
	var d: float = maxf(20.0, float(target["foot"]) * 1.6)
	await _shot(cam, c + Vector3(d, d * 0.55, d), c, 50.0, "a_iso_a.png")
	await _shot(cam, c + Vector3(-d, d * 0.35, -d * 0.6), c, 50.0, "a_iso_b.png")
	await _shot(cam, c + Vector3(0.0, d * 1.6, 0.1), c, 50.0, "a_iso_top.png")
	print("A done")
