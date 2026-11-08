extends SceneTree
## Which joint of a character's motion moves it. The event has no kind-1 model-matrix joint (that
## is why no position track came out), yet in the game the two of them do wander during the cut, so
## the walk must live in another joint. Dumps every joint of every packet of both characters with
## its kind and how far its position sample travels over the packet.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var md: Dictionary = imp.read_models(EVD)
	if not md.get("ok", false):
		print("J read_models failed: ", md.get("error", ""))
		return
	for m in md["models"]:
		var nm := String(m.get("name", ""))
		if nm != "pl0000" and nm != "em1000":
			continue
		print("J == %s pos=%s rot=%s" % [nm, m.get("pos"), m.get("rot")])
		for e in m.get("mots", []):
			var mo = e.get("motion")
			if mo == null or not mo.ok:
				continue
			var n: int = int(mo.n_frames)
			var line := ""
			for j in mo.joints.size():
				var tr := 0.0
				if n > 1:
					var a: Vector3 = mo.sample_vec(j, 0.0)
					for k in range(1, n):
						tr = maxf(tr, a.distance_to(mo.sample_vec(j, float(k))))
				line += " [%d kind=0x%x parts=%d travel=%.1fmm]" % [j, int(mo.joints[j].kind),
						int(mo.joints[j].get("parts", -1)), tr * 1000.0]
			print("J  cut %d n=%d%s" % [int(e.get("cut", -1)), n, line])
	quit()
