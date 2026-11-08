extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	var ap: AnimationPlayer = sc.get_node_or_null("AnimationPlayer")
	if ap == null:
		print("AN none")
		quit()
		return
	var names := ap.get_animation_list()
	print("AN ", names)
	var an: Animation = ap.get_animation(names[0])
	for i in an.get_track_count():
		var ps2: String = String(an.track_get_path(i))
		if ps2.contains("parts_") and (ps2.contains("parts_03") or ps2.contains("parts_04") or ps2.contains("parts_05") or ps2.contains("parts_06")):
			var n := an.track_get_key_count(i)
			var v0 = an.track_get_key_value(i, 0)
			var vl = an.track_get_key_value(i, n - 1)
			print("T ", ps2, " keys=", n, " first=", v0, " last=", vl)
	quit()
