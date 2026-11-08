extends SceneTree

func _initialize() -> void:
	var am := ArrayMesh.new()
	am.add_blend_shape("s0")
	var p0 := PackedVector3Array([Vector3(-0.5,-0.5,0), Vector3(0.5,-0.5,0), Vector3(0.5,0.5,0), Vector3(-0.5,0.5,0)])
	var p1 := PackedVector3Array([Vector3(-0.5,-0.5,0.5), Vector3(0.5,-0.5,0.5), Vector3(0.5,0.5,0.5), Vector3(-0.5,0.5,0.5)])
	var nrm := PackedVector3Array([Vector3(0,0,1), Vector3(0,0,1), Vector3(0,0,1), Vector3(0,0,1)])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p0
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2, 0,2,3])
	var b: Array = []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = p1
	b[Mesh.ARRAY_NORMAL] = nrm
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [b])
	print("surfaces=%d shapes=%d" % [am.get_surface_count(), am.get_blend_shape_count()])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0.4, 0.1)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	root.add_child(mi)
	var cam := Camera3D.new()
	cam.look_at_from_position(Vector3(0.9, 0.6, 1.2), Vector3.ZERO)
	root.add_child(cam)
	cam.current = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/mq_w0.png")
	mi.set("blend_shapes/s0", 1.0)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/mq_w1.png")
	print("shot")
	quit(0)
