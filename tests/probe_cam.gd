extends SceneTree
const EI := preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	_run()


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
	var chars := root.get_node_or_null("Characters")
	for t in [0.0, 1.0, 5.0, 10.0, 20.0, 30.0, 40.0]:
		player.seek(float(t), true)
		await process_frame
		print("t=%.0f cam pos=%s rot=%s fov=%.1f" % [float(t), cam.global_position,
				cam.global_rotation_degrees, cam.fov])
		if chars == null:
			continue
		for ch in chars.get_children():
			var d: float = ch.global_position.distance_to(cam.global_position)
			print("    %-8s at %s  dist %.2f m" % [String(ch.name), ch.global_position, d])
	quit(0)
