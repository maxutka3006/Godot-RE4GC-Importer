extends SceneTree
## The same mesh list as probe_ev1, but after seeking the cuts animation to cut 1: now the characters
## have their event positions and the distances to the camera tell whether the car sits around it.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const T := 19.1335


func _initialize() -> void:
	await _run()


func _walk(n: Node, rn: Node, out: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			var mi: MeshInstance3D = c
			if mi.mesh != null:
				var a: AABB = mi.global_transform * mi.get_aabb()
				out.append([String(rn.get_path_to(mi)), a.get_center(), a.size])
		_walk(c, rn, out)


func _run() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false})
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	if ap == null or cam == null:
		print("N ap=", ap, " cam=", cam)
		quit()
		return
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(T, true)
	ap.speed_scale = 0.0
	await process_frame
	print("N cam=(%.2f,%.2f,%.2f)" % [cam.global_position.x, cam.global_position.y,
			cam.global_position.z])
	var out: Array = []
	_walk(rn, rn, out)
	print("N meshes=", out.size())
	for r in out:
		var c: Vector3 = r[1]
		var s: Vector3 = r[2]
		var d: float = c.distance_to(cam.global_position)
		print("N %-54s d=%5.1f c=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f)" % [r[0], d,
				c.x, c.y, c.z, s.x, s.y, s.z])
	quit()
