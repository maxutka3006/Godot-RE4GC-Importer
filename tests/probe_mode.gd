extends SceneTree

func _count(img: Image) -> int:
	var bg := img.get_pixel(2, 2)
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if abs(c.r-bg.r) > 0.03 or abs(c.g-bg.g) > 0.03 or abs(c.b-bg.b) > 0.03:
				n += 1
	return n

func _quad(n_shapes: int, mode: int) -> ArrayMesh:
	var am := ArrayMesh.new()
	am.blend_shape_mode = mode
	for s in n_shapes:
		am.add_blend_shape("s%d" % s)
	var verts := PackedVector3Array([Vector3(-1,-1,0), Vector3(1,-1,0), Vector3(1,1,0), Vector3(-1,1,0)])
	var nrm := PackedVector3Array([Vector3(0,0,1), Vector3(0,0,1), Vector3(0,0,1), Vector3(0,0,1)])
	var idx := PackedInt32Array([0,1,2,0,2,3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var shapes: Array = []
	for s in n_shapes:
		shapes.append(verts.duplicate())
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, shapes)
	return am

func _probe(n_shapes: int, mode: int) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _quad(n_shapes, mode)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1,0.3,0.2)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	root.add_child(mi)
	var c := Camera3D.new()
	c.position = Vector3(0,0,4)
	root.add_child(c)
	c.current = true
	if n_shapes > 0:
		mi.set_blend_shape_value(0, 1.0)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	print("MODE shapes=", n_shapes, " mode=", mode, " px=", _count(root.get_texture().get_image()))
	mi.queue_free(); c.queue_free()
	for i in 3:
		await process_frame

func _initialize() -> void:
	root.size = Vector2i(320, 240)
	await _probe(1, Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	await _probe(2, Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	await _probe(2, Mesh.BLEND_SHAPE_MODE_RELATIVE)
	await _probe(3, Mesh.BLEND_SHAPE_MODE_RELATIVE)
	await _probe(29, Mesh.BLEND_SHAPE_MODE_RELATIVE)
	quit()
