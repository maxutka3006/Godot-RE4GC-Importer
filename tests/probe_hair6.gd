extends SceneTree
## Vertices of the event head whose weight index or bone ids fall outside the palette.

const MB := preload("res://re4/MeshBuilder.gd")
const Parser := preload("res://re4/RE4BinaryParser.gd")


func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	var m: Dictionary = MB.parse(bins["event/model/ev0000/ev0001.bin"])
	var nw: int = (m["weights"] as Array).size()
	print("M ev0001 weights=%d vtx=%d" % [nw, int(m.n_vtx)])
	for pi in (m["parts"] as Array).size():
		var p: Dictionary = m["parts"][pi]
		var oob := 0
		var empty := 0
		var ids := {}
		var ys := []
		for tri in MB.triangles(p):
			for corner in tri:
				var v: int = int(corner) >> 40
				if ids.has(v):
					continue
				ids[v] = true
				var wi: int = int(m.vtx[v * 4 + 3])
				if wi < 0 or wi >= nw:
					oob += 1
					continue
				var w: Dictionary = m["weights"][wi]
				if int(w.num) <= 0:
					empty += 1
				if int(w.num) > 4:
					ys.append(w.num)
		print("  p%d verts=%d weight_oob=%d empty=%d num_gt4=%d" % [pi, ids.size(), oob,
			empty, ys.size()])
	quit(0)
