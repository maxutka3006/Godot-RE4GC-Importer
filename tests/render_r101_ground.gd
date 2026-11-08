extends SceneTree
## r101 on a flat green background with the new "Ground from SAT collision" option on: the walkable
## floor of the collision is built as real geometry, because the room ships no ground art of its own.
## Three views: a wide isometric over the whole room, an eye-level one from the village ground and a
## close one over the strip where the imported floor stops short of Leon's spawn at (-9.7, 1.96).
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/r101ground/"


func _initialize() -> void:
	await _run()
	quit(0)


func _shot(root: Window, cam: Camera3D, name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("R shot ", name, " cam=", cam.global_position)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var stage: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(stage, {"sat_ground": true, "etc_models": true})
	var root3d := Node3D.new()
	get_root().add_child(root3d)
	root3d.add_child(res.root)
	var st: Dictionary = res.stats
	print("R ok=", res.ok, " tris=", st.get("triangles", 0), " placed=", st.get("placed", 0),
			" ground_polys=", st.get("sat_ground_polys", 0), " ground_tris=", st.get("sat_ground_tris", 0),
			" errors=", st.get("errors", []).size())
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.85, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	root3d.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 1.35
	root3d.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 60
	cam.far = 4000
	root3d.add_child(cam)
	cam.current = true

	var views := [
		{"name": "g1_iso", "pos": Vector3(46.0, 47.0, 37.0), "at": Vector3(6.0, 2.0, -3.0)},
		{"name": "g2_leon", "pos": Vector3(-9.7, 2.6, 7.0), "at": Vector3(-11.0, 0.4, -6.0)},
		{"name": "g3_gap", "pos": Vector3(10.0, 30.0, 30.0), "at": Vector3(-10.0, 0.0, -2.0)},
		{"name": "g4_west", "pos": Vector3(-34.0, 18.0, 22.0), "at": Vector3(-6.0, 0.5, -4.0)},
	]
	for v in views:
		cam.global_position = v["pos"]
		cam.look_at(v["at"], Vector3.UP)
		await _shot(get_root(), cam, str(v["name"]))
	print("R done")
