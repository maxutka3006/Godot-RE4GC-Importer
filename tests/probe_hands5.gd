extends SceneTree
const MB := preload("res://re4/MeshBuilder.gd")
const EXT := preload("res://re4/ExternalBins.gd")

func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd")
	for e in [0, 14, 17]:
		var b: PackedByteArray = ext.read_entry("em/pl00.drs", e)
		var m: Dictionary = MB.parse(b)
		print("e%d ok=%s parts=%d keys=%s" % [e, str(m.get("ok", false)), int(m.get("parts", []).size()), str(m.keys())])
		if not m.get("ok", false):
			continue
		var heads: Array = m.get("heads", [])
		for i in m.parts.size():
			var p: Dictionary = m.parts[i]
			var _vids: PackedInt32Array = p.get("vids", PackedInt32Array())
			var bn: PackedInt32Array = p.get("bones", PackedInt32Array())
			var uniq := {}
			for k in bn:
				@warning_ignore("integer_division")
				uniq[int(k / 4)] = true
			var h: String = "nohead"
			if i < heads.size():
				h = str(heads[i])
			print("  p%d tris=%d bones=%s head=%s" % [i, int(p.get("n_tri", 0)), str(uniq.keys()), h])
