extends SceneTree
const EI := preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	_run()


func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var a: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).mesh.get_aabb()
		out = a
		first = false
	for c in n.get_children():
		var b: AABB = _aabb(c)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out


func _run() -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd",
			{"characters": true})
	var root: Node3D = r["root"]
	get_root().add_child(root)
	var player: AnimationPlayer = r["player"]
	var cam: Camera3D = null
	for c in root.get_children():
		if c is Camera3D:
			cam = c
	player.play("cuts")
	var chars := root.get_node("Characters")
	for t in [0.0, 1.0]:
		player.seek(float(t), true)
		await process_frame
		var fwd: Vector3 = -cam.global_basis.z
		print("t=%.0f cam=%s fwd=%s fov=%.1f" % [float(t), cam.global_position, fwd, cam.fov])
		for ch in chars.get_children():
			var a: AABB = _aabb(ch)
			var c: Vector3 = a.get_center()
			var ang: float = rad_to_deg(fwd.angle_to((c - cam.global_position).normalized()))
			print("   %-8s aabb y %.2f..%.2f  center %s  ang %.1f" % [String(ch.name),
					a.position.y, a.position.y + a.size.y, c, ang])
	quit(0)
