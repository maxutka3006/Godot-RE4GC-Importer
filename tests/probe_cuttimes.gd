extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const EVD = "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var imp = EI.new()
	var r: Dictionary = imp.read_cuts(EVD)
	if not r.get("ok", false):
		print("CUTS FAIL ", r)
		return
	var fps := 29.97
	var cuts: Array = r.cuts
	var n := cuts.size()
	print("CUTS n=%d total=%d frames" % [n, int(r.total_frames)])
	for i in n:
		var c: Dictionary = cuts[i]
		print("CUT %d start=%d f=%.3f len=%d lf=%.3f kind=%s %s" % [i, int(c.start),
				float(c.start) / fps, int(c.frames), float(c.frames) / fps, c.kind, c.name])
	# which cut holds 39.0 s and 41.0 s
	for t in [39.0, 41.0]:
		var f := int(round(t * fps))
		for i in n:
			var c2: Dictionary = cuts[i]
			if f >= int(c2.start) and f < int(c2.start) + int(c2.frames):
				print("AT %.2fs frame=%d -> cut %d (%s)" % [t, f, i, c2.name])
	quit()
