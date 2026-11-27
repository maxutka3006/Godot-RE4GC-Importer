extends SceneTree
## Which work of r101 is the ground? Builds the room without textures and reports the world AABB
## of every placed work, sorted by footprint. A ground plane is wide and flat, so it stands out.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var stage: Dictionary = SL.load_stage(PATH)
	print("G records=", _count_works(stage))
	var res: Dictionary = RS.build(stage, {"textures": false, "script_models": false})
	var root: Node3D = res["root"]
	var rows: Array = []
	for sm in RS._das_smds(stage):
		var bins: Dictionary = sm["bins"]
		for w in sm["smd"]["works"]:
			if int(w["work_no"]) == SL.WORK_NO_UNUSED:
				continue
			var hit: Dictionary = bins.get(int(w["bin"]), {})
			rows.append({"idx": int(w["index"]), "wn": int(w["work_no"]), "bin": int(w["bin"]),
					"tpl": int(w["tpl"]), "fl": int(w["flags"]),
					"has_bin": not hit.is_empty(), "size": Vector3.ZERO,
					"pos": Vector3.ZERO, "tris": 0})
	var by_idx := {}
	for r in rows:
		by_idx[int(r["idx"])] = r
	for block in root.get_children():
		for mi in block.get_children():
			if not (mi is MeshInstance3D) or mi.mesh == null:
				continue
			var key := int(String(mi.name).substr(1))
			var r: Dictionary = by_idx.get(key, {})
			if r.is_empty():
				continue
			var xf: Transform3D = mi.global_transform
			var box: AABB = xf * mi.mesh.get_aabb()
			r["size"] = box.size
			r["pos"] = box.get_center()
			var n := 0
			for s in mi.mesh.get_surface_count():
				var arr: Array = mi.mesh.surface_get_arrays(s)
				@warning_ignore("integer_division")
				n += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			r["tris"] = n
	rows.sort_custom(func(a, b): return a["size"].x * a["size"].z > b["size"].x * b["size"].z)
	print("G top by footprint:")
	for i in mini(15, rows.size()):
		var r: Dictionary = rows[i]
		print("G w%03d wn=%d bin=%d tpl=%d fl=0x%02x size=%.1fx%.1fx%.1f pos=(%.1f,%.1f,%.1f) tris=%d" % [
				int(r["idx"]), int(r["wn"]), int(r["bin"]), int(r["tpl"]), int(r["fl"]),
				r["size"].x, r["size"].y, r["size"].z, r["pos"].x, r["pos"].y, r["pos"].z,
				int(r["tris"])])
	var flat: Array = []
	for r in rows:
		if r["size"].x * r["size"].z > 40.0 and r["size"].y < 1.5:
			flat.append(r)
	print("G flat and wide: ", flat.size())
	for r in flat:
		print("G  flat w%03d bin=%d size=%.1fx%.1fx%.1f y=%.2f" % [int(r["idx"]), int(r["bin"]),
				r["size"].x, r["size"].y, r["size"].z, r["pos"].y])
	var no_bin := 0
	for r in rows:
		if not bool(r["has_bin"]):
			no_bin += 1
	print("G works=%d placed=%d no_bin=%d tris=%d" % [rows.size(), int(res["stats"]["placed"]),
			no_bin, int(res["stats"]["triangles"])])
	print("G errors=", res["stats"]["errors"])
	quit(0)


func _count_works(stage: Dictionary) -> int:
	var n := 0
	for sm in RS._das_smds(stage):
		n += (sm["smd"]["works"] as Array).size()
	return n
