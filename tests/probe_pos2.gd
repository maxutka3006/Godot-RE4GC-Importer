extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd",
			{"characters": true})
	var root: Node3D = r["root"]
	get_root().add_child(root)
	var player: AnimationPlayer = r["player"]
	player.play("cuts")
	player.seek(0.0, true)
	var cam: Node3D = root.get_node("Camera3D")
	print("cam pos=%s rot=%s" % [str(cam.global_position.snapped(Vector3(0.01, 0.01, 0.01))),
			str(cam.global_rotation_degrees.snapped(Vector3(0.1, 0.1, 0.1)))])
	for nm in ["pl0000", "em1000", "wep0200"]:
		var ch: Node3D = root.get_node("Characters/" + nm)
		print("%s pos=%s" % [nm, str(ch.global_position.snapped(Vector3(0.01, 0.01, 0.01)))])
	quit()
