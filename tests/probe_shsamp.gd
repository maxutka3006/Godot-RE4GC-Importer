extends SceneTree
const EI := preload("res://re4/EvdImporter.gd")
const FCV := preload("res://re4/FcvMotion.gd")

func _initialize() -> void:
	var ei = EI.new()
	var rm: Dictionary = ei.read_models("res://../re4data/Evd/r100s03.evd")
	print("ok=", str(rm.get("ok", false)))
	var bins: Dictionary = rm.get("bins", {})
	for e in rm.get("shps", []):
		if String(e["name"]) != "ev0001":
			continue
		var sb: PackedByteArray = bins.get(String(e["bin"]), PackedByteArray())
		if sb.is_empty():
			print("cut=%d empty bin %s" % [int(e["cut"]), String(e["bin"])])
			continue
		var m = FCV.parse(sb)
		if m == null or not m.ok:
			print("cut=%d parse fail" % int(e["cut"]))
			continue
		var kinds := []
		for j in m.joints.size():
			kinds.append(int(m.joints[j].kind))
		var line := "cut=%d pkt_frame=%d n_frames=%d joints=%d local:" % [int(e["cut"]), int(e["frame"]), int(m.n_frames), m.joints.size()]
		for f in [0, 5, 10, 20]:
			var vals := []
			for j in m.joints.size():
				vals.append("%.2f" % m.sample(j, 1, float(f)))
			line += " f%d[%s]" % [f, ",".join(vals)]
		print(line)
		var f0 := int(e["frame"])
		if f0 > 0:
			var abs_line := "  abs(+" + str(f0) + "):"
			for f in [0, 5, 10]:
				var vals := []
				for j in m.joints.size():
					vals.append("%.2f" % m.sample(j, 1, float(f0 + f)))
				abs_line += " f%d[%s]" % [f, ",".join(vals)]
			print(abs_line)
