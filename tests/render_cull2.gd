extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D

func _initialize() -> void:
	_go()

func _add_env(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(1.0, 0.0, 1.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.55, 0.60)
	e.ambient_light_energy = 1.8
	we.environment = e
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -40, 0)
	sun.light_energy = 1.1
	world.add_child(sun)

func _shot(path: String) -> void:
	await process_frame
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path.get_file())

func _disable_cull(node: Node) -> int:
	var n := 0
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var src: Material = mi.mesh.surface_get_material(i)
				if src == null:
					continue
				var m: StandardMaterial3D = src.duplicate()
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				mi.set_surface_override_material(i, m)
				n += 1
	for c in node.get_children():
		n += _disable_cull(c)
	return n

func _go() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	if not st.get("ok", false):
		print("C load fail")
		quit()
		return
	var world := Node3D.new()
	root.add_child(world)
	_add_env(world)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 1200.0
	world.add_child(cam)
	cam.make_current()
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": false})
	if not res.get("ok", false):
		print("C build fail")
		quit()
		return
	var room: Node3D = res.root
	world.add_child(room)
	await process_frame
	var poses := [
		["wide", Vector3(-38.0, 4.5, 26.0), Vector3(12.0, 2.0, -12.0)],
		["close", Vector3(-6.0, 3.0, 8.0), Vector3(6.0, 1.5, -4.0)],
	]
	for p in poses:
		cam.position = p[1]
		cam.look_at(p[2])
		await _shot(OUT + "mag_%s_back.png" % p[0])
	var n: int = _disable_cull(room)
	print("C surfaces=", n)
	for p in poses:
		cam.position = p[1]
		cam.look_at(p[2])
		await _shot(OUT + "mag_%s_none.png" % p[0])
	print("DONE")
	quit()
