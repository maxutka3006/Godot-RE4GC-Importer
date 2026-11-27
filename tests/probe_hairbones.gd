extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc = ps.instantiate()
	root.add_child(sc)
	var pl = sc.get_node_or_null("Characters/pl0000")
	var _sk: Skeleton3D = pl.get_node("Skeleton3D")
	for ch in pl.get_children():
		if not (ch is MeshInstance3D):
			continue
		var mi: MeshInstance3D = ch
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var bones = arr[Mesh.ARRAY_BONES]
			if bones == null:
				continue
			var setb := {}
			var hair_n := 0
			for b in bones:
				var bi := int(b)
				setb[bi] = true
				if bi >= 65 and bi <= 85:
					hair_n += 1
			var ks := setb.keys()
			ks.sort()
			print("MI %-11s s%d vtx=%4d chain_bone_verts=%d bones=%s" % [String(ch.name), s, bones.size() / 4, hair_n, str(ks)])
	quit()
