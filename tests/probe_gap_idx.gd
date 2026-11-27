extends SceneTree
## Same list as probe_gap_work, but the node is looked up by the work's INDEX, which is what
## Re4Stage names it ("w%03d" % index). The 0xFE records (WORK_NO_NOT_REGISTERED) were all
## reported as missing before only because the name was built from WorkNo.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	await _run()
	quit()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var works: Array = []
	for it in st.get("entries", []):
		if String(it.get("tag", "")) == "SMD":
			works = (SL.parse_csmd(it["data"]) as Dictionary).get("works", [])
	var res: Dictionary = RS.build(st, {"textures": false, "etc_models": false, "script_models": false})
	var root: Node3D = res["root"]
	var by_name := {}
	_walk(root, by_name)
	var fe := 0
	var fe_tris := 0
	var fe_placed := 0
	for w in works:
		var d: Dictionary = w
		if int(d.get("work_no", 0)) != 254:
			continue
		fe += 1
		var nm := "w%03d" % int(d.get("index", -1))
		var t: int = int(by_name.get(nm, 0))
		if t > 0:
			fe_placed += 1
			fe_tris += t
		var p: Vector3 = d.get("pos", Vector3.ZERO)
		if p.length() > 2000.0:
			p = p * 0.001
		print("F idx=%d bin=%s pos=(%.2f, %.2f, %.2f) node=%s tris=%d" % [int(d.get("index", -1)), str(d.get("bin")), p.x, p.y, p.z, nm if t > 0 else "-", t])
	print("C fe_total=%d fe_placed=%d fe_tris=%d all_nodes=%d" % [fe, fe_placed, fe_tris, by_name.size()])


func _walk(n: Node, out: Dictionary) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var t := 0
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var arr: Array = mi.mesh.surface_get_arrays(s)
				var idx: Variant = arr[Mesh.ARRAY_INDEX]
				if idx != null:
					@warning_ignore("integer_division")
					t += (idx as PackedInt32Array).size() / 3
				else:
					@warning_ignore("integer_division")
					t += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		out[String(n.name)] = t
	for c in n.get_children():
		_walk(c, out)
