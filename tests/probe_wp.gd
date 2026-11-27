extends SceneTree
const MB := preload("res://re4/MeshBuilder.gd")
const EXT := preload("res://re4/ExternalBins.gd")

func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd")
	for e in [0, 14, 17]:
		var m: Dictionary = MB.parse(ext.read_entry("em/pl00.drs", e))
		var w = m.get("weights", [])
		var mx := -1
		var used := {}
		for part in m.parts:
			var pl = part.get("weight_palette", part.get("wpal", []))
			if pl is Array:
				for v in pl:
					used[int(v)] = true
					@warning_ignore("integer_division")
					mx = maxi(mx, int(v) / 4 if str(typeof(v)) == "1" else int(v))
			var pal = part.get("pal", [])
			if pal is Array:
				for v in pal:
					used[int(v)] = true
		print("e%d weights=%s parts=%d used=%s" % [e, str(typeof(w)), m.parts.size(), str(used.keys().slice(0, 12))])
		for i in m.parts.size():
			var p: Dictionary = m.parts[i]
			print("  p%d keys=%s" % [i, str(p.keys())])
			break
