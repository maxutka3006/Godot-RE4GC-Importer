extends SceneTree
## Where the characters actually stand at 2.00 s, with the anchors the plugin passes and without
## them. Prints the camera, the node, and the union AABB of the visible meshes, so a character that
## renders nowhere is told apart from one that renders off frame.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	_go()


func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		if first:
			out = bb
			first = false
		else:
			out = out.merge(bb)
	return out


func _run(tag: String, anchors: Dictionary) -> void:
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"anchors": anchors})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "light_shadows": false, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.play("cuts")
	ap.seek(2.0, true)
	for i in 6:
		await process_frame
	var cp: Vector3 = cam.global_position
	print("A %s cam=(%.2f,%.2f,%.2f)" % [tag, cp.x, cp.y, cp.z])
	for nm in ["pl0000", "em1000"]:
		var n: Node3D = rn.find_child(nm, true, false)
		if n == null:
			print("A %s %s missing" % [tag, nm])
			continue
		var b := _aabb(n)
		var c: Vector3 = b.get_center()
		var gt := n.global_position
		print("A %s %-7s node=(%.2f,%.2f,%.2f) aabb_c=(%.2f,%.2f,%.2f) size=(%.2f,%.2f,%.2f) dist=%.2f" % [
				tag, nm, gt.x, gt.y, gt.z, c.x, c.y, c.z, b.size.x, b.size.y, b.size.z,
				cp.distance_to(c)])
	world.queue_free()
	await process_frame


func _go() -> void:
	root.size = Vector2i(320, 180)
	var anchors := {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}
	await _run("anch", anchors)
	await _run("none", {})
	quit()
