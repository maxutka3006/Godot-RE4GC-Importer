extends SceneTree

func _v3(flat: bool, dz: float) -> Variant:
	var p := [Vector3(-0.5,-0.5,dz), Vector3(0.5,-0.5,dz), Vector3(0.5,0.5,dz), Vector3(-0.5,0.5,dz)]
	if flat:
		var f := PackedFloat32Array()
		for q in p:
			f.append_array([q.x, q.y, q.z])
		return f
	return PackedVector3Array(p)

func _try(name: String, base_flat: bool, blend_flat: bool, only_vertex: bool, with_normal: bool) -> void:
	var am := ArrayMesh.new()
	am.add_blend_shape("s0")
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v3(base_flat, 0.0)
	if with_normal:
		arr[Mesh.ARRAY_NORMAL] = _v3(base_flat, 1.0)
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2, 0,2,3])
	var b: Array = []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = _v3(blend_flat, 0.3)
	if with_normal and not only_vertex:
		b[Mesh.ARRAY_NORMAL] = _v3(blend_flat, 1.0)
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [b])
	print("%-46s surfaces=%d" % [name, am.get_surface_count()])

func _initialize() -> void:
	_try("base vec3, blend vec3, vertex only, no normal", false, false, true, false)
	_try("base vec3, blend vec3, vertex only, with normal", false, false, true, true)
	_try("base vec3, blend vec3, vertex+normal, with normal", false, false, false, true)
	_try("base vec3, blend flat, vertex only, with normal", false, true, true, true)
	_try("base flat, blend flat, vertex only, with normal", true, true, true, true)
	_try("base flat, blend vec3, vertex only, with normal", true, false, true, true)
	quit(0)
