extends SceneTree
## Which mesh of the character sticks up above the head at 3.5 s: name, parent, global AABB.

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node = ps.instantiate()
	root.add_child(sc)
	var pl: AnimationPlayer = sc.find_child("AnimationPlayer", true, false)
	pl.play("cuts")
	pl.seek(3.5, true)
	await process_frame
	await process_frame
	for nm in ["pl0000", "em1000"]:
		var ch: Node = sc.find_child(nm, true, false)
		print("== ", nm, " ==")
		for c in ch.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			var aabb: AABB = mi.global_transform * mi.get_aabb()
			print("  %-14s <- %-12s y %.2f..%.2f x %.2f..%.2f z %.2f..%.2f vis=%s" % [
				mi.name, mi.get_parent().name, aabb.position.y, aabb.end.y,
				aabb.position.x, aabb.end.x, aabb.position.z, aabb.end.z, mi.visible])
	quit(0)
