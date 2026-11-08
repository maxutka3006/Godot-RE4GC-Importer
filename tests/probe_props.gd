extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 4:
		await process_frame
	var head: MeshInstance3D = sc.get_node_or_null("Characters/pl0000/ev0001")
	print("P head=", head != null)
	var scr = head.get_script()
	print("P script=", scr, " valid=", scr != null and scr.can_instantiate() if scr != null else false)
	var props := 0
	var names := ""
	for p in head.get_property_list():
		var nm := String(p["name"])
		if nm.begins_with("w") and nm.length() <= 3:
			props += 1
			if props <= 5:
				names += nm + " "
	print("P wprops=", props, " names=", names)
	var raw = head.get("w3")
	print("P get w3=", raw, " type=", typeof(raw))
	head.set("w3", 0.5)
	print("P set w3=0.5 -> get=", head.get("w3"))
	var ap: AnimationPlayer = sc.get_node_or_null("AnimationPlayer")
	ap.play("cuts")
	ap.seek(2.6, true)
	for i in 3:
		await process_frame
	var l := "K t=%.2f " % ap.current_animation_position
	for i in 33:
		var v = head.get("w%d" % i)
		if v != null and absf(float(v)) > 0.001:
			l += "w%d=%.3f " % [i, float(v)]
	print(l)
	quit()
