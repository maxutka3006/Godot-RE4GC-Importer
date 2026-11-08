extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var imp = EI.new()
	var r: Dictionary = imp.read_models("res://../re4data/Evd/r100s03.evd")
	var bins: Dictionary = r.get("bins", {})
	var mot := {}
	for m in r.get("models", []):
		if bins.has(String(m["mot"])):
			mot[String(m["name"])] = bins[String(m["mot"])]
	var Fcv = load("res://re4/FcvMotion.gd")
	for k in mot.keys():
		var fm = Fcv.parse(mot[k])
		var ks := []
		for j in fm.joints:
			ks.append(int(j.kind))
		print("%-8s n=%d frames=%d kinds=%s" % [k, fm.joints.size(), fm.n_frames, str(ks)])
	var ev: Dictionary = imp.read_cuts("res://../re4data/Evd/r100s03.evd")
	for ci in range(mini(6, (ev.cuts as Array).size())):
		var c: Dictionary = ev.cuts[ci]
		var m = c["motion"]
		if m == null:
			continue
		var worst := 0.0
		var wf := 0
		for f in range(0, int(m.n_frames), 5):
			var pose: Dictionary = imp._cam_pose(m, f, 0.0)
			var b: Basis = pose.basis
			var up: Vector3 = b.y.normalized()
			var fwd: Vector3 = -b.z.normalized()
			var u0: Vector3 = Vector3.UP - fwd * Vector3.UP.dot(fwd)
			if u0.length() < 1e-4:
				continue
			u0 = u0.normalized()
			var ang: float = rad_to_deg(up.angle_to(u0))
			if ang > worst:
				worst = ang
				wf = f
		print("cut %d frames=%d joints=%d worst_roll=%.2f deg at f%d" % [ci, int(m.n_frames), m.joints.size(), worst, wf])
