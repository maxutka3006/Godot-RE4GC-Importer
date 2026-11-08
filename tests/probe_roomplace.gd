extends SceneTree
## r100 with its own .das SMD tables switched on: the five .dat blocks place 281 works, and the
## two archive-level tables add 31 more, 29 of which stand far from every block node.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	for flag in [false, true]:
		var res: Dictionary = RS.build(st, {"room_works": flag, "textures": false})
		var s: Dictionary = res.stats
		print("P room_works=%s ok=%s placed=%d meshes=%d records=%d err=%d" % [
				str(flag), str(res.ok), int(s.placed), int(s.meshes), int(s.records),
				s.errors.size()])
		var root: Node3D = res.root
		for c in root.get_children():
			if str(c.name).begins_with("BlockDAS"):
				print("N %s children=%d" % [c.name, c.get_child_count()])
		for e in (s.errors as Array).slice(0, 4):
			print("E %s" % e)
	quit()
