extends SceneTree
## Where do the 38 copies of r100's most repeated mesh actually stand? Road segments in a row
## mean the scene is built the way the game builds it; a cluster means those works get a wrong
## transform. Rotations are printed too: a chain turns with the road, a pile does not.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": false})
	var root: Node3D = res.root
	# global_transform only composes inside the tree: a detached root reports the origin for all.
	get_root().add_child(root)
	var groups := {}
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var sz: Vector3 = mi.mesh.get_aabb().size
			var key := "%.1fx%.1fx%.1f" % [sz.x, sz.y, sz.z]
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(mi)
	var keys: Array = []
	for k in groups:
		keys.append(k)
	keys.sort_custom(func(a, b): return (groups[a] as Array).size() > (groups[b] as Array).size())
	for k in keys.slice(0, 2):
		var list: Array = groups[k]
		print("U %s n=%d" % [k, list.size()])
		for mi in list.slice(0, 40):
			var t: Transform3D = (mi as MeshInstance3D).global_transform
			var p: Vector3 = t.origin
			var e: Vector3 = t.basis.get_euler(EULER_ORDER_ZYX)
			var s: Vector3 = t.basis.get_scale()
			print("P   %-8s pos=(%8.2f, %6.2f, %8.2f) rot=(%7.1f, %7.1f, %7.1f) scl=(%.2f, %.2f, %.2f)" % [
				str((mi as MeshInstance3D).name), p.x, p.y, p.z,
				rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z), s.x, s.y, s.z])
	print("B done")
