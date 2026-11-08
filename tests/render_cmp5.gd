extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"
const GLB = "/home/user/workspace/refvillage/model.glb"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D

func _initialize() -> void:
	_go()

func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.4
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -120.0, 0.0)
	sun.light_energy = 2.2
	sun.shadow_enabled = false
	world.add_child(sun)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	cam.current = true
	world.add_child(cam)

	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var holder: Node3D = res["root"]
	world.add_child(holder)
	for i in 3:
		await process_frame
	var box: AABB = _box(holder)
	print("BOX ours meshes=%d size=(%.1f,%.1f,%.1f) centre=(%.1f,%.1f,%.1f)" % [_n(holder),
			box.size.x, box.size.y, box.size.z, box.get_center().x, box.get_center().y, box.get_center().z])
	await _shots("r101_ours", box)
	holder.queue_free()
	for i in 3:
		await process_frame

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err: int = doc.append_from_file(GLB, state)
	print("GLB load=%d" % err)
	if err == OK:
		var node: Node = doc.generate_scene(state)
		world.add_child(node)
		for i in 3:
			await process_frame
		var gbox: AABB = _box(node)
		print("BOX glb meshes=%d size=(%.1f,%.1f,%.1f) centre=(%.1f,%.1f,%.1f)" % [_n(node),
				gbox.size.x, gbox.size.y, gbox.size.z, gbox.get_center().x, gbox.get_center().y, gbox.get_center().z])
		await _shots("r101_glb", gbox)
	print("DONE")
	quit()

func _shots(prefix: String, box: AABB) -> void:
	var c: Vector3 = box.get_center()
	var s: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	await _shot(prefix + "_wide", c + Vector3(s * 0.15, s * 0.55, s * 0.95), c)
	await _shot(prefix + "_top", c + Vector3(0.0, s * 1.15, 0.8), c)
	await _shot(prefix + "_in", c + Vector3(-s * 0.3, 2.2, s * 0.28), c)

func _shot(nm: String, from: Vector3, to: Vector3) -> void:
	cam.look_at_from_position(from, to)
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	print("SHOT ", nm)

func _collect(n: Node, acc: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		acc.append((n as MeshInstance3D).global_transform * (n as MeshInstance3D).mesh.get_aabb())
	for c in n.get_children():
		_collect(c, acc)

func _n(n: Node) -> int:
	var acc: Array = []
	_collect(n, acc)
	return acc.size()

func _box(n: Node) -> AABB:
	var acc: Array = []
	_collect(n, acc)
	if acc.is_empty():
		return AABB()
	var out: AABB = acc[0]
	for i in range(1, acc.size()):
		out = out.merge(acc[i])
	return out
