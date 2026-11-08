extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 4:
		await process_frame
	var ap: AnimationPlayer = sc.get_node_or_null("AnimationPlayer")
	var lib: AnimationLibrary = ap.get_animation_library("")
	var names: PackedStringArray = lib.get_animation_list()
	print("A player=", ap != null, " anims=", names.size())
	for nm in names:
		var a: Animation = lib.get_animation(nm)
		var wt := 0
		var first := ""
		for ti in a.get_track_count():
			var p: NodePath = a.track_get_path(ti)
			if String(p).contains(":w"):
				wt += 1
				if first == "":
					first = String(p)
		print("A ", nm, " tracks=", a.get_track_count(), " wtracks=", wt, " first=", first,
				" len=%.2f" % a.length)
	var head: MeshInstance3D = sc.get_node_or_null("Characters/pl0000/ev0001")
	print("H head=", head != null, " path=", str(sc.get_path_to(head)) if head != null else "")
	quit()
