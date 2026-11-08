extends SceneTree
## What the Ganado's rig actually looks like and how his pose behaves across the cuts: bone names and
## rests, the tilt of bone 12 against bone 0 at nine moments, and the values the animation writes into
## bones 1 and 12 for cut 3 and cut 5. Read-only.
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const TIMES := [1.0, 3.0, 5.0, 8.0, 12.0, 20.0, 24.0, 33.0, 40.0]


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "face_morphs": false,
			"hair": false, "coat": false, "filters": false, "sound": false, "weapon": false,
			"holster": false, "room": false, "lights": false,
			"anchors": EI.event_anchors("r100s03")})
	if not res.get("ok", false):
		print("X fail ", res.get("error", ""))
		return
	var rn: Node3D = res["root"]
	root.add_child(rn)
	var em: Node3D = rn.find_child("em1000", true, false)
	if em == null:
		print("X no em1000")
		return
	var sk: Skeleton3D = em.find_child("Skeleton3D", true, false)
	print("X bones=%d" % sk.get_bone_count())
	for i in 14:
		var rest: Transform3D = sk.get_bone_rest(i)
		var q: Quaternion = rest.basis.get_rotation_quaternion()
		print("X b%-2d %-14s rest_o=(%.4f, %.4f, %.4f) rest_q=(%.4f, %.4f, %.4f, %.4f)" % [i,
				sk.get_bone_name(i), rest.origin.x, rest.origin.y, rest.origin.z,
				q.x, q.y, q.z, q.w])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for t in TIMES:
		ap.seek(float(t), true)
		for i in 2:
			await process_frame
		var hip: Vector3 = sk.get_bone_global_pose(0).origin + em.global_position
		var tp: Vector3 = sk.get_bone_global_pose(12).origin + em.global_position
		var hd: float = Vector2(tp.x - hip.x, tp.z - hip.z).length()
		var dy: float = tp.y - hip.y
		var tilt: float = rad_to_deg(atan2(hd, dy))
		print("X t=%.2f tilt=%.1f hd=%.3f dy=%.3f hipY=%.3f b1=%s" % [t, tilt, hd, dy, hip.y,
				sk.get_bone_pose_rotation(1)])
	for cut in ["cut03_cam_s03_002", "cut05_cam_s03_004"]:
		if not ap.has_animation(cut):
			print("X no ", cut)
			continue
		var a: Animation = ap.get_animation(cut)
		for i in a.get_track_count():
			var p: String = String(a.track_get_path(i))
			if p.begins_with("Characters/em1000/Skeleton3D:bones/1/") or p.begins_with(
					"Characters/em1000/Skeleton3D:bones/12/"):
				print("X %s %s n=%d v0=%s" % [cut.substr(0, 5), p.get_slice(":", 1),
						a.track_get_key_count(i), a.track_get_key_value(i, 0)])
	print("X done")
