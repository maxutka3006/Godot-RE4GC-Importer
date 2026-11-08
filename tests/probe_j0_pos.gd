extends SceneTree
## The first sample of the model-matrix joint (j0, kind 0x4, part 0) is the model's absolute place
## in the room, so it also answers where the characters stand — the anchors were a guess.
const EI = preload("res://re4/EvdImporter.gd")
const Parser = preload("res://re4/RE4BinaryParser.gd")
const EXT = preload("res://re4/ExternalBins.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var rm: Dictionary = imp.read_models(EVD)
	var ev: Dictionary = Parser.parse_event(FileAccess.get_file_as_bytes(EVD))
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	var ext = EXT.new(EVD.get_base_dir())
	for m in rm["models"]:
		var nm := String(m["name"])
		if nm != "pl0000" and nm != "em1000":
			continue
		print("K == %s" % nm)
		for e in m.get("mots", []):
			var fm = imp._motion(bins, ext, String(e["bin"]), {})
			if fm == null:
				continue
			var j := -1
			for i in fm.joints.size():
				if int(fm.joints[i].kind) == 4:
					j = i
					break
			if j < 0:
				print("K  cut %d no j0" % int(e.get("cut", -1)))
				continue
			var a: Vector3 = fm.sample_vec(j, 0.0) * 0.001
			var b: Vector3 = fm.sample_vec(j, float(int(fm.n_frames) - 1)) * 0.001
			print("K  cut %d first=(%.3f, %.3f, %.3f) last=(%.3f, %.3f, %.3f)" % [
					int(e.get("cut", -1)), a.x, a.y, a.z, b.x, b.y, b.z])
	quit()
