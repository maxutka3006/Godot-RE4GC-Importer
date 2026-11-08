extends SceneTree

const SL := preload("res://re4/StageLoader.gd")
const RS := preload("res://re4/Re4Stage.gd")

func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var stage: Dictionary = SL.load_stage("/home/user/workspace/re4data/St1/r100.das")
	if not stage.ok:
		print("stage ERROR: ", stage.error)
		quit(1)
		return
	var t1 := Time.get_ticks_msec()
	print("stage: ", stage.room, " | blocks ", stage.blocks.size(), " | ", t1 - t0, " ms")
	var res: Dictionary = RS.build(stage)
	var t2 := Time.get_ticks_msec()
	if not res.ok:
		print("build ERROR: ", res.error)
		quit(1)
		return
	for line in RS.describe(res, stage):
		print(line)
	var errs: Array = res.stats.errors
	print("errors: ", errs.size())
	for i in mini(5, errs.size()):
		print("  ", errs[i])
	var root: Node3D = res.root
	var total_aabb := AABB()
	var first := true
	for b in root.get_children():
		for mi in b.get_children():
			if mi is MeshInstance3D and mi.mesh != null:
				var box: AABB = mi.transform * mi.mesh.get_aabb()
				total_aabb = box if first else total_aabb.merge(box)
				first = false
	print("room bounds: ", total_aabb)
	print("build: ", t2 - t1, " ms, total ", Time.get_ticks_msec() - t0, " ms")
	root.free()
	quit(0)
