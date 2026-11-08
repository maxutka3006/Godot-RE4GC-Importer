extends SceneTree
## Are the hand models written in body space and do their weights name body bones?
const EXT := preload("res://re4/ExternalBins.gd")
const MB := preload("res://re4/MeshBuilder.gd")


func _bbox(m: Dictionary, pi: int) -> String:
	var s: Dictionary = MB.surface_arrays(m, pi, true)
	var mn := Vector3(1e9, 1e9, 1e9)
	var mx := Vector3(-1e9, -1e9, -1e9)
	for v in s.vertices:
		mn = mn.min(v)
		mx = mx.max(v)
	return "x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f" % [mn.x, mx.x, mn.y, mx.y, mn.z, mx.z]


func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd")
	var ents: Array = ext.archive("em/pl00.drs")
	for pair in [[0, "body"], [14, "right hand"], [17, "left hand"]]:
		var idx: int = int(pair[0])
		var d: PackedByteArray = ents[idx].data
		var m: Dictionary = MB.parse(d)
		if not m.get("ok", false):
			print("H %s parse failed %s" % [pair[1], m.get("error", "")])
			continue
		var ids := {}
		for w in m.weights:
			for j in int(w.num):
				ids[int(w.ids[j])] = true
		var keys: Array = ids.keys()
		keys.sort()
		print("H %-10s parts=%d w=%d ids=%s" % [pair[1], m.parts.size(), m.weights.size(), str(keys.slice(0, 12))])
		for pi in mini(m.parts.size(), 3):
			print("   part %d: %s tex=%d polys=%d" % [pi, _bbox(m, pi), int(m.parts[pi].tex_id), int(m.parts[pi].n_poly)])
	quit(0)
