extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 4:
		await process_frame
	var head: MeshInstance3D = sc.get_node_or_null("Characters/pl0000/ev0001")
	print("head=", head)
	if head == null:
		quit(0); return
	var am: ArrayMesh = head.mesh
	print("surfaces=%d shapes=%d visible=%s skin=%s" % [am.get_surface_count(), am.get_blend_shape_count(), str(head.visible), str(head.skin != null)])
	print("aabb=", head.get_aabb())
	if am.get_surface_count() > 0:
		var arr: Array = am.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		print("surf0 verts=%d first=%s" % [v.size(), str(v[0]) if v.size() > 0 else "none"])
		var bs: Array = am.surface_get_blend_shape_arrays(0)
		if bs.size() > 0:
			var bv: PackedVector3Array = (bs[3] as Array)[Mesh.ARRAY_VERTEX]
			print("shape3 verts=%d first=%s" % [bv.size(), str(bv[0]) if bv.size() > 0 else "none"])
	quit(0)
