extends SceneTree
## First keys of Leon's root track: where the track starts and what the first values are.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	if ap == null:
		print("R no AnimationPlayer")
		quit()
		return
	var anim: Animation = ap.get_animation("cuts")
	print("R tracks=%d len=%.4f" % [anim.get_track_count(), anim.length])
	var shown := 0
	for i in anim.get_track_count():
		var s := str(anim.track_get_path(i))
		if s.find("pl0000") < 0:
			continue
		var t: int = anim.track_get_type(i)
		var n: int = anim.track_get_key_count(i)
		if t != Animation.TYPE_POSITION_3D and t != Animation.TYPE_ROTATION_3D:
			continue
		print("R track%d type=%d keys=%d %s" % [i, t, n, s])
		for k in mini(n, 8):
			print("R   k%d t=%.4f v=%s" % [k, anim.track_get_key_time(i, k), str(anim.track_get_key_value(i, k))])
		shown += 1
		if shown >= 4:
			break
	print("R done")
	quit()
