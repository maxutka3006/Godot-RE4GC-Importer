extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var stats: Dictionary = res["stats"]
	print("STATS records=%d placed=%d meshes=%d tris=%d smx=%d script=%d script_tris=%d" % [
		int(stats.records), int(stats.placed), int(stats.meshes), int(stats.triangles),
		int(stats.get("smx", 0)), int(stats.get("script_models", 0)),
		int(stats.get("script_tris", 0))])
	var root: Node3D = res["root"]
	var sn: Node3D = root.get_node_or_null("ScriptModels")
	if sn != null:
		for c in sn.get_children():
			var mi := c as MeshInstance3D
			print("SM %s tris=%d pos=(%.2f,%.2f,%.2f) aabb=%s" % [mi.name, _tris(mi),
				mi.position.x, mi.position.y, mi.position.z, str(mi.mesh.get_aabb().size)])
	print("ERRORS %d" % (stats.errors as Array).size())
	quit()

func _tris(mi: MeshInstance3D) -> int:
	var n := 0
	for i in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(i)
		@warning_ignore("integer_division")
		n += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
