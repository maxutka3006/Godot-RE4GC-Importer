extends SceneTree
const MB := preload("res://re4/MeshBuilder.gd")
const EXT := preload("res://re4/ExternalBins.gd")

func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd/r100s03.evd".get_base_dir())
	var entries: Array = ext.archive("em/pl00.drs")
	print("pl00.drs entries: ", entries.size())
	for idx in range(0, mini(entries.size(), 24)):
		var raw: PackedByteArray = ext.read_entry("em/pl00.drs", idx)
		if raw.is_empty():
			print("%2d: empty" % idx)
			continue
		var m: Dictionary = MB.parse(raw)
		if not m.get("ok", false):
			print("%2d: fail %s" % [idx, String(m.get("error", ""))])
			continue
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for i in int(m.n_vtx):
			var p: Vector3 = MB.position(m, i)
			lo = lo.min(p)
			hi = hi.max(p)
		var tris := 0
		for pt in m.parts:
			@warning_ignore("integer_division")
			tris += (pt.get("indices", []) as Array).size() / 3
		print("%2d: parts=%-3d vtx=%-5d tris=%-5d tex=%d size=%s" % [idx, m.parts.size(),
				int(m.n_vtx), tris, int(m.n_tex), str((hi - lo).snapped(Vector3.ONE * 0.01))])
	quit(0)
