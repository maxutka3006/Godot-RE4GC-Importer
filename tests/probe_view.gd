extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd", {"characters": true})
	var root: Node3D = r["root"]
	get_root().add_child(root)
	var player: AnimationPlayer = r["player"]
	player.play("cuts")
	var cam: Camera3D = root.get_node("Camera3D")
	for f in [0, 15, 30, 45, 60, 90]:
		player.seek(float(f) / 30.0, true)
		await process_frame
		await process_frame
		var cp := cam.global_position
		var fwd := -cam.global_transform.basis.z
		var s := "f%03d cam=(%.1f,%.2f,%.1f) fwd=(%.2f,%.2f,%.2f)" % [f, cp.x, cp.y, cp.z, fwd.x, fwd.y, fwd.z]
		for nm in ["pl0000", "em1000"]:
			var ch: Node3D = root.get_node("Characters/" + nm)
			var sk: Skeleton3D = ch.get_node("Skeleton3D")
			var bp := sk.global_transform * sk.get_bone_global_pose(0).origin
			var to := bp - cp
			var ang: float = rad_to_deg(fwd.angle_to(to))
			s += " | %s hips=(%.1f,%.2f,%.1f) d=%.1f ang=%.0f" % [nm, bp.x, bp.y, bp.z, to.length(), ang]
		print(s)
