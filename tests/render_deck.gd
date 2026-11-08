extends SceneTree
## Same probe as before, with the frame wait that the stale-transform trap needs: reading
## global_transform right after add_child returns identity for every node.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/deck/"

var decks: Array = []


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.10, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.80, 0.86)
	env.ambient_light_energy = 0.7
	we.environment = env
	root.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, -40, 0)
	l.light_energy = 1.2
	root.add_child(l)
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"block_area": 1, "textures": true,
		"sat_ground": true, "sat_ground_tile": 8.0, "dedupe_overlap": 0.6})
	if not res.get("ok", false):
		print("K build_fail %s" % str(res.get("error", "")))
		quit()
		return
	var stats: Dictionary = res.get("stats", {})
	print("K meshes=%d deduped=%d err=%d" % [int(stats.get("meshes", 0)),
		int(stats.get("deduped", 0)), (stats.get("errors", []) as Array).size()])
	var room: Node3D = res["root"]
	root.add_child(room)
	await process_frame
	await process_frame
	_scan(room)
	print("K decks=%d" % decks.size())
	var box := AABB()
	var first := true
	for d in decks:
		var mi: MeshInstance3D = d["mi"]
		var p: Vector3 = mi.global_transform.origin
		var r: Vector3 = mi.global_transform.basis.get_euler() * (180.0 / PI)
		var s: Vector3 = mi.global_transform.basis.get_scale()
		print("K deck n=%d grp=%s pos=(%.2f, %.2f, %.2f) rot=(%.1f, %.1f, %.1f) scale=(%.2f, %.2f, %.2f)" % [
			int(d["n"]), str(d["grp"]), p.x, p.y, p.z, r.x, r.y, r.z, s.x, s.y, s.z])
		var b: AABB = _world_box(mi)
		if first:
			box = b
			first = false
		else:
			box = box.merge(b)
	print("K box pos=(%.2f, %.2f, %.2f) size=(%.2f, %.2f, %.2f)" % [box.position.x,
		box.position.y, box.position.z, box.size.x, box.size.y, box.size.z])
	_hide_others(room)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.95, 0.12, 0.10)
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for d in decks:
		(d["mi"] as MeshInstance3D).material_override = red
	var c: Vector3 = box.get_center()
	var half: float = maxf(box.size.x, box.size.z) * 0.62 + 14.0
	await _shot(c + Vector3(0.4, half * 1.35, half * 0.45), c, OUT + "deck_top.png")
	await _shot(c + Vector3(-half * 0.85, 8.0, half * 0.85), c, OUT + "deck_iso.png")
	print("K done")
	quit()


func _scan(n: Node) -> void:
	for c in n.get_children():
		var mi := c as MeshInstance3D
		if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var sz: Vector3 = mi.mesh.get_aabb().size
			if absf(sz.x - 35.83) < 0.3 and absf(sz.y - 4.38) < 0.3 and absf(sz.z - 16.97) < 0.3:
				decks.append({"mi": mi, "n": decks.size(), "grp": str(mi.get_parent().name)})
		_scan(c)


func _hide_others(n: Node) -> void:
	for c in n.get_children():
		var mi := c as MeshInstance3D
		if mi != null:
			var keep := false
			for d in decks:
				if d["mi"] == mi:
					keep = true
					break
			if not keep:
				mi.visible = false
		_hide_others(c)


func _world_box(mi: MeshInstance3D) -> AABB:
	var a: AABB = mi.mesh.get_aabb()
	var t: Transform3D = mi.global_transform
	var out := AABB(t * a.position, Vector3.ZERO)
	for i in range(8):
		var p: Vector3 = a.position + Vector3(a.size.x * float(i & 1),
			a.size.y * float((i >> 1) & 1), a.size.z * float((i >> 2) & 1))
		out = out.expand(t * p)
	return out


func _shot(pos: Vector3, target: Vector3, path: String) -> void:
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.1
	cam.far = 900.0
	root.add_child(cam)
	cam.global_position = pos
	cam.look_at(target, Vector3.UP)
	cam.current = true
	for i in range(3):
		await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("K shot %s pos=(%.1f, %.1f, %.1f)" % [path.get_file(), pos.x, pos.y, pos.z])
	cam.queue_free()
