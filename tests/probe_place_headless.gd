extends SceneTree
## Headless: where do the characters stand at each moment after the model-matrix fix, and how long
## does the build take. Prints the node and the hip bone so a wrong rest offset shows up at once.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const FPS := 29.97


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var imp = EI.new()
	imp.fps = FPS
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "face_morphs": false,
			"hair": false, "coat": false, "filters": false, "sound": false, "weapon": false,
			"holster": false, "room": false, "lights": false,
			"anchors": EI.event_anchors("r100s03")})
	print("H build_ms=%d ok=%s" % [Time.get_ticks_msec() - t0, res.get("ok", false)])
	if not res.get("ok", false):
		print("H ", res.get("error", ""))
		quit()
		return
	var rn: Node3D = res["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for t in [0.0, 1.56, 2.0, 3.0, 4.8]:
		ap.seek(float(t), true)
		var line: String = "H t=%.2f" % float(t)
		for nm in ["pl0000", "em1000"]:
			var n: Node3D = rn.find_child(nm, true, false)
			if n == null:
				continue
			var sk: Skeleton3D = n.find_child("Skeleton3D", true, false)
			var hip: Vector3 = n.position + sk.get_bone_global_pose(0).origin
			var head: Vector3 = n.position + sk.get_bone_global_pose(64).origin if sk.get_bone_count() > 65 else Vector3.ZERO
			line += " | %s node=(%.3f,%.3f,%.3f) hip=(%.3f,%.3f,%.3f) head=(%.3f,%.3f,%.3f)" % [nm,
					n.position.x, n.position.y, n.position.z, hip.x, hip.y, hip.z,
					head.x, head.y, head.z]
		print(line)
	print("H done")
	quit()
