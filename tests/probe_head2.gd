extends SceneTree

func _count(img: Image) -> int:
	var bg := img.get_pixel(2, 2)
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if abs(c.r - bg.r) > 0.03 or abs(c.g - bg.g) > 0.03 or abs(c.b - bg.b) > 0.03:
				n += 1
	return n

func _shot(label: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	print("HEAD %s px=%d" % [label, _count(img)])
	img.save_png("res://../frames/hd_%s.png" % label)

func _initialize() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.15, 0.15, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	we.environment = env
	root.add_child(we)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-40, 30, 0)
	root.add_child(dl)

	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 3:
		await process_frame
	var head: MeshInstance3D = null
	for n in sc.find_children("*", "MeshInstance3D", true, false):
		if String(n.name) == "ev0001":
			head = n
	if head == null:
		print("HEAD not found")
		quit()
		return
	var am: ArrayMesh = head.mesh
	print("HEAD surf=%d shapes=%d skin=%s" % [am.get_surface_count(), am.get_blend_shape_count(), str(head.skin != null)])
	var aabb := am.get_aabb()
	print("HEAD aabb pos=%s size=%s" % [aabb.position, aabb.size])
	# detach: a clean instance with the same mesh and material, no animation
	var holder := Node3D.new()
	root.add_child(holder)
	var sk := Skeleton3D.new()
	sk.name = "Skel"
	sk.add_bone("b0")
	sk.transform = Transform3D.IDENTITY.scaled(Vector3.ONE)
	holder.add_child(sk)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.name = "hd"
	for s in am.get_surface_count():
		var m: Material = head.get_surface_override_material(s)
		if m == null and am.surface_get_material(s) != null:
			m = am.surface_get_material(s)
		mi.set_surface_override_material(s, m)
	sk.add_child(mi)
	mi.skin = head.skin
	mi.skeleton = mi.get_path_to(sk)
	var cam := Camera3D.new()
	var c := aabb.get_center()
	cam.position = c + Vector3(0, 0, 0.45)
	cam.look_at_from_position(c + Vector3(0, 0, 0.45), c, Vector3.UP)
	cam.current = true
	root.add_child(cam)
	await _shot("w0")
	for i in am.get_blend_shape_count():
		mi.set_blend_shape_value(i, 0.0)
	mi.set_blend_shape_value(3, 0.693)
	await _shot("w3_0693")
	mi.set_blend_shape_value(3, 0.0)
	mi.set_blend_shape_value(1, 0.5)
	await _shot("w1_05")
	quit()
