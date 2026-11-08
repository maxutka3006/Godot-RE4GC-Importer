extends SceneTree

const EI := preload("res://re4/EvdImporter.gd")
const Fcv := preload("res://re4/FcvMotion.gd")

func _initialize() -> void:
	var ei = EI.new()
	var rc: Dictionary = ei.read_cuts("res://../re4data/Evd/r100s03.evd")
	var bins: Dictionary = rc.get("bins", {})
	var rm: Dictionary = ei.read_models("res://../re4data/Evd/r100s03.evd")
	var shps: Array = rm.get("shps", [])
	print("P shps=", shps.size(), " bins=", bins.size())
	for e in shps:
		if String(e.get("name", "")) != "ev0001":
			continue
		var sb: PackedByteArray = bins.get(String(e["bin"]), PackedByteArray())
		if sb.is_empty():
			print("SEG cut=", int(e["cut"]), " empty ", String(e["bin"]))
			continue
		var m = Fcv.parse(sb)
		if m == null or not m.ok:
			continue
		print("SEG cut=", int(e["cut"]), " frame=", int(e["frame"]),
				" nf=", int(m.n_frames), " joints=", m.joints.size())
		for j in m.joints.size():
			var jt: Dictionary = m.joints[j]
			if (int(jt.kind) & 4) == 0:
				continue
			var si := int(jt.parts)
			var lo := [1e9, 1e9, 1e9]
			var hi := [-1e9, -1e9, -1e9]
			for a in 3:
				for f in int(m.n_frames):
					var v: float = m.sample(j, a, float(f))
					lo[a] = minf(lo[a], v)
					hi[a] = maxf(hi[a], v)
			var s := "  s=%2d n=%2d" % [si, int(m.n_frames)]
			for a in 3:
				s += " ax%d[%.1f..%.1f]" % [a, lo[a], hi[a]]
			var vals := ""
			for f in [0, 10, 20, 30]:
				if f < int(m.n_frames):
					vals += " |%d %s" % [f, "%.1f/%.1f/%.1f" % [m.sample(j, 0, float(f)),
							m.sample(j, 1, float(f)), m.sample(j, 2, float(f))]]
			print(s, vals)
	quit()
