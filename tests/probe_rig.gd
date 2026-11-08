extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd",
			{"characters": true})
	var root: Node3D = r["root"]
	get_root().add_child(root)
	var player: AnimationPlayer = r["player"]
	player.play("cuts")
	player.seek(0.0, true)
	for nm in ["pl0000", "em1000"]:
		var ch: Node3D = root.get_node("Characters/" + nm)
		var sk: Skeleton3D = ch.get_node("Skeleton3D")
		var anim: Animation = player.get_animation("cuts")
		var paths := 0
		for i in anim.get_track_count():
			if String(anim.track_get_path(i)).begins_with("Characters/" + nm + "/Skeleton3D"):
				paths += 1
		print("%s bones=%d tracks_on_rig=%d" % [nm, sk.get_bone_count(), paths])
		for b in [0, 1, 2, 3]:
			print("  bone %d rest=%s pose_pos=%s pose_rot=%s" % [b,
					str(sk.get_bone_rest(b).origin.snapped(Vector3(0.01, 0.01, 0.01))),
					str(sk.get_bone_pose_position(b).snapped(Vector3(0.01, 0.01, 0.01))),
					str(sk.get_bone_pose_rotation(b).get_euler().snapped(Vector3(0.01, 0.01, 0.01)))])
	root.free()
	quit()
