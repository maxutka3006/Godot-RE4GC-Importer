extends SceneTree

var cam: Camera3D

func _quad(with_shape: bool, skinned: bool) -> ArrayMesh:
	var am := ArrayMesh.new()
	if with_shape:
		am.add_blend_shape("s0")
	var verts := PackedVector3Array([Vector3(-1,-1,0), Vector3(1,-1,0), Vector3(1,1,0), Vector3(-1,1,0)])
	var nrm := PackedVector3Array([Vector3(0,0,1), Vector3(0,0,1), Vector3(0,0,1), Vector3(0,0,1)])
	var idx := PackedInt32Array([0,1,2, 0,2,3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	if skinned:
		arr[Mesh.ARRAY_BONES] = PackedInt32Array([0,0,0,0, 0,0,0,0, 0,0,0,0, 0,0,0,0])
		arr[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array([1,0,0,0, 1,0,0,0, 1,0,0,0, 1,0,0,0])
	var shapes: Array = []
	if with_shape:
		var bs: Array = []
		bs.resize(Mesh.ARRAY_MAX)
		bs[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1,-1,0.8), Vector3(1,-1,0.8), Vector3(1,1,0.8), Vector3(-1,1,0.8)])
		bs[Mesh.ARRAY_NORMAL] = nrm
		shapes.append(bs)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, shapes)
	return am

func _count(img: Image) -> int:
	var bg := img.get_pixel(2, 2)
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if abs(c.r - bg.r) > 0.03 or abs(c.g - bg.g) > 0.03 or abs(c.b - bg.b) > 0.03:
				n += 1
	return n

func _probe(label: String, with_shape: bool, skinned: bool, weight: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _quad(with_shape, skinned)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.2, 0.2)
	mi.set_surface_override_material(0, mat)
	if skinned:
		var sk := Skeleton3D.new()
		sk.add_bone("b0")
		var skin := Skin.new()
		skin.add_bind(0, Transform3D.IDENTITY)
		sk.skin = skin
		sk.add_child(mi)
		mi.skin = skin
		root.add_child(sk)
	else:
		root.add_child(mi)
	if with_shape:
		mi.set_blend_shape_value(0, weight)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	print("PROBE %s surfaces=%d shapes=%d px=%d" % [label, mi.mesh.get_surface_count(), mi.mesh.get_blend_shape_count(), _count(img)])
	img.save_png("res://../frames/bs_%s.png" % label)
	mi.get_parent().queue_free()
	await process_frame

func _initialize() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.2, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.0
	we.environment = env
	root.add_child(we)
	cam = Camera3D.new()
	cam.position = Vector3(0, 0, 4)
	cam.current = true
	root.add_child(cam)
	await process_frame
	await _probe("plain", false, false, 0.0)
	await _probe("shape_w0", true, false, 0.0)
	await _probe("shape_w1", true, false, 1.0)
	await _probe("skin_shape_w0", true, true, 0.0)
	await _probe("skin_shape_w1", true, true, 1.0)
	quit()
