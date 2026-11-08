extends SceneTree
func _initialize() -> void:
	var ps: PackedScene = load("res://imported/probe_cuts.tscn")
	var n: Node = ps.instantiate()
	var ap: AnimationPlayer = n.get_node_or_null("AnimationPlayer")
	print("nodes in the scene: ", n.get_child_count())
	if ap:
		print("AnimationPlayer: animations ", ap.get_animation_list().size(),
			" | first ", ap.get_animation_list()[0],
			" | cuts length ", ap.get_animation("cuts").length,
			" tracks ", ap.get_animation("cuts").get_track_count(),
			" markers ", ap.get_animation("cuts").get_marker_names().size())
	var cams := n.find_children("*", "Camera3D", true, false)
	print("cameras: ", cams.size(), (" | current " + str(cams[0].current)) if cams.size() > 0 else "")
	n.free()
	quit(0)
