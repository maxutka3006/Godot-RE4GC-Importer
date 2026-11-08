extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	var imp = EI.new()
	var r: Dictionary = imp.read_models("res://../re4data/Evd/r100s03.evd")
	for m in r.get("models", []):
		print("model %-8s mot=%s" % [String(m["name"]), String(m["mot"])])
	var ev: Dictionary = imp.read_cuts("res://../re4data/Evd/r100s03.evd")
	for c in (ev.get("cuts", []) as Array).slice(0, 1):
		var m = c["motion"]
		if m == null or not m.ok:
			continue
		var out := []
		for j in m.joints:
			var kind: int = int(j["kind"])
			var part: int = int(j["parts"])
			var s0: Vector3 = m.sample_vec(m.joints.find(j), 0.0)
			out.append("%d:k%02x p%d %s" % [m.joints.find(j), kind, part, str(s0.snapped(Vector3(0.01, 0.01, 0.01)))])
		print("cam joints: ", ", ".join(out))
	quit()
