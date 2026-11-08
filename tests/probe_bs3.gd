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

func _mesh(with_shape: bool, extra: bool) -> ArrayMesh:
	var am := ArrayMesh.new()
	if with_shape:
		am.add_blend_shape("s0")
	var verts := PackedVector3Array([Vector3(-1,-1,0), Vector3(1,-1,0), Vector3(1,1,0), Vector3(-1,1,0)])
	var nrm := PackedVector3Array([Vector3(0,0,1), Vector3(0,0,1), Vector3(0,0,1), Vector3(0,0,1)])
	var idx := PackedInt32Array([0,2,1, 0,3,2])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	arr[Mesh.ARRAY_BONES] = PackedInt32Array([0,0,0,0, 0,0,0,0, 0,0,0,0, 0,0,0,0])
	arr[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array([1,0,0,0, 1,0,0,0, 1,0,0,0, 1,0,0,0])
	if extra:
		arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0,0), Vector2(1,0), Vector2(1,1), Vector2(0,1)])
	var shapes: Array = []
	if with_shape:
		var bs: Array = []
		bs.resize(Mesh.ARRAY_MAX)
		bs[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1,-1,0.8), Vector3(1,-1,0.8), Vector3(1,1,0.8), Vector3(-1,1,0.8)])
		bs[Mesh.ARRAY_NORMAL] = nrm
		shapes.append(bs)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, shapes)
	return am

func _probe(label: String, with_shape: bool, extra: bool, weight: float) -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var sk := Skeleton3D.new()
	sk.name = "Skel"
	sk.add_bone("b0")
	holder.add_child(sk)
	var skin := Skin.new()
	skin.add_bind(0, Transform3D.IDENTITY)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(with_shape, extra)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.2, 0.2)
	mi.set_surface_override_material(0, mat)
	sk.add_child(mi)
	mi.skin = skin
	mi.skeleton = mi.get_path_to(sk)
	if with_shape:
		mi.set_blend_shape_value(0, weight)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	print("PROBE %s surf=%d shapes=%d px=%d" % [label, mi.mesh.get_surface_count(), mi.mesh.get_blend_shape_count(), _count(root.get_texture().get_image())])
	holder.queue_free()
	await process_frame

func _initialize() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.2, 0.2)
	we.environment = env
	root.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 4)
	cam.current = true
	root.add_child(cam)
	await process_frame
	await _probe("skin_w0", false, false, 0.0)
	await _probe("skin_shape_w0", true, false, 0.0)
	await _probe("skin_shape_w1", true, false, 1.0)
	await _probe("skin_full_w0", true, true, 0.0)
	await _probe("skin_full_w1", true, true, 1.0)
	quit()
