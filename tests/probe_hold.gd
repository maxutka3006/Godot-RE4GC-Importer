extends SceneTree
## Samples the r120s00 cut seam at frame times and exactly between them, with hold_cuts on and off.

const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	await _go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	for hold in [true, false]:
		var world := Node3D.new()
		root.add_child(world)
		var imp = EI.new()
		var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
				"fade_in": false, "texrender": false, "sound": false, "hold_cuts": hold})
		var rn: Node3D = ev["root"]
		world.add_child(rn)
		var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
		var cam: Camera3D = rn.find_child("Camera3D", true, false)
		var chars: Node3D = rn.find_child("Characters", true, false)
		var car: Node3D = chars.get_node_or_null("obm1a00") if chars != null else null
		ap.speed_scale = 0.0
		ap.play("cuts")
		for t in [18.9857, 19.0000, 19.0199]:
			ap.seek(t, true)
			ap.speed_scale = 0.0
			await process_frame
			print("H hold=%s t=%.4f car=%.2f cam=%.2f" % [str(hold), t,
					car.global_position.x, cam.global_position.x])
		world.queue_free()
		await process_frame
	print("H done")
	quit()
