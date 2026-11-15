extends SceneTree
## The first frames of r120s01 read upside down in the clip: the forest hangs from the top of the
## frame. This prints the camera basis and the car position over the shot, so the cause is measured
## instead of guessed - an inverted basis.y is the camera, a normal basis with hanging trees is the room.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s01.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": false, "filters": false,
			"camera": true, "sound": false})
	print("K ok=", ev.get("ok", false))
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	if ap == null or cam == null:
		print("K ap=", ap, " cam=", cam)
		quit()
		return
	ap.play("cuts")
	for t in [0.5, 1.5, 3.0, 5.0, 8.0]:
		ap.seek(t, true)
		await process_frame
		var b := cam.global_transform.basis
		print("K t=%.1f pos=(%.2f, %.2f, %.2f) up=(%.2f, %.2f, %.2f) fwd=(%.2f, %.2f, %.2f)" % [
				t, cam.global_position.x, cam.global_position.y, cam.global_position.z,
				b.y.x, b.y.y, b.y.z, -b.z.x, -b.z.y, -b.z.z])
		for nm in ["obm1a00", "pl0000", "pl0010"]:
			var n: Node3D = rn.find_child(nm, true, false)
			if n != null:
				var p: Vector3 = n.global_position
				print("K   %s (%.2f, %.2f, %.2f)" % [nm, p.x, p.y, p.z])
	quit()
