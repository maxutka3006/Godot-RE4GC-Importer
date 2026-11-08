extends SceneTree
const Parser := preload("res://re4/RE4BinaryParser.gd")
const MB := preload("res://re4/MeshBuilder.gd")

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	var m: Dictionary = MB.parse(bins["event/model/ev0000/ev0001.bin"])
	var am: ArrayMesh = MB.to_array_mesh(m, {"bones": true, "max_shapes": 29})
	print("surfaces=%d shapes=%d" % [am.get_surface_count(), am.get_blend_shape_count()])
	for s in am.get_surface_count():
		var arr: Array = am.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bad := 0
		for q in v:
			if is_nan(q.x) or is_nan(q.y) or is_nan(q.z) or is_inf(q.x):
				bad += 1
		print("surf %d verts=%d bad=%d" % [s, v.size(), bad])
		var bs: Array = am.surface_get_blend_shape_arrays(s)
		var badb := 0
		var cnt := 0
		for k in bs.size():
			var bv: PackedVector3Array = (bs[k] as Array)[Mesh.ARRAY_VERTEX]
			cnt += bv.size()
			for q in bv:
				if is_nan(q.x) or is_nan(q.y) or is_nan(q.z):
					badb += 1
		print("   blends=%d verts_total=%d bad=%d" % [bs.size(), cnt, badb])
	quit(0)
