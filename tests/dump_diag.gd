extends SceneTree
## The per-mesh world box came out 54 x 28.5 x 56.5 m while the stage's own record box is 275 m
## long, so one of the two is measuring something else. This prints, for the first meshes, the
## local AABB, the node transform and the world AABB, plus the record positions straight from the
## loader: if the node transforms are identity the meshes never receive the work placement.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

func _initialize() -> void:
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var nrec := 0
	for blk in st.get("blocks", []):
		for w in blk["smd"]["works"]:
			if int(w["work_no"]) == SL.WORK_NO_UNUSED:
				continue
			nrec += 1
			var p: Vector3 = w["pos"]
			lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
			hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
	print("WORKS n=%d pos_min=(%.1f,%.1f,%.1f) pos_max=(%.1f,%.1f,%.1f) span=(%.1f,%.1f,%.1f)" % [
			nrec, lo.x, lo.y, lo.z, hi.x, hi.y, hi.z, hi.x - lo.x, hi.y - lo.y, hi.z - lo.z])

	var res: Dictionary = RS.build(st, {"textures": false, "empty_grey": true})
	var root: Node3D = res["root"]
	get_root().add_child(root)
	var shown := 0
	var olo := Vector3(INF, INF, INF)
	var ohi := Vector3(-INF, -INF, -INF)
	_walk(root, func(mi: MeshInstance3D) -> void:
		var o: Vector3 = mi.global_transform.origin
		olo = Vector3(minf(olo.x, o.x), minf(olo.y, o.y), minf(olo.z, o.z))
		ohi = Vector3(maxf(ohi.x, o.x), maxf(ohi.y, o.y), maxf(ohi.z, o.z))
		if shown < 5:
			var la: AABB = mi.mesh.get_aabb()
			var ga: AABB = mi.global_transform * la
			print("M%d %-8s local=(%.1f,%.1f,%.1f) origin=(%.1f,%.1f,%.1f) world=(%.1f,%.1f,%.1f) id=%s" % [
					shown, String(mi.name), la.size.x, la.size.y, la.size.z,
					o.x, o.y, o.z, ga.size.x, ga.size.y, ga.size.z,
					str(mi.transform == Transform3D.IDENTITY)])
			shown += 1)
	print("NODES origins_min=(%.1f,%.1f,%.1f) origins_max=(%.1f,%.1f,%.1f) span=(%.1f,%.1f,%.1f)" % [
			olo.x, olo.y, olo.z, ohi.x, ohi.y, ohi.z, ohi.x - olo.x, ohi.y - olo.y, ohi.z - olo.z])
	quit()

func _walk(n: Node, f: Callable) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		f.call(n)
	for c in n.get_children():
		_walk(c, f)
