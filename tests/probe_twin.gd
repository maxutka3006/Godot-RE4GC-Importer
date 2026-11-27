extends SceneTree
## Which meshes in area 0 are twins: same triangle count and same size, at different
## spots. The bridge shows up twice in the top view, so the pair has to come from two
## works. Also prints the six largest meshes, the black shells that hang over the room.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _tris(mi: MeshInstance3D) -> int:
	var n := 0
	var mesh: Mesh = mi.mesh
	for s in range(mesh.get_surface_count()):
		var idx = mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
		if idx != null:
			@warning_ignore("integer_division")
			n += (idx as PackedInt32Array).size() / 3
	return n


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area": 0, "room_works": true})
	if not bool(r.get("ok", false)):
		print("G build failed: ", r.get("errors", []))
		return
	var root: Node3D = r["root"]
	var groups := {}
	var by_volume: Array = []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var w: AABB = mi.global_transform * mi.mesh.get_aabb()
		var t := _tris(mi)
		by_volume.append({"n": mi.name, "v": w.size.x * w.size.y * w.size.z, "a": w})
		var key := "%d|%.1f|%.1f|%.1f" % [t, w.size.x, w.size.y, w.size.z]
		if not groups.has(key):
			groups[key] = []
		groups[key].append({"n": mi.name, "p": w.get_center(), "t": t})
	var rows: Array = []
	for k in groups.keys():
		var list: Array = groups[k]
		if list.size() >= 2:
			rows.append({"k": k, "list": list, "t": int(str(k).split("|")[0])})
	rows.sort_custom(func(a, b): return int(a["t"]) > int(b["t"]))
	print("G twins=%d meshes=%d" % [rows.size(), by_volume.size()])
	var printed := 0
	for row in rows:
		if printed >= 10:
			break
		print("G == tris=%d n=%d" % [row["t"], (row["list"] as Array).size()])
		for it in row["list"]:
			var p: Vector3 = it["p"]
			print("G    %-18s (%.1f, %.1f, %.1f)" % [it["n"], p.x, p.y, p.z])
		printed += 1
	by_volume.sort_custom(func(a, b): return float(a["v"]) > float(b["v"]))
	print("G -- largest")
	for i in range(mini(6, by_volume.size())):
		var e: Dictionary = by_volume[i]
		var a: AABB = e["a"]
		print("G    %-18s box=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f)" % [
			e["n"], a.position.x, a.position.y, a.position.z,
			a.size.x, a.size.y, a.size.z])
	print("G done")
