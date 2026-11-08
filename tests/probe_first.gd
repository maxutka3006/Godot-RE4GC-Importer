extends SceneTree
## Where does the cutscene camera actually start? Prints the animation length, the camera tracks
## with their first and last key times, and the camera at several small times, so the first frame
## is checked against the timeline instead of assumed.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": false, "filters": false})
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	print("P anims=%s" % str(ap.get_animation_list()))
	var a: Animation = ap.get_animation("cuts")
	if a == null:
		print("P no cuts animation")
		quit()
		return
	print("P cuts len=%.4f tracks=%d" % [a.length, a.get_track_count()])
	for i in a.get_track_count():
		var tp: String = String(a.track_get_path(i))
		var n: int = a.track_get_key_count(i)
		if n <= 0:
			continue
		if tp.to_lower().contains("camera") or tp.to_lower().contains("fov"):
			print("P track %s keys=%d first=%.4f last=%.4f" % [tp, n,
					a.track_get_key_time(i, 0), a.track_get_key_time(i, n - 1)])
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	print("P cam node=%s fov=%.2f near=%.3f far=%.1f" % [str(cam != null), cam.fov, cam.near, cam.far])
	for t in [0.0, 0.0333, 0.1, 0.5, 1.0]:
		ap.play("cuts")
		ap.seek(t, true)
		await process_frame
		print("P t=%.4f pos=(%.4f, %.4f, %.4f) rot=(%.3f, %.3f, %.3f) fov=%.2f" % [t,
				cam.global_position.x, cam.global_position.y, cam.global_position.z,
				cam.rotation_degrees.x, cam.rotation_degrees.y, cam.rotation_degrees.z, cam.fov])
	quit()
