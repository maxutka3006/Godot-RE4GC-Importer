extends SceneTree
## What pl00.drs entry 9 ("face" in character.py) actually is: parts, weights, vertex bounds.
const Parser := preload("res://re4/RE4BinaryParser.gd")
const MB := preload("res://re4/MeshBuilder.gd")
const EXT := preload("res://re4/ExternalBins.gd")


func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd/r100s03.evd".get_base_dir())
	for idx in [9, 5, 2, 4]:
		var raw: PackedByteArray = ext.read_entry("em/pl00.drs", idx)
		if raw.is_empty():
			print("entry %d: missing" % idx)
			continue
		var m: Dictionary = MB.parse(raw)
		if not m.get("ok", false):
			print("entry %d: %s" % [idx, m.get("error", "")])
			continue
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for i in int(m.n_vtx):
			var p: Vector3 = MB.position(m, i)
			lo = lo.min(p)
			hi = hi.max(p)
		var wmax := -1
		for pt in m.parts:
			var wl: Array = pt.get("weights", [])
			for w in wl:
				if w is Array:
					for b in w:
						wmax = maxi(wmax, int(b))
		print("entry %d: parts=%d tex_max=%d vtx=%d v=%s size=%s" % [idx, m.parts.size(),
				int(m.n_tex) - 1, int(m.n_vtx), str(lo.snapped(Vector3.ONE * 0.01)),
				str((hi - lo).snapped(Vector3.ONE * 0.01))])
	quit(0)
