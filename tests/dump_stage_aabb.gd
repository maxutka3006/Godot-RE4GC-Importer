extends SceneTree
## The first version of this dump read mi.global_transform and got origin (0,0,0) for every node:
## a node added to the tree inside _initialize has no computed global transform yet, so that was a
## probe artefact, not a placement bug (record_transform itself returns the right origin, see
## dump_tf). This walks the parents by hand and reports real world boxes.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

var rows: Array = []

func _walk(n: Node3D, acc: Transform3D, tag: String) -> void:
	var t: Transform3D = acc * n.transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		var aabb: AABB = t * mi.mesh.get_aabb()
		var s := aabb.size
		rows.append([s.length(), String(mi.name), s.x, s.y, s.z, aabb.position.x, aabb.position.y, aabb.position.z])
	for c in n.get_children():
		if c is Node3D:
			_walk(c, t, tag)

func _initialize() -> void:
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
	var res: Dictionary = RS.build(st, {"textures": false, "empty_grey": true})
	var root: Node3D = res["root"]
	for blk in root.get_children():
		if blk is Node3D:
			_walk(blk, Transform3D.IDENTITY, String(blk.name))
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for r in rows:
		lo = Vector3(minf(lo.x, r[5]), minf(lo.y, r[6]), minf(lo.z, r[7]))
		hi = Vector3(maxf(hi.x, r[5] + r[2]), maxf(hi.y, r[6] + r[3]), maxf(hi.z, r[7] + r[4]))
	var size := hi - lo
	print("TOTAL meshes=%d size=(%.1f,%.1f,%.1f) min=(%.1f,%.1f,%.1f)" % [
			rows.size(), size.x, size.y, size.z, lo.x, lo.y, lo.z])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for i in mini(10, rows.size()):
		var r: Array = rows[i]
		print("TOP %-8s diag=%6.1f (%.1f x %.1f x %.1f)" % [r[1], r[0], r[2], r[3], r[4]])
	var f := FileAccess.open("/home/user/workspace/frames/stage_aabb.tsv", FileAccess.WRITE)
	f.store_line("# name\tdiag\tsx\tsy\tsz\tx\ty\tz")
	for r in rows:
		f.store_line("%s\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f" % [r[1], r[0], r[2], r[3], r[4], r[5], r[6], r[7]])
	f.close()
	print("WROTE %d rows" % rows.size())
	quit()
