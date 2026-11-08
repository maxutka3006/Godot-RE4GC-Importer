extends SceneTree

func _initialize() -> void:
	var sc: Node = load("res://imported/r100s03_cuts.tscn").instantiate()
	root.add_child(sc)
	var n = sc.get_node_or_null("Characters/pl0000/CoatPendulum")
	print("DIAG node=%s" % [n != null])
	if n == null:
		quit()
		return
	print("DIAG parent=%s script=%s" % [n.get_parent().name,
			n.get_script().resource_path if n.get_script() else "none"])
	print("DIAG skel=%s" % [n.get("skel")])
	print("DIAG links=%d" % [n.links.size()])
	var sk = n.get_parent().get_node_or_null("Skeleton3D")
	print("DIAG skelfind=%s bones=%d" % [sk != null, sk.get_bone_count() if sk else -1])
	if n.get("skel") == null and sk != null:
		n.set("skel", sk)
		n.prepare()
		print("DIAG after prepare links=%d b29=%s b86=%s" % [n.links.size(),
				sk.get_bone_name(29), sk.get_bone_name(86)])
	quit()
