extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	var pl: Node3D = sc.get_node("Characters/pl0000")
	var sk: Skeleton3D = null
	var stack: Array = [pl]
	while not stack.is_empty():
		var nd = stack.pop_back()
		if nd is Skeleton3D and sk == null:
			sk = nd
		for c in nd.get_children():
			stack.append(c)
	print("SK bones=", sk.get_bone_count() if sk else -1)
	for i in sk.get_bone_count():
		var bn: String = sk.get_bone_name(i)
		if bn.contains("parts_0") and i < 40:
			print("B", i, " ", bn)
	print("--- children ---")
	for c in pl.get_children():
		var s := "%s class=%s vis=%s" % [c.name, c.get_class(), str(c.visible)]
		var mi := c as MeshInstance3D
		if mi != null and mi.mesh != null:
			s += " surf=%d skin=%s" % [mi.mesh.get_surface_count(), str(mi.skin != null)]
			if mi.skin != null:
				s += " binds=%d" % mi.skin.get_bind_count()
			s += " aabb=%s" % str(mi.get_aabb().position)
		print("N ", s)
	print("--- bones per surface ---")
	for cn in ["Mesh", "right hand", "left hand", "ev0003"]:
		var mi: MeshInstance3D = pl.get_node_or_null(cn)
		if mi == null or mi.mesh == null:
			print("NO ", cn)
			continue
		for si in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			var bo = arr[Mesh.ARRAY_BONES]
			var we = arr[Mesh.ARRAY_WEIGHTS]
			if bo == null:
				print("  ", cn, " surf", si, " no bones")
				continue
			var used := {}
			for k in range(0, bo.size(), 4):
				for j in 4:
					if we[k + j] > 0.0001:
						var b: int = bo[k + j]
						used[b] = used.get(b, 0) + 1
			var ks := used.keys()
			ks.sort()
			print("  ", cn, " surf", si, " vtx=", bo.size() / 4, " bones=", ks)
	quit()
