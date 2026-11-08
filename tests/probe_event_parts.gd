extends SceneTree
## What the SetParts packets of the event hang on each body: the event's own models (ev0001 is
## Leon's cutscene head), their bins and their size.
const EI = preload("res://re4/EvdImporter.gd")
const Parser := preload("res://re4/RE4BinaryParser.gd")
const MB := preload("res://re4/MeshBuilder.gd")


func _initialize() -> void:
	var path := "res://../re4data/Evd/r100s03.evd"
	var d := FileAccess.get_file_as_bytes(path)
	var evd: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in evd.items:
		bins[String(it.label)] = it.data
	var r: Dictionary = EI.new().read_models(path)
	for m in r["models"]:
		var pts: Array = m.get("parts", [])
		if pts.is_empty():
			continue
		print("parent %s  parts=%d" % [String(m["name"]), pts.size()])
		for p in pts:
			var bn := String(p["bin"])
			var data: PackedByteArray = bins.get(bn, PackedByteArray())
			var s := "    %-8s %s -> %d bytes" % [String(p["name"]), bn, data.size()]
			if not data.is_empty():
				var pm: Dictionary = MB.parse(data)
				if pm.get("ok", false):
					var lo := Vector3(INF, INF, INF)
					var hi := -lo
					for i in int(pm.n_vtx):
						var q: Vector3 = MB.position(pm, i)
						lo = lo.min(q)
						hi = hi.max(q)
					s += " parts=%d vtx=%d size=%s" % [pm.parts.size(), int(pm.n_vtx),
							str((hi - lo).snapped(Vector3.ONE * 0.01))]
				else:
					s += " FAIL " + String(pm.get("error", ""))
			print(s)
	quit(0)
