extends SceneTree
## The two parts of the event head in model space, and which bones their palettes name.

const MB := preload("res://re4/MeshBuilder.gd")
const Parser := preload("res://re4/RE4BinaryParser.gd")


func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	for nm in ["event/model/ev0000/ev0001.bin", "em/pl00/pl000a.bin"]:
		var raw: PackedByteArray = bins.get(nm, PackedByteArray())
		var m: Dictionary = MB.parse(raw)
		print("MODEL %s ok=%s vtx=%d parts=%d" % [nm.get_file(), m.get("ok", false),
			int(m.get("n_vtx", 0)), (m["parts"] as Array).size()])
		for pi in (m["parts"] as Array).size():
			var p: Dictionary = m["parts"][pi]
			var idx: Array = p.get("indices", [])
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			var vids := {}
			for k in idx:
				vids[int(k)] = true
			for v in vids.keys():
				var pos: Vector3 = MB.position(m, int(v))
				lo = lo.min(pos)
				hi = hi.max(pos)
			var pal: Array = p.get("weights", [])
			var uniq := {}
			for wl in pal:
				if wl is Array:
					for b in wl:
						uniq[int(b)] = true
			var keys: Array = uniq.keys()
			keys.sort()
			@warning_ignore("integer_division")
			print("  p%d v=%d tris=%d y %.2f..%.2f bones=%s" % [pi, vids.size(), idx.size() / 3,
				lo.y, hi.y, str(keys.slice(0, 12))])
	quit(0)
