extends SceneTree
## r101 with the tiled SAT ground: the floor is the collision surface, its art is the material of
## the room's own widest flat opaque work, UVs run along world XZ so the pattern repeats.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/r101art/"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"sat_ground": true, "sat_ground_tex": -1,
			"sat_ground_tile": 8, "textures": true, "etc_models": true})
	var s: Dictionary = res.get("stats", {})
	print("R ok=", res.get("ok"), " tris=", s.get("triangles"), " placed=", s.get("placed"),
			" ground_polys=", s.get("sat_ground_polys"), " ground_tris=", s.get("sat_ground_tris"),
			" errors=", s.get("errors", []).size())
	var scene := Node3D.new()
	get_root().add_child(scene)
	scene.add_child(res.root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.45, 0.17)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.60, 0.58)
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	scene.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 38.0, 0.0)
	sun.light_energy = 1.15
	scene.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 900.0
	scene.add_child(cam)
	cam.current = true
	var views := [
		{"name": "b1_iso", "pos": Vector3(30.0, 22.0, 30.0), "at": Vector3(2.0, 2.0, -6.0)},
		{"name": "b2_leon", "pos": Vector3(-9.7, 2.6, 7.0), "at": Vector3(-11.0, 0.4, -6.0)},
		{"name": "b3_street", "pos": Vector3(14.0, 2.0, 2.0), "at": Vector3(-16.0, 1.0, -8.0)},
		{"name": "b4_high", "pos": Vector3(0.0, 46.0, 52.0), "at": Vector3(0.0, 0.0, -8.0)},
	]
	for v in views:
		var pos: Vector3 = v["pos"]
		var at: Vector3 = v["at"]
		var dir: Vector3 = (at - pos).normalized()
		cam.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), pos)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = get_root().get_texture().get_image()
		img.save_png(OUT + str(v["name"]) + ".png")
		print("R shot ", v["name"], " cam=", pos)
	print("R done")
	quit(0)
