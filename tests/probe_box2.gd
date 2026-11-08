extends SceneTree
## Where the weapon sits relative to the hand, and which mesh lands in the upper part of the frame.

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node = ps.instantiate()
	root.add_child(sc)
	var pl: AnimationPlayer = sc.find_child("AnimationPlayer", true, false)
	pl.play("cuts")
	pl.seek(3.5, true)
	await process_frame
	await process_frame
	var cam: Camera3D = sc.find_child("Camera3D", true, false)
	print("cam pos=%s fov=%.1f" % [str(cam.global_position.snapped(Vector3.ONE * 0.01)), cam.fov])
	var wp: Node3D = sc.find_child("wep0200", true, false)
	print("wep0200 parent=%s chain:" % wp.get_parent().name)
	var n: Node = wp
	while n != null and n != sc:
		if n is Node3D:
			print("   %s local=%s" % [n.name, str((n as Node3D).position.snapped(Vector3.ONE * 0.001))])
		n = n.get_parent()
	for c in sc.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var aabb: AABB = mi.global_transform * mi.get_aabb()
		var ctr: Vector3 = aabb.get_center()
		var sp: Vector2 = cam.unproject_position(ctr)
		if sp.y < 648.0 * 0.55 and sp.x > 200.0 and sp.x < 950.0:
			print("  IN FRAME %-12s <- %-12s screen=(%.0f,%.0f) y=%.2f" % [
				mi.name, mi.get_parent().name, sp.x, sp.y, ctr.y])
	quit(0)
