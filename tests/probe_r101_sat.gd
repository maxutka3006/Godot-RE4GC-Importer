extends SceneTree
## Does the game expect a floor in r101? Builds the room's SAT collision and measures how much of
## it is near-horizontal, i.e. walkable ground. If the collision has a floor the size of the room,
## the visual mesh for it is missing from the archive; if not, the room really is open air.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var stage: Dictionary = SL.load_stage(PATH)
	var root := Node3D.new()
	var stats := {"errors": []}
	RS._sat_collision(stage, root, stats)
	print("S sat_files=%d sat_polys=%d errors=%s" % [int(stats.get("sat_files", 0)),
			int(stats.get("sat_polys", 0)), stats["errors"]])
	var box := AABB()
	var first := true
	var area_all := 0.0
	var area_flat := 0.0
	var y_min := 1e9
	var y_max := -1e9
	for node in root.get_children():
		for mi in node.get_children():
			if not (mi is MeshInstance3D) or mi.mesh == null:
				continue
			var b: AABB = mi.global_transform * mi.mesh.get_aabb()
			if first:
				box = b
				first = false
			else:
				box = box.merge(b)
			for s in mi.mesh.get_surface_count():
				var arr: Array = mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var i := 0
				while i + 2 < idx.size():
					var a: Vector3 = v[idx[i]]
					var bb: Vector3 = v[idx[i + 1]]
					var c: Vector3 = v[idx[i + 2]]
					var n: Vector3 = (bb - a).cross(c - a)
					var ar: float = n.length() * 0.5
					area_all += ar
					if absf(n.normalized().y) > 0.9:
						area_flat += ar
					y_min = minf(y_min, minf(a.y, minf(bb.y, c.y)))
					y_max = maxf(y_max, maxf(a.y, maxf(bb.y, c.y)))
					i += 3
	print("S box size=%.1fx%.1fx%.1f center=(%.1f,%.1f,%.1f)" % [box.size.x, box.size.y,
			box.size.z, box.get_center().x, box.get_center().y, box.get_center().z])
	print("S area all=%.0f m2  flat=%.0f m2  ratio=%.2f" % [area_all, area_flat,
			area_flat / maxf(area_all, 0.001)])
	print("S y range %.2f .. %.2f" % [y_min, y_max])
	quit(0)
