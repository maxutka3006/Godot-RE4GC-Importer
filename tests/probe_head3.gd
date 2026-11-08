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
	dl.rotation_degrees = Vector3(-30, 40, 0)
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
	for n in sc.find_children("*", "MeshInstance3D", true, false):
		if n != head:
			n.visible = false
	var am: ArrayMesh = head.mesh
	var box: AABB = head.global_transform * am.get_aabb()
	var c := box.get_center()
	print("HEAD world center=%s size=%s" % [c, box.size])
	var cam := Camera3D.new()
	var dist: float = maxf(box.size.y, box.size.x) * 1.6
	cam.look_at_from_position(c + Vector3(0.10, 0, dist), c, Vector3.UP)
	cam.current = true
	root.add_child(cam)
	for i in am.get_blend_shape_count():
		head.set_blend_shape_value(i, 0.0)
	await _shot("w0")
	head.set_blend_shape_value(3, 0.693)
	await _shot("w3")
	head.set_blend_shape_value(3, 0.0)
	for i in am.get_blend_shape_count():
		head.set_blend_shape_value(i, 1.0)
	await _shot("wall1")
	quit()
