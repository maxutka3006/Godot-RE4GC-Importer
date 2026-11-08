extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	if ps == null:
		print("NOSCENE")
		quit()
		return
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	var node := sc.get_node_or_null("Characters/pl0000/Skeleton3D/attach_wep0200/wep0200")
	print("NODE ", node != null)
	var ap: AnimationPlayer = null
	for c in sc.get_children():
		if c is AnimationPlayer:
			ap = c
	for c in sc.get_children():
		if ap == null and c.get_child_count() > 0:
			for g in c.get_children():
				if g is AnimationPlayer:
					ap = g
	if ap == null:
		print("NOAP")
		quit()
		return
	var lib: AnimationLibrary = ap.get_animation_library("")
	for an in lib.get_animation_list():
		var a: Animation = lib.get_animation(an)
		for i in a.get_track_count():
			var p := String(a.track_get_path(i))
			if p.find("wep0200") >= 0:
				var keys: Array = []
				for k in a.track_get_key_count(i):
					keys.append("%.2f:%s" % [a.track_get_key_time(i, k), str(a.track_get_key_value(i, k))])
				print("T %s | %s" % [an, " ".join(keys)])
	quit()
