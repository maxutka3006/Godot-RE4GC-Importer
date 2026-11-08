extends SceneTree
## Cut table of r100s03: every cut's kind, start frame and length, plus the sum against the
## event's own total. A positive difference means the timeline holds frames no cut covers —
## the place where the first frames would be lost.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	var imp = EI.new()
	var r: Dictionary = imp.read_cuts(EVD)
	if not r.get("ok", false):
		print("T fail %s" % String(r.get("error", "")))
		return
	var fps: float = imp.fps
	var cuts: Array = r["cuts"]
	var total: int = int(r["total_frames"])
	print("T fps=%s total_frames=%d sec=%.3f cuts=%d" % [str(fps), total, float(total) / fps, cuts.size()])
	var sum := 0
	for i in cuts.size():
		var c: Dictionary = cuts[i]
		var fr: int = int(c.get("frames", 0))
		sum += fr
		print("T %02d kind=%-5s start=%4d frames=%3d t=%.3f name=%s" % [
			i, String(c.get("kind", "")), int(c.get("start", -1)), fr,
			float(int(c.get("start", 0))) / fps, String(c.get("name", ""))])
	print("T sum_frames=%d total=%d diff=%d" % [sum, total, total - sum])
	print("T done")
