extends SceneTree
## Are the big flat surfaces black because of their vertex colours? The room's GX lighting is
## baked into the colour array on disc; if those come out at zero the surface stays black no
## matter how its normals point.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _stats(mi: MeshInstance3D) -> String:
	var mesh: Mesh = mi.mesh
	if mesh == null or mesh.get_surface_count() == 0:
		return "no_mesh"
	var arr: Array = mesh.surface_get_arrays(0)
	var col = arr[Mesh.ARRAY_COLOR]
	if col == null or (col as PackedColorArray).is_empty():
		return "no_color"
	var c: PackedColorArray = col
	var r := 0.0
	var g := 0.0
	var b := 0.0
	var dark := 0
	for i in c.size():
		r += c[i].r
		g += c[i].g
		b += c[i].b
		if c[i].r + c[i].g + c[i].b < 0.05:
			dark += 1
	var n := float(c.size())
	return "col=%d mean=(%.3f,%.3f,%.3f) dark=%d%%" % [c.size(), r / n, g / n, b / n, int(100.0 * dark / n)]


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH, {})
	if not st.get("ok", false):
		print("G stage: %s" % st.get("error", ""))
		return
	var r: Dictionary = RS.build(st, {"block": -1, "block_area": 1, "room_works": false,
			"sat_ground": false, "dedupe_overlap": -1.0})
	if not r.get("ok", false):
		print("G build: %s" % r.get("error", ""))
		return
	var root: Node3D = r["root"]
	var found := 0
	print("G meshes=%d tris=%d" % [int(r["stats"]["meshes"]), int(r["stats"]["triangles"])])
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		var box: AABB = m.mesh.get_aabb() if m.mesh != null else AABB()
		var span: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
		if span < 35.0:
			continue
		found += 1
		if found > 24:
			continue
		var par: Node = m.get_parent()
		print("G %s/%s span=%.1f %s" % [par.name if par else "?", m.name, span, _stats(m)])
	print("G big=%d" % found)
	print("G done")
