extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 3:
		await process_frame
	var head: Node = null
	for n in sc.get_tree_string_pretty().split("\n"):
		pass
	head = _find(sc, "ev0001")
	print("head=", str(head))
	var surfaces: Array = head.get("surfaces") if head != null else []
	print("surfaces=", surfaces.size())
	for si in surfaces.size():
		var s: Dictionary = surfaces[si]
		var base: PackedVector3Array = s.get("base", PackedVector3Array())
		var ds: Array = s.get("deltas", [])
		print("S%d verts=%d shapes=%d" % [si, base.size(), ds.size()])
		for k in ds.size():
			var d: PackedVector3Array = ds[k]
			var cnt := 0
			var mn := Vector3(1e9, 1e9, 1e9)
			var mx := -mn
			var mag := 0.0
			for i in mini(d.size(), base.size()):
				var l := d[i].length()
				if l < 0.0001:
					continue
				cnt += 1
				var p := base[i]
				mn = mn.min(p)
				mx = mx.max(p)
				mag = maxf(mag, l)
			if cnt == 0:
				print("  k%d empty" % k)
				continue
			print("  k%d n=%d y=%.3f..%.3f x=%.3f..%.3f z=%.3f..%.3f maxd=%.4f" % [k, cnt, mn.y, mx.y, mn.x, mx.x, mn.z, mx.z, mag])

func _find(n: Node, nm: String) -> Node:
	if n.name == nm:
		return n
	for c in n.get_children():
		var r := _find(c, nm)
		if r != null:
			return r
	return null
