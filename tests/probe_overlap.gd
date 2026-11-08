extends SceneTree
## r100: overlap audit. Same mesh (RID) whose XZ footprints overlap by more than half of the
## smaller one means the room stacks the same piece on itself - that is the "bridge heap".
## Identity (same spot, same yaw) found nothing; overlap is the measure that matches what is seen.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": false, "room_works": true})
	if not res.get("ok", false):
		print("O build failed %s" % str(res.get("error")))
		return
	var root: Node3D = res["root"]
	get_root().add_child(root)
	await process_frame
	var by_rid: Dictionary = {}
	_collect(root, by_rid)
	var total := 0
	var drop := 0
	var groups := 0
	for rid in by_rid:
		var arr: Array = by_rid[rid]
		total += arr.size()
		var keep: Array = []
		var dropped: int = 0
		for it in arr:
			var dup := false
			for k in keep:
				if _overlap(it["r"], k["r"]) > 0.6:
					dup = true
					break
			if dup:
				dropped += 1
			else:
				keep.append(it)
		if dropped > 0:
			groups += 1
			drop += dropped
			var a0: AABB = arr[0]["a"]
			print("O rid=%s n=%d drop=%d size=%.1fx%.1fx%.1f" % [str(rid), arr.size(), dropped,
					a0.size.x, a0.size.y, a0.size.z])
	print("O instances=%d groups=%d drop=%d keep=%d" % [total, groups, drop, total - drop])
	quit()


func _collect(n: Node, out: Dictionary) -> void:
	for c in n.get_children():
		var mi := c as MeshInstance3D
		if mi != null and mi.mesh != null:
			var rid = mi.mesh.get_rid()
			var gt: Transform3D = mi.global_transform
			var a: AABB = mi.mesh.get_aabb()
			var ctr: Vector3 = gt * a.get_center()
			var s: Vector3 = gt.basis.get_scale()
			var ex: Vector3 = Vector3(a.size.x * absf(s.x), a.size.y * absf(s.y), a.size.z * absf(s.z)) * 0.5
			var r := Rect2(ctr.x - ex.x, ctr.z - ex.z, ex.x * 2.0, ex.z * 2.0)
			if not out.has(rid):
				out[rid] = []
			(out[rid] as Array).append({"r": r, "p": ctr, "a": a})
		_collect(c, out)


func _overlap(a: Rect2, b: Rect2) -> float:
	var i: Rect2 = a.intersection(b)
	if i.size.x <= 0.0 or i.size.y <= 0.0:
		return 0.0
	var small: float = minf(a.size.x * a.size.y, b.size.x * b.size.y)
	if small <= 0.001:
		return 0.0
	return (i.size.x * i.size.y) / small
