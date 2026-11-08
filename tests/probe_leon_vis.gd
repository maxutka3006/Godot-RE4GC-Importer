extends SceneTree
## Where the player node actually is and whether it is drawn at the first frames of cut 0.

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
	var leon: Node3D = rn.get_node_or_null("Characters/pl0000")
	if leon == null:
		for c in rn.get_node("Characters").get_children():
			print("CHAR %s" % c.name)
		print("ERR no pl0000 node")
		quit()
		return
	for t in [0.0, 0.5, 1.0, 3.0]:
		pl.seek(t, true)
		await process_frame
		await process_frame
		var gp: Vector3 = leon.global_position
		var vis := 0
		var tot := 0
		var stack: Array = [leon]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				tot += 1
				if (n as MeshInstance3D).is_visible_in_tree():
					vis += 1
			for c in n.get_children():
				stack.append(c)
		print("T %.2f pos=(%.2f,%.2f,%.2f) vis=%d/%d scale=%s" % [t, gp.x, gp.y, gp.z, vis, tot,
				str(leon.scale)])
	quit()
