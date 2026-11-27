extends SceneTree
## The 2108 triangle bridge model shows up 18 times in r100. This prints the block and work name
## behind each copy, so a repeat of one work across blocks is told apart from 18 real placements.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _blk(n: Node) -> String:
	var p: Node = n.get_parent()
	while p != null:
		if String(p.name).begins_with("Block"):
			return String(p.name)
		p = p.get_parent()
	return "?"


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"room_works": true})
	if not bool(r.get("ok", false)):
		print("Q build failed: ", r.get("errors", []))
		quit()
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)
	await process_frame
	var by_work := {}
	var n := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		@warning_ignore("integer_division")
		if mesh.get_faces().size() / 3 != 2108:
			continue
		n += 1
		var blk := _blk(mi)
		var key := "%s/%s" % [blk, String(mi.name)]
		by_work[key] = int(by_work.get(key, 0)) + 1
		print("Q %-20s pos=%s" % [key, str(mi.global_position.round())])
	print("Q bridges=%d keys=%d" % [n, by_work.size()])
	var keys: Array = by_work.keys()
	keys.sort()
	for k in keys:
		print("Q key %-24s x%d" % [String(k), int(by_work[k])])
	quit()
