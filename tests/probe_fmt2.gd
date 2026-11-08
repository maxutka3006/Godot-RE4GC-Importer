extends SceneTree

func V(dz: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-0.5,-0.5,dz), Vector3(0.5,-0.5,dz), Vector3(0.5,0.5,dz), Vector3(-0.5,0.5,dz)])

func N() -> PackedVector3Array:
	return PackedVector3Array([Vector3(0,0,1), Vector3(0,0,1), Vector3(0,0,1), Vector3(0,0,1)])

func C() -> PackedColorArray:
	return PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])

func UV() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0,0), Vector2(1,0), Vector2(1,1), Vector2(0,1)])

func B() -> PackedInt32Array:
	return PackedInt32Array([0,0,0,0, 0,0,0,0, 0,0,0,0, 0,0,0,0])

func W() -> PackedFloat32Array:
	return PackedFloat32Array([1,0,0,0, 1,0,0,0, 1,0,0,0, 1,0,0,0])

func _try(name: String, base_keys: Array, blend_keys: Array) -> void:
	var am := ArrayMesh.new()
	am.add_blend_shape("s0")
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2, 0,2,3])
	for k in base_keys:
		match int(k):
			Mesh.ARRAY_VERTEX: arr[k] = V(0.0)
			Mesh.ARRAY_NORMAL: arr[k] = N()
			Mesh.ARRAY_COLOR: arr[k] = C()
			Mesh.ARRAY_TEX_UV: arr[k] = UV()
			Mesh.ARRAY_BONES: arr[k] = B()
			Mesh.ARRAY_WEIGHTS: arr[k] = W()
	var b: Array = []
	b.resize(Mesh.ARRAY_MAX)
	for k in blend_keys:
		match int(k):
			Mesh.ARRAY_VERTEX: b[k] = V(0.3)
			Mesh.ARRAY_NORMAL: b[k] = N()
			Mesh.ARRAY_COLOR: b[k] = C()
			Mesh.ARRAY_TEX_UV: b[k] = UV()
			Mesh.ARRAY_BONES: b[k] = B()
			Mesh.ARRAY_WEIGHTS: b[k] = W()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [b])
	print("%-56s surfaces=%d" % [name, am.get_surface_count()])

func _initialize() -> void:
	var VN := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]
	_try("base VN+col+uv, blend VN", VN + [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV], VN)
	_try("base VN+col+uv, blend VN+col+uv", VN + [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV], VN + [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV])
	_try("base VN+col, blend VN+col", VN + [Mesh.ARRAY_COLOR], VN + [Mesh.ARRAY_COLOR])
	_try("base VN+uv, blend VN+uv", VN + [Mesh.ARRAY_TEX_UV], VN + [Mesh.ARRAY_TEX_UV])
	_try("base VN+bw, blend VN+bw", VN + [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS], VN + [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS])
	_try("base VN+bw, blend VN", VN + [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS], VN)
	_try("full base, full blend", VN + [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS], VN + [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS])
	quit(0)
