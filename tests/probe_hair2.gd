extends SceneTree
## Surfaces of Leon's head models: vertex count, AABB and the bones each one is bound to.

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node = ps.instantiate()
	root.add_child(sc)
	var pl: AnimationPlayer = sc.find_child("AnimationPlayer", true, false)
	pl.play("cuts")
	pl.seek(3.6, true)
	await process_frame
	print("t=3.6 ready")
	var leon: Node3D = sc.find_child("pl0000", true, false)
	for nm in ["ev0001", "hair", "ev0003", "head"]:
		var mi: MeshInstance3D = leon.find_child(nm, true, false)
		if mi == null:
			continue
		print("MI %s vis=%s surfaces=%d" % [mi.name, mi.visible, mi.mesh.get_surface_count()])
		for i in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(i)
			var bones = a[Mesh.ARRAY_BONES]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var lo := 9999
			var hi := -1
			if bones is PackedInt32Array:
				for k in range(0, mini(bones.size(), 4000)):
					lo = mini(lo, bones[k])
					hi = maxi(hi, bones[k])
			var box: AABB = mi.mesh.surface_get_aabb(i)
			@warning_ignore("integer_division")
			print("  s%d v=%d tri=%d bones=%d..%d y %.2f..%.2f x %.2f..%.2f z %.2f..%.2f" % [
				i, int(a[Mesh.ARRAY_VERTEX].size()), int(idx.size() / 3), lo, hi,
				box.position.y, box.end.y, box.position.x, box.end.x,
				box.position.z, box.end.z])
	quit(0)
