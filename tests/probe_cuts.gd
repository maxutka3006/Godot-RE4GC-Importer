extends SceneTree
## Cut table of r100s03 as the importer reads it: kind, bin, length, start frame.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var ei = EI.new()
	var ev: Dictionary = ei.read_cuts(EVD)
	if not ev.get("ok", false):
		print("C FAIL %s" % str(ev.get("error", "")))
		quit()
		return
	var cuts: Array = ev.get("cuts", [])
	print("C cuts=%d total=%d" % [cuts.size(), int(ev.get("total_frames", 0))])
	for i in cuts.size():
		var c: Dictionary = cuts[i]
		var m = c.get("motion")
		var nf := -1
		var mf := -1
		if m != null:
			nf = int(m.n_frames)
			mf = int(m.max_frame)
		print("C %02d start=%d frames=%d kind=%s name=%s motion=%d maxf=%d" % [
				i, int(c.get("start", 0)), int(c.get("frames", 0)), String(c.get("kind", "")),
				String(c.get("name", "")), nf, mf])
	quit()
