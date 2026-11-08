extends SceneTree
## Which node actually draws the dark sheets, and what material it carries once sat_ground_tex
## is set explicitly.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _walk(n: Node, depth: int) -> void:
	var mi := n as MeshInstance3D
	if mi != null:
		var mat: Material = mi.get_surface_override_material(0)
		var name_m: String = "<none>"
		var tex_s: String = "<none>"
		var col := Color(0, 0, 0, 1)
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			name_m = sm.resource_name
			col = sm.albedo_color
			if sm.albedo_texture != null:
				tex_s = "%s %dx%d" % [sm.albedo_texture.resource_name, sm.albedo_texture.get_width(), sm.albedo_texture.get_height()]
		print("M mesh %s node=%s mat=%s tex=%s col=(%.2f,%.2f,%.2f) surf=%d" % [str(mi.name), str(n.get_parent().name), name_m, tex_s, col.r, col.g, col.b, mi.mesh.get_surface_count()])
	for c in n.get_children():
		_walk(c, depth + 1)


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": true, "room_works": true,
		"sat_ground": true, "sat_ground_slopes": true, "sat_ground_tex": 31, "sat_ground_tile": 4.0})
	if not res.get("ok", false):
		print("M build failed")
		quit()
		return
	var root: Node3D = res["root"]
	for n in root.get_children():
		print("M group %s children=%d" % [str(n.name), n.get_child_count()])
	for n in root.get_children():
		if str(n.name).to_lower().contains("ground"):
			print("M GROUND GROUP %s" % str(n.name))
			_walk(n, 0)
	print("M stats meshes=%d" % int(res["stats"].get("meshes", 0)))
	quit()
