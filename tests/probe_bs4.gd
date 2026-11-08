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

func _mesh(n_shapes: int, nvtx: int, skinned: bool) -> ArrayMesh:
	var am := ArrayMesh.new()
	for s in n_shapes:
		am.add_blend_shape("s%d" % s)
	var verts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var wts := PackedFloat32Array()
	# a strip of quads, nvtx vertices
	var cols := int(ceil(sqrt(float(nvtx) / 4.0)))
	var used := 0
	for gy in cols:
		for gx in cols:
			if used + 4 > nvtx:
				break
			var x0 := -1.0 + 2.0 * float(gx) / float(cols)
			var y0 := -1.0 + 2.0 * float(gy) / float(cols)
			var d := 2.0 / float(cols)
			verts.append_array([Vector3(x0, y0, 0), Vector3(x0+d, y0, 0), Vector3(x0+d, y0+d, 0), Vector3(x0, y0+d, 0)])
			for k in 4:
				nrm.append(Vector3(0, 0, 1))
				col.append(Color.WHITE)
				uv.append(Vector2.ZERO)
				bones.append_array([0, 0, 0, 0])
				wts.append_array([1, 0, 0, 0])
			var b := used
			idx.append_array([b, b+2, b+1, b, b+3, b+2])
			used += 4
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	if skinned:
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = wts
	var shapes: Array = []
	for s in n_shapes:
		var bs: Array = []
		bs.resize(Mesh.ARRAY_MAX)
		var pv := PackedVector3Array()
		for v in verts:
			pv.append(v + Vector3(0, 0, 0.5))
		bs[Mesh.ARRAY_VERTEX] = pv
		bs[Mesh.ARRAY_NORMAL] = nrm
		shapes.append(bs)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, shapes)
	return am

func _probe(n_shapes: int, nvtx: int, skinned: bool, weight: float) -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var sk := Skeleton3D.new()
	sk.name = "Skel"
	sk.add_bone("b0")
	holder.add_child(sk)
	var skin := Skin.new()
	skin.add_bind(0, Transform3D.IDENTITY)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(n_shapes, nvtx, skinned)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.2, 0.2)
	mi.set_surface_override_material(0, mat)
	sk.add_child(mi)
	mi.skin = skin
	mi.skeleton = mi.get_path_to(sk)
	for i in n_shapes:
		mi.set_blend_shape_value(i, weight)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	print("BS shapes=%d vtx=%d skin=%s w=%.1f surf=%d px=%d" % [n_shapes, mi.mesh.surface_get_array_len(0), str(skinned), weight, mi.mesh.get_surface_count(), _count(root.get_texture().get_image())])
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
	cam.position = Vector3(0, 0, 3)
	cam.current = true
	root.add_child(cam)
	await process_frame
	await _probe(2, 1448, true, 1.0)
	await _probe(3, 1448, true, 1.0)
	await _probe(4, 1448, true, 1.0)
	await _probe(5, 1448, true, 1.0)
	await _probe(6, 1448, true, 1.0)
	await _probe(7, 1448, true, 1.0)
	await _probe(8, 300, true, 1.0)
	await _probe(29, 300, true, 1.0)
	quit()
