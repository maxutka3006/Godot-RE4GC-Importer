extends SceneTree
## Which position track of Leon actually jumps at the cut-1/cut-2 seam (1.4348 .. 1.5015 s).

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	await process_frame
	await process_frame
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var anim: Animation = ap.get_animation("cuts")
	print("D tracks=%d len=%.4f" % [anim.get_track_count(), anim.length])
	for t in anim.get_track_count():
		var ty := anim.track_get_type(t)
		var p := String(anim.track_get_path(t))
		if not p.contains("pl0000"):
			continue
		if ty != Animation.TYPE_POSITION_3D:
			continue
		var v0: Vector3 = anim.position_track_interpolate(t, 1.4348)
		var v1: Vector3 = anim.position_track_interpolate(t, 1.4681)
		var v2: Vector3 = anim.position_track_interpolate(t, 1.5015)
		var step := (v2 - v1).length()
		if step > 0.05:
			print("D %s keys=%d v43=%s v44=%s v45=%s step=%.3f" % [p,
					anim.track_get_key_count(t), str(v0), str(v1), str(v2), step])
	print("D done")
	quit()
