extends SceneTree
## Does the event camera look at the player at all? Prints the camera basis and where the player
## projects on screen for the first seconds of cut 0.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var anchors := {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "anchors": anchors})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var pl: AnimationPlayer = ev["player"]
	pl.play("cuts")
	var cam: Camera3D = rn.get_node("Camera3D")
	cam.current = true
	var leon: Node3D = rn.get_node("Characters/pl0000")
	for t in [0.0, 0.5, 1.0, 2.0, 4.0]:
		pl.seek(t, true)
		await process_frame
		await process_frame
		var fwd: Vector3 = -cam.global_transform.basis.z
		var to: Vector3 = (leon.global_position + Vector3(0, 0.9, 0)) - cam.global_position
		var ang: float = rad_to_deg(fwd.angle_to(to))
		var behind: bool = cam.is_position_behind(leon.global_position + Vector3(0, 0.9, 0))
		print("T %.2f fwd=(%.2f,%.2f,%.2f) dist=%.2f ang=%.1f behind=%s" % [t, fwd.x, fwd.y,
				fwd.z, to.length(), ang, str(behind)])
	quit()
