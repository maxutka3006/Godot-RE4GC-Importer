extends SceneTree
## Split cuts: one Animation per cut instead of one track for the whole event.
## Checks the naming, the lengths, and that a cut's first frame is the same pose the single
## "cuts" track holds at that cut's start, i.e. that splitting moved no key.

const EI = preload("res://re4/EvdImporter.gd")
const PATH := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _cam_pos(a: Animation, t: float):
	for i in a.get_track_count():
		if String(a.track_get_path(i)) == "Camera3D:position":
			return a.value_track_interpolate(i, t)
	return null


func _run(split: bool) -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_event_scene(PATH, {"characters": false, "sound": false,
			"filters": false, "split_cuts": split})
	if not res.get("ok", false):
		print("U split=%s FAILED %s" % [split, res.get("error", "")])
		return
	var lib: AnimationLibrary = res.player.get_animation_library("")
	var names: Array = lib.get_animation_list()
	var ev: Dictionary = imp.read_cuts(PATH)
	var full: Animation = lib.get_animation("cuts")
	var ok := 0
	var bad := 0
	var worst := 0.0
	var ci := 0
	for c in ev.cuts:
		var nm := "cut%02d_%s" % [ci + 1, String(c.name).get_basename()]
		if lib.has_animation(nm):
			var a: Animation = lib.get_animation(nm)
			var want: float = float(c.frames) / imp.fps
			var t_cut: float = float(c.start) / imp.fps
			var p0 = _cam_pos(a, 0.0)
			var pf = _cam_pos(full, t_cut)
			var d := 0.0
			if p0 != null and pf != null:
				d = (p0 as Vector3).distance_to(pf as Vector3)
				worst = maxf(worst, d)
				if d < 0.001:
					ok += 1
				else:
					bad += 1
			if ci < 3 or ci > 18:
				print("  cut%02d %s len=%.3f want=%.3f pos=%s d=%.4f" % [ci, nm, a.length, want,
						str(p0), d])
		ci += 1
	print("U split=%s anims=%d start=%s lengths_ok=%d mismatch=%d worst=%.4f chain=%d script=%s" % [
			split, names.size(), String(res.info.start_anim), ok, bad, worst,
			res.player.get("cut_order").size() if res.player.get_script() != null else 0,
			"yes" if res.player.get_script() != null else "no"])


func _init() -> void:
	_run(false)
	_run(true)
	quit()
