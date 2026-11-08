extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.read_cuts(EVD)
	print("E cuts=%d" % ev.cuts.size())
	var c: Dictionary = ev.cuts[0]
	print("C cut1 name=%s frames=%d start=%d" % [String(c.name), int(c.get("frames", 0)),
			int(c.get("start", 0))])
	var m = c.get("motion")
	if m == null:
		print("C no motion")
		quit()
		return
	print("C frames=%d total=%.3f" % [int(m.n_frames), float(m.n_frames) / imp.fps])
	for f in [0, 10, 30, 60]:
		var p: Dictionary = imp._cam_pose(m, f, float(f) / imp.fps)
		print("T f=%d pos=(%.1f, %.1f, %.1f) at=(%.1f, %.1f, %.1f) fov=%.1f" % [f,
				p.pos.x, p.pos.y, p.pos.z, p.at.x, p.at.y, p.at.z, p.fov])
	quit()
