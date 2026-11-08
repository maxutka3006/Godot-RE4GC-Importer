extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 3:
		await process_frame
	var head: MeshInstance3D = sc.get_node_or_null("Characters/pl0000/ev0001")
	if head == null:
		print("NO HEAD")
		return
	var morph: Array = head.mesh.get_meta("morph", [])
	print("surfaces=", morph.size())
	for si in morph.size():
		var s: Dictionary = morph[si]
		var base: PackedVector3Array = s.get("base", PackedVector3Array())
		var ds: Array = s.get("deltas", [])
		print("surf ", si, " verts=", base.size(), " shapes=", ds.size())
		for k in ds.size():
			var d: PackedVector3Array = ds[k]
			var n := 0
			var ymin := 1e9
			var ymax := -1e9
			var zmin := 1e9
			var zmax := -1e9
			var mx := 0.0
			for i in d.size():
				var l := d[i].length()
				if l > 0.0002:
					n += 1
					mx = maxf(mx, l)
					var p := base[i]
					ymin = minf(ymin, p.y)
					ymax = maxf(ymax, p.y)
					zmin = minf(zmin, p.z)
					zmax = maxf(zmax, p.z)
			if n > 0:
				print("  k=", k, " moved=", n, " max=", snappedf(mx, 0.001),
						" y=", snappedf(ymin, 0.005), "..", snappedf(ymax, 0.005),
						" z=", snappedf(zmin, 0.005), "..", snappedf(zmax, 0.005))
