extends SceneTree
## The GLB reference and our r101 side by side, both auto framed to their own bounding box and
## shot from the same iso and top angles: shape and composition compare directly, scale does not.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const R101 := "/home/user/workspace/re4data/St1/r101.das"
const GLB := "/home/user/workspace/refvillage/model.glb"
const OUT := "/home/user/workspace/frames/refcmp/"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.42, 0.51, 0.66)
	sm.sky_horizon_color = Color(0.72, 0.75, 0.78)
	sm.ground_bottom_color = Color(0.28, 0.27, 0.25)
	sm.ground_horizon_color = Color(0.55, 0.54, 0.50)
	sky.sky_material = sm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.0
	we.environment = e
	get_root().add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_energy = 1.15
	get_root().add_child(sun)

	# our room first
	var st: Dictionary = SL.load_stage(R101)
	var ours: Dictionary = RS.build(st, {"textures": true, "sat_ground": true,
		"sat_ground_slopes": true, "sat_ground_tile": 6, "dedupe_overlap": 0.6})
	if ours.get("ok", false):
		var rn: Node3D = ours["root"]
		get_root().add_child(rn)
		print("R ours ok meshes=%d" % int((ours["stats"] as Dictionary).get("meshes", 0)))
	else:
		print("R ours FAILED %s" % str(ours.get("error", "")))

	# the reference
	var doc := GLTFDocument.new()
	var gs := GLTFState.new()
	var err: int = doc.append_from_file(GLB, gs)
	if err == OK:
		var scene: Node3D = doc.generate_scene(gs)
		if scene != null:
			scene.name = "Reference"
			get_root().add_child(scene)
			print("R glb ok nodes=%d" % _count(scene, 0))
		else:
			print("R glb scene null")
	else:
		print("R glb load failed err=%d" % err)

	for i in range(6):
		await process_frame

	for pair in [["ours", _find("ours_root")], ["ref", _find("Reference")]]:
		pass
	await _shoot_all("ours", _first_mesh_root("BlockDAS00", "Block00", "SATGround"))
	await _shoot_all("ref", _find("Reference"))
	print("R done")
	quit()


func _first_mesh_root(a: String, b: String, c: String) -> Node3D:
	for n in [a, b, c]:
		var p: Node = get_root().find_child(n, true, false)
		if p != null:
			return p.get_parent() as Node3D
	return null


func _find(n: String) -> Node3D:
	var p: Node = get_root().find_child(n, true, false)
	return p as Node3D


func _count(n: Node, acc: int) -> int:
	var c := acc
	if n is MeshInstance3D:
		c += 1
	for ch in n.get_children():
		c = _count(ch, c)
	return c


func _shoot_all(tag: String, n: Node3D) -> void:
	if n == null:
		print("R %s missing" % tag)
		return
	var box := _world_aabb(n)
	if box.size.length() < 0.01:
		print("R %s empty box" % tag)
		return
	var c: Vector3 = box.get_center()
	print("R %s box pos=%s size=%s" % [tag, str(box.position), str(box.size)])
	var fov := 50.0
	var radius: float = box.size.length() * 0.5
	var dist: float = radius / tan(deg_to_rad(fov * 0.5)) * 1.15
	await _shot(c + Vector3(1.0, 0.72, 1.0).normalized() * dist, c, fov, OUT + tag + "_iso.png")
	await _shot(c + Vector3(0.02, 1.0, 0.02).normalized() * dist, c, fov, OUT + tag + "_top.png")


func _world_aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	var stack: Array = [n]
	var guard := 0
	while not stack.is_empty() and guard < 20000:
		guard += 1
		var cur: Node = stack.pop_back()
		for ch in cur.get_children():
			stack.append(ch)
		if cur is MeshInstance3D and (cur as MeshInstance3D).mesh != null:
			var mi := cur as MeshInstance3D
			var b: AABB = mi.global_transform * mi.mesh.get_aabb()
			if first:
				box = b
				first = false
			else:
				box = box.merge(b)
	return box


func _shot(cam_pos: Vector3, target: Vector3, fov: float, path: String) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	cam.near = 0.2
	cam.far = 6000.0
	get_root().add_child(cam)
	cam.global_position = cam_pos
	cam.look_at(target, Vector3.UP)
	cam.current = true
	for i in range(4):
		await process_frame
	var img: Image = get_root().get_texture().get_image()
	img.save_png(path)
	print("R shot %s" % path.get_file())
	cam.queue_free()
	await process_frame
