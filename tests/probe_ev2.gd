extends SceneTree
## ev0001 / ev0002 / ev0003 of the event: parts, size, textures. Is ev0002 the pair of eyes?

const Parser := preload("res://re4/RE4BinaryParser.gd")
const MB := preload("res://re4/MeshBuilder.gd")
const TP := preload("res://re4/TplTexture.gd")


func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.get("items", []):
		bins[String(it.label)] = it.data
	var want: Array = []
	for k in bins.keys():
		var ks := String(k)
		if ks.find("ev000") >= 0 or ks.find("ev0001") >= 0:
			want.append(ks)
	want.sort()
	print("bins=%d want=%s" % [bins.size(), want])
	for nm in want:
		var b: PackedByteArray = bins[nm]
		var m: Dictionary = MB.parse(b)
		if not m.get("ok", false):
			continue
		print("%s parts=%d vtx=%d ntex=%d" % [nm, (m.parts as Array).size(),
				(m.vtx as PackedInt32Array).size() / 4, int(m.get("n_tex", 0))])
		for p in (m.parts as Array).size():
			var pp: Dictionary = m.parts[p]
			var a: Dictionary = MB.surface_arrays(m, p, false)
			var lo := Vector3(9e9, 9e9, 9e9)
			var hi := Vector3(-9e9, -9e9, -9e9)
			for v in (a.vertices as PackedVector3Array):
				lo = lo.min(v)
				hi = hi.max(v)
			print("  p%d tex=%d atex=%d polys=%d x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f" % [p,
					int(pp.get("tex_id", -1)), int(pp.get("alpha_tex", -1)), int(pp.get("n_poly", 0)),
					lo.x, hi.x, lo.y, hi.y, lo.z, hi.z])
