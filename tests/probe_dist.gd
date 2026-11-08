extends SceneTree
## Camera-to-character distances at the two cuts that matter, so the DoF numbers can be read against
## something real.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const FPS := 29.97


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true})
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var holder: Node = rn.find_child("Characters", true, false)
	ap.play("cuts")
	ap.pause()
	for fr in [738, 768, 1182, 1209]:
		ap.seek(float(fr) / FPS, true)
		await process_frame
		await process_frame
		var cp: Vector3 = cam.global_position
		var line := "P f=%d cam=(%.2f,%.2f,%.2f)" % [fr, cp.x, cp.y, cp.z]
		for nm in ["pl0000", "em1000"]:
			var n: Node3D = holder.get_node_or_null(nm)
			if n == null:
				continue
			var sk: Node = n.find_child("Skeleton3D", true, false)
			var p: Vector3 = sk.global_transform * sk.get_bone_pose_position(0) if sk != null else n.global_position
			line += " %s=(%.2f,%.2f,%.2f) d=%.2f" % [nm, p.x, p.y, p.z, cp.distance_to(p)]
		print(line)
	quit()
