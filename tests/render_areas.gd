extends SceneTree
## r100 built once per BLK trigger area: the area's own block plus the blocks its link record
## names, which is the set the game keeps in memory while the player stands there.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/areasg/"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.12, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.65, 0.66, 0.70)
	e.ambient_light_energy = 1.0
	we.environment = e
	get_root().add_child(we)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	dl.light_energy = 1.1
	get_root().add_child(dl)

	var st: Dictionary = SL.load_stage(PATH)
	var blk: Dictionary = RS.blk_areas(st)
	print("A ok=%s blocks=%d areas=%d" % [str(blk.get("ok")), int(blk.get("blocks")),
			int(blk.get("areas"))])
	var map: Dictionary = blk.get("map", {})
	for a in map:
		print("A area %d -> blocks %s" % [int(a), str(map[a])])

	for a in int(blk.get("areas", 0)):
		var res: Dictionary = RS.build(st, {"block_area": a, "textures": true,
			"sat_ground": true, "sat_ground_slopes": true, "sat_ground_tile": 8})
		if not res.get("ok", false):
			print("A area %d build failed: %s" % [a, str(res.get("error"))])
			continue
		var root: Node3D = res.root
		get_root().add_child(root)
		await process_frame
		var parts := 0
		var box := AABB()
		var first := true
		var names := []
		for c in root.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null:
				continue
			parts += 1
			var node := str(mi.get_parent().name)
			if not names.has(node):
				names.append(node)
			var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
			box = bb if first else box.merge(bb)
			first = false
		print("A area %d meshes=%d nodes=%s box=%s err=%d" % [a, parts, str(names), str(box),
				(res["stats"]["errors"] as Array).size()])
		await _shot(box, OUT + "area%d.png" % a)
		root.queue_free()
		await process_frame
	print("A done")
	quit()


func _shot(box: AABB, out: String) -> void:
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 4000.0
	var c: Vector3 = box.get_center()
	var r: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	cam.position = c + Vector3(-r * 0.75, r * 0.55, r * 0.85)
	get_root().add_child(cam)
	cam.look_at(c, Vector3.UP)
	cam.current = true
	await process_frame
	await process_frame
	var img := get_root().get_viewport().get_texture().get_image()
	img.save_png(out)
	cam.queue_free()
	await process_frame
