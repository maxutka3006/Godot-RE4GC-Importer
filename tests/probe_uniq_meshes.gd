extends SceneTree
## How many distinct meshes does r100 actually place? The earlier probe keyed bins by its own
## mapping; this one reads the built tree, so it measures what the importer puts in the scene.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": false})
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame
	var counts := {}
	var total := 0
	for mi in _all_meshes(root):
		total += 1
		var key: String = _size_key(mi.mesh.get_aabb().size)
		counts[key] = int(counts.get(key, 0)) + 1
	print("U instances=%d unique=%d" % [total, counts.size()])
	var keys: Array = counts.keys()
	keys.sort_custom(func(a, b): return int(counts[a]) > int(counts[b]))
	for i in mini(12, keys.size()):
		print("U %-20s n=%d" % [keys[i], int(counts[keys[i]])])
	print("U done")
	quit()


func _all_meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_all_meshes(c))
	return out


func _size_key(s: Vector3) -> String:
	return "%.1fx%.1fx%.1f" % [s.x, s.y, s.z]
