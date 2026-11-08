extends SceneTree
## Which mesh paints the black patches? Every mesh gets a unique flat colour, the frame is taken,
## and the colour under each black screen point names the mesh that draws there.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g100n/"
const PTS := [Vector2(450, 350), Vector2(820, 280), Vector2(150, 470), Vector2(600, 430),
		Vector2(250, 380), Vector2(900, 330), Vector2(1050, 500)]


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0)
	we.environment = e
	get_root().add_child(we)
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"block_area": 1, "textures": true,
		"sat_ground": true, "sat_ground_slopes": true, "sat_ground_tile": 8,
		"room_works": true, "dedupe_overlap": 0.6})
	if not res.get("ok", false):
		print("N build failed: %s" % str(res.get("error")))
		return
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame
	await process_frame
	var gbox := AABB()
	var gn: Node = root.find_child("SATGround", true, false)
	if gn != null:
		var gf := true
		for c in gn.find_children("*", "MeshInstance3D", true, false):
			var mi2 := c as MeshInstance3D
			if mi2.mesh == null:
				continue
			var bb2: AABB = mi2.global_transform * mi2.mesh.get_aabb()
			gbox = bb2 if gf else gbox.merge(bb2)
			gf = false
	var c3: Vector3 = gbox.get_center()
	var all: Array = root.find_children("*", "MeshInstance3D", true, false)
	var names: Array = []
	var idx := 0
	for c in all:
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color8(idx & 0xFF, (idx >> 8) & 0xFF, 200, 255)
		mi.material_override = m
		names.append("%s/%s" % [mi.get_parent().name, mi.name])
		idx += 1
	print("N meshes=%d" % idx)
	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.far = 4000.0
	get_root().add_child(cam)
	cam.global_position = Vector3(c3.x + 22.0, 4.0, c3.z - 22.0)
	cam.look_at(Vector3(c3.x - 18.0, 0.4, c3.z + 8.0), Vector3.UP)
	await process_frame
	await process_frame
	await process_frame
	var img := get_root().get_viewport().get_texture().get_image()
	img.save_png(OUT + "g_idx.png")
	for p in PTS:
		var col := img.get_pixel(int(p.x), int(p.y))
		var i2: int = int(col.r8) + int(col.g8) * 256
		var nm: String = str(names[i2]) if i2 >= 0 and i2 < names.size() else "?"
		print("N point %s rgb=(%d,%d,%d) idx=%d mesh=%s" % [str(p), col.r8, col.g8, col.b8, i2, nm])
	print("N done")
	quit()
