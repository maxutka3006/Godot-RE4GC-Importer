extends SceneTree
## Split cuts with the characters in: every key of a per-cut animation must sit where the single
## "cuts" track has it, i.e. splitting only moved the origin of the timeline, never a pose.

const EI = preload("res://re4/EvdImporter.gd")
const PATH := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _val(a: Animation, ti: int, t: float):
	match a.track_get_type(ti):
		Animation.TYPE_POSITION_3D:
			return a.position_track_interpolate(ti, t)
		Animation.TYPE_ROTATION_3D:
			return a.rotation_track_interpolate(ti, t)
		Animation.TYPE_VALUE:
			return a.value_track_interpolate(ti, t)
	return null


func _init() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_event_scene(PATH, {"characters": true, "sound": false,
			"filters": false, "split_cuts": true})
	if not res.get("ok", false):
		print("V FAILED ", res.get("error", ""))
		quit()
		return
	var lib: AnimationLibrary = res.player.get_animation_library("")
	var ev: Dictionary = imp.read_cuts(PATH)
	var full: Animation = lib.get_animation("cuts")
	var by_path := {}
	for i in full.get_track_count():
		by_path[String(full.track_get_path(i))] = i
	var checked := 0
	var bad := 0
	var worst := 0.0
	var worst_at := ""
	var ci := 0
	for c in ev.cuts:
		var nm := "cut%02d_%s" % [ci + 1, String(c.name).get_basename()]
		if lib.has_animation(nm) and ci in [1, 5, 9, 14]:
			var a: Animation = lib.get_animation(nm)
			var t0: float = float(c.start) / imp.fps
			var n := 0
			for i in a.get_track_count():
				var p := String(a.track_get_path(i))
				if not by_path.has(p):
					continue
				var v0 = _val(a, i, 0.0)
				var vf = _val(full, int(by_path[p]), t0)
				if v0 == null or vf == null:
					continue
				n += 1
				checked += 1
				var d := 0.0
				if v0 is Vector3:
					d = (v0 as Vector3).distance_to(vf as Vector3)
				elif v0 is Quaternion:
					d = (v0 as Quaternion).angle_to(vf as Quaternion)
				elif v0 is float:
					d = absf(float(v0) - float(vf))
				if d > 0.001:
					bad += 1
					if d > worst:
						worst = d
						worst_at = "%s at %s" % [p, str(t0)]
			print("V %s tracks=%d t0=%.3f" % [nm, n, t0])
		ci += 1
	print("V checked=%d mismatch=%d worst=%.4f %s anims=%d chain=%d" % [checked, bad, worst,
			worst_at, lib.get_animation_list().size(), res.player.get("cut_order").size()])
	quit()
