extends SceneTree
## Do the characters stand where the cut films them: the anchors in place, the room attached, and
## at 2.00 s the camera, Leon's root, the lowest point of his visible meshes and the floor of the
## room right under him. A root that is right but feet in the air (or under the boards) is told
## apart from a root that never got the anchor.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var anchors := {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3.ZERO},
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"anchors": anchors})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var st: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(st, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "fog": false, "etc": false, "collision": false,
			"block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.play("cuts")
	ap.pause()
	ap.seek(2.0, true)
	for i in 6:
		await process_frame
	print("F cam=", cam.global_position, " fov=", cam.fov)
	var leon: Node3D = rn.find_child("pl0000", true, false)
	print("F leon=", leon.global_position)
	var lo := INF
	var hi := -INF
	for c in leon.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi == null or not mi.is_visible_in_tree():
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		lo = minf(lo, bb.position.y)
		hi = maxf(hi, bb.end.y)
	print("F leon_meshes y ", lo, " .. ", hi)
	# the room's own surfaces within 4 m of Leon's root, lowest one is the floor under him
	var fl := INF
	var nearest := ""
	var lp: Vector3 = leon.global_position
	for c in rr["root"].find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi == null:
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		var mid := bb.get_center()
		if Vector2(mid.x - lp.x, mid.z - lp.z).length() > 4.0:
			continue
		if bb.end.y < lo + 0.6 and bb.position.y < fl:
			fl = bb.position.y
			nearest = mi.name
	print("F room_floor_y=", fl, " under=", nearest)
	quit()
