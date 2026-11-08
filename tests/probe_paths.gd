extends SceneTree

func _walk(n: Node, path: String, out: Array) -> void:
	for c in n.get_children():
		var p := path + "/" + String(c.name) if path != "" else String(c.name)
		if p.contains("wep") or p.contains("em1000"):
			out.append("%s (%s)" % [p, c.get_class()])
		_walk(c, p, out)

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	var out: Array = []
	_walk(sc, "", out)
	for l in out:
		print("N ", l)
	print("HAS Characters/wep0200 = ", sc.get_node_or_null("Characters/wep0200") != null)
	quit()
