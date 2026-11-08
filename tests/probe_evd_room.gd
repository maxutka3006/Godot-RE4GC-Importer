extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true})
	if not res.get("ok", false):
		print("E event fail ", res.get("error", ""))
		quit()
		return
	var root: Node3D = res["root"]
	var stage: Dictionary = SL.load_stage(ROOM)
	if not stage.get("ok", false):
		print("E room fail ", stage.get("error", ""))
		quit()
		return
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": false, "fog": false,
			"etc": false, "collision": false, "block": -1})
	if not rr.get("ok", false):
		print("E room build fail ", rr.get("error", ""))
		quit()
		return
	var rn: Node3D = rr["root"]
	root.add_child(rn)
	get_root().add_child(root)
	await process_frame
	await process_frame
	print("E room placed=%d tris=%d" % [int(rr.stats.placed), int(rr.stats.triangles)])
	var raabb: AABB = _aabb(rn)
	print("E room aabb P=%s S=%s" % [raabb.position, raabb.size])
	var placed: Array = res.info.get("placed", [])
	print("E chars=%d" % placed.size())
	var holder: Node = root.find_child("Characters", true, false)
	if holder != null:
		for ch in holder.get_children():
			if not (ch is Node3D):
				continue
			var gp: Vector3 = ch.global_position
			print("C %s pos=(%.2f, %.2f, %.2f) in_room=%s" % [ch.name, gp.x, gp.y, gp.z,
					raabb.has_point(gp)])
	quit()

func _aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D and cur.mesh != null:
			var b: AABB = cur.global_transform * cur.get_aabb()
			if first:
				box = b
				first = false
			else:
				box = box.merge(b)
		for c in cur.get_children():
			stack.append(c)
	return box
