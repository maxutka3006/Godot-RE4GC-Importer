extends SceneTree
const EI := preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.read_cuts("res://../re4data/Evd/r100s03.evd")
	if not ev.get("ok", false):
		print("FAIL ", ev.get("error", ""))
		quit(1)
		return
	var n := 0
	for c in ev["cuts"]:
		var m = c["motion"]
		if m == null or not m.ok or n >= 2:
			continue
		var out := []
		for j in m.joints:
			out.append("kind=0x%02x parts=%d" % [int(j["kind"]), int(j["parts"])])
		print("cut %d frames=%d joints=%d: %s" % [n, int(m.n_frames), m.joints.size(),
				", ".join(out)])
		n += 1
	quit(0)
