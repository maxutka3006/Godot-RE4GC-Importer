extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const Fcv = preload("res://re4/FcvMotion.gd")
const EXT = preload("res://re4/ExternalBins.gd")

func _initialize() -> void:
	var imp = EI.new()
	var r: Dictionary = imp.read_models("res://../re4data/Evd/r100s03.evd")
	var bins: Dictionary = r.get("bins", {})
	var ext = EXT.new("res://../re4data/Evd")
	for m in r.get("models", []):
		var mp := String(m["mot"])
		var d: PackedByteArray = bins.get(mp, PackedByteArray())
		if d.is_empty():
			d = ext.read(mp)
		if d.is_empty():
			print("%-8s no motion" % String(m["name"]))
			continue
		var fm = Fcv.parse(d)
		var ks := []
		for j in fm.joints:
			ks.append(int(j.kind))
		print("%-8s n=%d frames=%d kinds=%s" % [String(m["name"]), fm.joints.size(), fm.n_frames, str(ks)])
