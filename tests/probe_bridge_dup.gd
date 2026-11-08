extends SceneTree
## Which bin is placed many times in r100, and are the repeats the same transform seen from
## several .dat blocks (duplicates of the same scene) or genuinely different placements?
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		_collect(c, out)


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": false})
	var root: Node3D = res.root
	# global_transform only composes the parent chain inside the tree: a detached root makes every
	# mesh report the origin, which is what the first run measured (all 281 works at one point).
	get_root().add_child(root)
	await process_frame
	var mis: Array = []
	_collect(root, mis)
	print("B mesh_instances=", mis.size())
	for i in mini(6, mis.size()):
		var mi: MeshInstance3D = mis[i]
		print("B sample name=", mi.name, " parent=", mi.get_parent().name)
	var by_idx := {}
	for b in st.get("blocks", []):
		for w in b["smd"]["works"]:
			by_idx[int(w.get("index", -1))] = {"bin": int(w["bin"]), "blk": int(b.get("block", -1))}
	var per_bin := {}
	var instances := 0
	var unresolved := 0
	for mi in mis:
		if mi.mesh == null:
			continue
		var nm: String = str(mi.get_parent().name)
		var digits := ""
		for ch in nm:
			if ch >= "0" and ch <= "9":
				digits += ch
			elif digits != "":
				break
		if digits == "":
			unresolved += 1
			continue
		var idx: int = int(digits)
		if not by_idx.has(idx):
			unresolved += 1
			continue
		var bin: int = int(by_idx[idx]["bin"])
		var blk: int = int(by_idx[idx]["blk"])
		var t: Transform3D = mi.global_transform
		var key: String = "%.2f,%.2f,%.2f" % [t.origin.x, t.origin.y, t.origin.z]
		instances += 1
		if not per_bin.has(bin):
			per_bin[bin] = {"n": 0, "pos": {}, "blk": {}, "aabb": mi.mesh.get_aabb()}
		var e: Dictionary = per_bin[bin]
		e["n"] = int(e["n"]) + 1
		(e["pos"] as Dictionary)[key] = true
		(e["blk"] as Dictionary)[blk] = true
	var rows := []
	for bin in per_bin:
		var e: Dictionary = per_bin[bin]
		var a: AABB = e["aabb"]
		rows.append({"bin": bin, "n": int(e["n"]), "uniq": (e["pos"] as Dictionary).size(),
				"blk": (e["blk"] as Dictionary).size(),
				"size": "%.1fx%.1fx%.1f" % [a.size.x, a.size.y, a.size.z]})
	rows.sort_custom(func(x, y): return int(x["n"]) > int(y["n"]))
	print("B instances=", instances, " bins=", per_bin.size(), " unresolved=", unresolved)
	for i in mini(14, rows.size()):
		var r: Dictionary = rows[i]
		print("B bin=%d n=%d uniq_pos=%d blocks=%d mesh=%s" % [int(r["bin"]), int(r["n"]),
				int(r["uniq"]), int(r["blk"]), str(r["size"])])
	print("B done")
	quit()
