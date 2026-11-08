extends SceneTree
## What the r100 stage actually looks like as built: the world-space box of the whole room and of
## every top-level piece, so a record that lands far outside the level is named instead of hidden
## inside one total.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")


func _merge(node: Node, acc: Array) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var mi: MeshInstance3D = node
		var xf: Transform3D = _world_xf(mi)
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in range(0, pts.size(), 7):
				var w: Vector3 = xf * pts[i]
				acc[0] = Vector3(minf(acc[0].x, w.x), minf(acc[0].y, w.y), minf(acc[0].z, w.z))
				acc[1] = Vector3(maxf(acc[1].x, w.x), maxf(acc[1].y, w.y), maxf(acc[1].z, w.z))
	for c in node.get_children():
		_merge(c, acc)


func _world_xf(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and not (cur is Node3D and cur.get_parent() == null):
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func _initialize() -> void:
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
	print("STAGE ok=%s blocks=%d room=%s" % [st.get("ok"), (st.get("blocks", []) as Array).size(), st.get("room", "")])
	var recs: Array = st.get("records", [])
	print("RECORDS %d" % recs.size())
	var big: Array = []
	for r in recs:
		var p: Vector3 = r.get("pos", Vector3.ZERO)
		if absf(p.x) > 200.0 or absf(p.y) > 200.0 or absf(p.z) > 200.0:
			big.append("%s pos=(%.0f,%.0f,%.0f)" % [r.get("bin", -1), p.x, p.y, p.z])
	print("FAR records=%d %s" % [big.size(), ", ".join(big.slice(0, 8))])
	var res: Dictionary = RS.build(st, {})
	var root: Node3D = res["root"]
	var acc := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	_merge(root, acc)
	print("BOX lo=%s hi=%s size=%s center=%s" % [
		acc[0], acc[1], acc[1] - acc[0], (acc[0] + acc[1]) * 0.5])
	var s: Dictionary = res["stats"]
	print("STATS records %d placed %d meshes %d tris %d tpls %d tex_max %d" % [
		s.records, s.placed, s.meshes, s.triangles, s.tpls, s.tex_max])
	root.free()
	quit()
