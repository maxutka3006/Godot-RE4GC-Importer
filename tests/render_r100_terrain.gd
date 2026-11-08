extends SceneTree
## r100 with everything it carries, no "flat only" filter: the room streams five .dat blocks and
## the large thick meshes in them are the terrain around the road, which the flat filter used to
## drop. Cameras cover the whole built bounds and the terrain cluster on its own.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/r100terrain/"


func _box_of(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in n.get_children():
		if m is MeshInstance3D and (m as MeshInstance3D).mesh != null:
			var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
		elif m is Node3D:
			var b2: AABB = _box_of(m)
			if b2.size != Vector3.ZERO:
				box = b2 if first else box.merge(b2)
				first = false
	return box


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": true, "block": -1})
	var s: Dictionary = res.get("stats", {})
	print("R ok=", res.get("ok"), " tris=", s.get("triangles"), " placed=", s.get("placed"),
			" meshes=", s.get("meshes"), " errors=", s.get("errors", []).size())
	var scene := Node3D.new()
	get_root().add_child(scene)
	scene.add_child(res.root)
	var box: AABB = _box_of(res.root)
	var c: Vector3 = box.position + box.size * 0.5
	print("R box pos=", box.position, " size=", box.size, " center=", c)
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
	cam.far = 2000.0
	cam.near = 0.15
	scene.add_child(cam)
	cam.current = true
	# the far cluster sits around x -76..-160, the road around the origin: frame both
	var span: float = maxf(box.size.x, box.size.z)
	var views := [
		{"name": "t1_whole", "pos": Vector3(c.x, box.position.y + span * 1.1 + 30.0, c.z + span * 0.75),
			"at": Vector3(c.x, c.y, c.z)},
		{"name": "t2_top", "pos": Vector3(c.x, box.position.y + span * 1.35 + 40.0, c.z + 0.01),
			"at": Vector3(c.x, c.y, c.z)},
		{"name": "t3_cluster", "pos": Vector3(-60.0, 34.0, 30.0), "at": Vector3(-120.0, 0.0, -40.0)},
		{"name": "t4_low", "pos": Vector3(-70.0, 3.2, -10.0), "at": Vector3(-130.0, 2.0, -45.0)},
		{"name": "t5_road", "pos": Vector3(6.0, 16.0, 34.0), "at": Vector3(-14.0, 1.0, -6.0)},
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
