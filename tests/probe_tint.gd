extends SceneTree
## Which branch paints the big flat surfaces black? Prints the material actually set on each
## large mesh: albedo colour, whether it carries a texture, and its shading/transparency mode.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _mat(mi: MeshInstance3D) -> String:
	var mesh: Mesh = mi.mesh
	if mesh == null or mesh.get_surface_count() == 0:
		return "no_mesh"
	var mat: Material = mesh.surface_get_material(0)
	if mat == null:
		return "no_mat"
	var mm: StandardMaterial3D = mat as StandardMaterial3D
	if mm == null:
		return "not_std:%s" % mat.get_class()
	var line := "alb=(%.2f,%.2f,%.2f,%.2f)" % [mm.albedo_color.r, mm.albedo_color.g,
			mm.albedo_color.b, mm.albedo_color.a]
	line += " shade=%d" % int(mm.shading_mode)
	line += " tex=%s" % ("yes" if mm.albedo_texture != null else "no")
	line += " blend=%d" % int(mm.transparency)
	line += " spec=%.2f" % mm.metallic_specular
	return line


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH, {})
	if not st.get("ok", false):
		print("T stage: %s" % st.get("error", ""))
		return
	var r: Dictionary = RS.build(st, {"block": -1, "block_area": 1, "room_works": false,
			"sat_ground": false, "dedupe_overlap": -1.0})
	if not r.get("ok", false):
		print("T build: %s" % r.get("error", ""))
		return
	var root: Node3D = r["root"]
	var found := 0
	print("T meshes=%d tris=%d" % [int(r["stats"]["meshes"]), int(r["stats"]["triangles"])])
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		var box: AABB = m.mesh.get_aabb() if m.mesh != null else AABB()
		var span: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
		if span < 35.0:
			continue
		found += 1
		var par: Node = m.get_parent()
		print("T %s/%s span=%.1f %s" % [par.name if par else "?", m.name, span, _mat(m)])
	print("T big=%d" % found)
	print("T done")
