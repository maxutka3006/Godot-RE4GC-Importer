extends SceneTree
## Per-work triangle tally of r100: every MeshInstance3D under a block group is measured, so it
## shows whether a work that points at a COMMON bin gets real geometry or an empty mesh. The
## port counts 331118 triangles for the five BLK files, our placements gave 125416.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _tris(mi: MeshInstance3D) -> int:
	if mi.mesh == null:
		return 0
	var n := 0
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		if idx.size() > 0:
			@warning_ignore("integer_division")
			n += idx.size() / 3
		else:
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			@warning_ignore("integer_division")
			n += v.size() / 3
	return n


func _walk(n: Node, acc: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		acc.append(n)
	for c in n.get_children():
		_walk(c, acc)


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH)
	for b in range(5):
		var opts := {"block": b, "room_works": false, "build_meshes": true, "textures": false}
		var t0: int = Time.get_ticks_msec()
		var r: Dictionary = RS.build(stage, opts)
		if not r.get("ok", false):
			print("W blk%d err=%s" % [b, str(r.get("error", ""))])
			continue
		var acc: Array = []
		_walk(r["root"], acc)
		var per: Dictionary = {}
		var zero: int = 0
		var total: int = 0
		for mi in acc:
			var nm := String(mi.name)
			var t: int = _tris(mi)
			total += t
			if t == 0 and nm.begins_with("w"):
				zero += 1
			per[nm] = int(per.get(nm, 0)) + t
		var top: Array = per.keys()
		top.sort_custom(func(a, c): return int(per[a]) > int(per[c]))
		var head: Array = []
		for i in range(mini(6, top.size())):
			head.append("%s=%d" % [str(top[i]), int(per[top[i]])])
		print("W blk%d nodes=%d tris=%d zero=%d err=%s ms=%d" % [
			b, acc.size(), total, zero, str(r["stats"].get("errors", [])), Time.get_ticks_msec() - t0])
		print("W blk%d top %s" % [b, ", ".join(head)])
		r["root"].free()
	print("W done")
	quit()
