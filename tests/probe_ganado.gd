extends SceneTree
func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	var em: Node3D = sc.get_node_or_null("Characters/em1000")
	if em == null:
		print("NOEM"); quit(); return
	var line := ""
	for c in em.get_children():
		if c is MeshInstance3D:
			line += "%s=%s " % [String(c.name), "on" if c.visible else "off"]
	print("EM ", line)
	var an: Animation = sc.get_node("AnimationPlayer").get_animation("cuts")
	for ti in an.get_track_count():
		var tp := String(an.track_get_path(ti))
		if tp.contains("wep0200"):
			print("WEPTRACK ", tp, " n=", an.track_get_key_count(ti))
	quit()
