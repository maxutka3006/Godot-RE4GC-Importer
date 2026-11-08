extends SceneTree
## Sound only: header, scan, and the full import with timing.
const SND := preload("res://re4/Re4Sound.gd")


func _initialize() -> void:
	var p := "/home/user/workspace/uploads/bio4evt_002.capdsp"
	var t := Time.get_ticks_msec()
	var s: Dictionary = SND.import_file(p, "/home/user/workspace/out/snd")
	print("T sound ok=%s kind=%s n=%d sec=%.2f rate=%d stereo=%s err=%s files=%s ms=%d" % [
		str(s["ok"]), str(s["kind"]), int(s["streams"]), float(s["seconds"]), int(s["rate"]),
		str(s["stereo"]), str(s["error"]), str(s["files"]), Time.get_ticks_msec() - t])
	quit()
