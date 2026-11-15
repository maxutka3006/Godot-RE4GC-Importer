extends SceneTree
## Walks the r120s00 timeline and prints where the car body and the camera are at each sample, to
## find the moment the whole scene jumps the 65 m seen between cut 0 and cut 1.

const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const FPS := 29.97
const TIMES := [0.0, 2.0, 5.0, 10.0, 15.0, 18.0, 18.9, 19.0, 19.02, 19.1, 19.5, 20.0, 22.0, 24.0]


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)

	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false})
	print("P ok=", ev.get("ok", false))
	for e in imp.errors:
		print("P err ", e)
	var rn: Node3D = ev["root"]
	world.add_child(rn)

	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var chars: Node3D = rn.find_child("Characters", true, false)
	var car: Node3D = null
	if chars != null:
		car = chars.get_node_or_null("obm1a00") as Node3D
	print("P car=", car != null, " cam=", cam != null)
	ap.speed_scale = 0.0
	ap.play("cuts")

	for t in TIMES:
		ap.seek(float(t), true)
		ap.speed_scale = 0.0
		await process_frame
		var cp := Vector3.ZERO
		var cam_p := Vector3.ZERO
		if cam != null:
			cam_p = cam.global_position
		if car != null:
			cp = car.global_position
		print("P t=%6.3f f=%5d car=%s cam=%s d=%.2f" % [float(t), int(round(float(t) * FPS)),
				cp.snapped(Vector3(0.01, 0.01, 0.01)), cam_p.snapped(Vector3(0.01, 0.01, 0.01)),
				cp.distance_to(cam_p)])
	quit()
