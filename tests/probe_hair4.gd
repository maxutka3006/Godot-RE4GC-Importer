extends SceneTree
## The parts of the event head: geometry, the weight palettes they name and whether those are valid.

const MB := preload("res://re4/MeshBuilder.gd")
const Parser := preload("res://re4/RE4BinaryParser.gd")


func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	for nm in ["event/model/ev0000/ev0001.bin", "em/pl00/pl000a.bin"]:
		var m: Dictionary = MB.parse(bins[nm])
		print("MODEL %s vtx=%d parts=%d weights=%d joints=%s" % [nm.get_file(),
			int(m.n_vtx), (m["parts"] as Array).size(), (m["weights"] as Array).size(),
			str(m.get("n_parts", -1))])
		for pi in (m["parts"] as Array).size():
			var p: Dictionary = m["parts"][pi]
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			var uniq := {}
			var bad := 0
			var bones := {}
			for tri in MB.triangles(p):
				for corner in tri:
					var v: int = int(corner) >> 40
					if uniq.has(v):
						continue
					uniq[v] = true
					lo = lo.min(MB.position(m, v))
					hi = hi.max(MB.position(m, v))
					var wi: int = int(m.vtx[v * 4 + 3])
					if wi >= 0 and wi < (m["weights"] as Array).size():
						var w: Dictionary = m["weights"][wi]
						for j in int(w.num):
							bones[int(w.ids[j])] = true
					else:
						bad += 1
			var keys: Array = bones.keys()
			keys.sort()
			print("  p%d v=%d tris=%d y %.2f..%.2f bad=%d bones=%s" % [pi, uniq.size(),
				MB.triangles(p).size(), lo.y, hi.y, bad, str(keys.slice(0, 10))])
	quit(0)
