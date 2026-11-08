extends SceneTree
## Screen position of the player's feet and head for the first frames of cut 0.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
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
	for t in [0.0, 1.0, 2.0]:
		pl.seek(t, true)
		await process_frame
		await process_frame
		var feet: Vector3 = leon.global_position
		var head: Vector3 = feet + Vector3(0, 1.75, 0)
		var sf: Vector2 = cam.unproject_position(feet)
		var sh: Vector2 = cam.unproject_position(head)
		var bh: bool = cam.is_position_behind(feet)
		print("T %.2f feet_screen=(%.0f,%.0f) head_screen=(%.0f,%.0f) behind=%s vp=%s" % [t, sf.x,
				sf.y, sh.x, sh.y, str(bh), str(root.size)])
	quit()
