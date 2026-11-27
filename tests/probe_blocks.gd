extends SceneTree
## Which block each road segment comes from: node names are index-based and repeat between
## .dat blocks, so the block is part of the key. Prints triangles per block and, for the
## largest mesh groups, the block, name, triangle count and world placement of each copy.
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
	await process_frame
	var by_rid: Dictionary = {}
	var block_tris: Dictionary = {}
	for blk in root.get_children():
		var blk_name := str(blk.name)
		var tris := 0
		for mi in blk.get_children():
			if not (mi is MeshInstance3D):
				continue
			var m: Mesh = mi.mesh
			if m == null or m.get_surface_count() == 0:
				continue
			var a: Array = m.surface_get_arrays(0)
			if a.size() <= Mesh.ARRAY_INDEX or a[Mesh.ARRAY_INDEX] == null:
				continue
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			@warning_ignore("integer_division")
			var n: int = idx.size() / 3
			tris += n
			var rid := m.get_rid()
			if not by_rid.has(rid):
				by_rid[rid] = []
			var xf: Transform3D = mi.global_transform
			var rot: Vector3 = xf.basis.get_euler()
			(by_rid[rid] as Array).append({
				"blk": blk_name, "name": str(mi.name), "tris": n,
				"pos": xf.origin, "rot": rot})
		block_tris[blk_name] = tris
	for k in block_tris.keys():
		print("B block %s tris=%d" % [str(k), int(block_tris[k])])
	var groups: Array = []
	for rid in by_rid:
		var arr: Array = by_rid[rid]
		groups.append({"n": arr.size(), "arr": arr})
	groups.sort_custom(func(x, y): return int(x["n"]) > int(y["n"]))
	for g in groups.slice(0, 3):
		var arr: Array = g["arr"]
		var first: Dictionary = arr[0]
		print("G n=%d tris=%d block=%s name=%s" % [int(g["n"]), int(first["tris"]), str(first["blk"]), str(first["name"])])
		for e in arr.slice(0, 10):
			var p: Vector3 = e["pos"]
			var r: Vector3 = e["rot"]
			print("P %s %s pos=(%.2f,%.2f,%.2f) rot=(%.1f,%.1f,%.1f)" % [
				str(e["blk"]), str(e["name"]), p.x, p.y, p.z,
				rad_to_deg(r.x), rad_to_deg(r.y), rad_to_deg(r.z)])
	print("B done")
	quit()
