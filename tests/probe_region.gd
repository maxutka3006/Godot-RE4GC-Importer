extends SceneTree

func _shot(path: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)

func _initialize() -> void:
	var vp := root
	vp.size = Vector2i(400, 300)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 3)
	root.add_child(cam)
	var mi := MeshInstance3D.new()
	var am := ArrayMesh.new()
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	var vs := PackedVector3Array([Vector3(-0.5, -0.5, 0), Vector3(0.5, -0.5, 0), Vector3(0.5, 0.5, 0)])
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = am
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0.2, 0.2)
	am.surface_set_material(0, mat)
	root.add_child(mi)
	print("R surf=", am.get_surface_count(), " fmt=", am.surface_get_format(0))
	await _shot("res://../frames/rg_a.png")
	var vs2 := PackedVector3Array([Vector3(-1.2, -1.2, 0), Vector3(0.2, -1.2, 0), Vector3(0.2, 0.2, 0)])
	am.surface_update_vertex_region(0, 0, vs2.to_byte_array())
	await _shot("res://../frames/rg_b.png")
	var a: Image = Image.load_from_file("res://../frames/rg_a.png")
	var b: Image = Image.load_from_file("res://../frames/rg_b.png")
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) > 0.02:
				n += 1
	print("DIFF px=", n)
	quit()
