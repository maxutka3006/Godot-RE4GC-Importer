extends SceneTree
## The etc models were scaled by the ETS_DATA padding, which shrank the house to 0.1 mm. With that
## removed, shoot the start frame and a wide view over the house, and print the six largest etc
## models by their box, so the result is a number and not a guess.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g100x/"
const START := Vector3(-99.685, 1.2, -1.343)


func _initialize() -> void:
	await _run()


func _shot(_cam: Camera3D, name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT + name)
	print("X shot ", name)


func _run() -> void:
	get_root().size = Vector2i(1152, 648)
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area_pos": START, "dedupe_overlap": -1})
	if not bool(r.get("ok", false)):
		print("X build failed")
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)
	var st: Dictionary = r.get("stats", {})
	print("X placed=%d meshes=%d etc=%d etc_tris=%d" % [
		int(st.get("placed", 0)), int(st.get("meshes", 0)),
		int(st.get("etc_models", 0)), int(st.get("etc_tris", 0))])
	var em: Node3D = root.get_node_or_null("EtcModels")
	if em != null:
		var big: Array = []
		for mi in em.find_children("*", "MeshInstance3D", true, false):
			var mm: Mesh = (mi as MeshInstance3D).mesh
			if mm == null:
				continue
			var a: AABB = mm.get_aabb()
			big.append([a.size.length(), str(mi.name), a])
		big.sort_custom(func(p, q): return float(p[0]) > float(q[0]))
		for i in range(mini(6, big.size())):
			var a2: AABB = big[i][2]
			print("X etc big %s pos=%s size=%s" % [big[i][1], str(a2.position), str(a2.size)])
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.52, 0.60, 0.70)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.58, 0.60, 0.64)
	e.ambient_light_energy = 1.1
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	get_root().add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	sun.light_energy = 1.4
	get_root().add_child(sun)
	var cam := Camera3D.new()
	get_root().add_child(cam)
	cam.current = true
	cam.near = 0.05
	cam.far = 400.0
	cam.fov = 60.0
	var d := Vector3(sin(2.246), 0.0, cos(2.246))
	cam.look_at_from_position(START, START + d * 14.0, Vector3.UP)
	await _shot(cam, "x_start.png")
	cam.fov = 70.0
	cam.look_at_from_position(START + Vector3(6.0, 2.5, 6.0), START + d * 26.0, Vector3.UP)
	await _shot(cam, "x_ahead.png")
	cam.fov = 55.0
	cam.look_at_from_position(START + Vector3(26.0, 22.0, 26.0), START + Vector3(0.0, 2.0, -4.0), Vector3.UP)
	await _shot(cam, "x_wide.png")
	print("X done")
