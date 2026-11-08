extends SceneTree
## Which joint of a character's motion moves it. The event has no kind-1 root joint, but the bone
## translation (kind & 4) of part 0 is exactly the model's walk, and `add_motion` skips part 0 —
## which is why both characters stand still for the whole event. Dumps every packet of both.
const EI = preload("res://re4/EvdImporter.gd")
const Parser = preload("res://re4/RE4BinaryParser.gd")
const EXT = preload("res://re4/ExternalBins.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var rm: Dictionary = imp.read_models(EVD)
	var d := FileAccess.get_file_as_bytes(EVD)
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	var ext = EXT.new(EVD.get_base_dir())
	for m in rm["models"]:
		var nm := String(m["name"])
		if nm != "pl0000" and nm != "em1000":
			continue
		print("J == %s" % nm)
		for e in m.get("mots", []):
			var fm = imp._motion(bins, ext, String(e["bin"]), {})
			if fm == null:
				continue
			var n: int = int(fm.n_frames)
			var s := ""
			for j in fm.joints.size():
				var kind: int = int(fm.joints[j].kind)
				var part: int = int(fm.joints[j].get("parts", -1))
				if part > 3:
					continue
				var travel := 0.0
				if n > 1:
					for k in range(1, n):
						travel = maxf(travel, fm.sample_vec(j, 0.0).distance_to(fm.sample_vec(j, float(k))))
				s += " [j%d kind=0x%x part=%d %s travel=%.0fmm]" % [j, kind, part,
						fm.target(j), travel * 1000.0]
			print("J  cut %d n=%d%s" % [int(e.get("cut", -1)), n, s])
	quit()
