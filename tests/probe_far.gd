extends SceneTree
## r101 works whose mesh is large or stands far from the room centre: the candidates for the
## distant scenery the game shows and the import does not.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": false})
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame
	var rows: Array = []
	var total := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		var m: Mesh = mi.mesh
		if m == null or m.get_surface_count() == 0:
			continue
		total += 1
		var a: AABB = m.get_aabb()
		var xf: Transform3D = mi.global_transform
		var c: Vector3 = xf * a.get_center()
		var s: Vector3 = a.size
		var d: float = Vector2(c.x, c.z).length()
		if d <= 40.0 and maxf(s.x, maxf(s.y, s.z)) <= 30.0:
			continue
		var mat: Material = m.surface_get_material(0)
		var alb := Color(-1, -1, -1, -1)
		var tex := "-"
		if mat is BaseMaterial3D:
			alb = (mat as BaseMaterial3D).albedo_color
			if (mat as BaseMaterial3D).albedo_texture != null:
				tex = (mat as BaseMaterial3D).albedo_texture.resource_path
		rows.append([d, mi.name, s, alb, tex])
	rows.sort_custom(func(p, q): return p[0] > q[0])
	print("F meshes=%d candidates=%d" % [total, rows.size()])
	for r in rows:
		var s: Vector3 = r[2]
		var alb: Color = r[3]
		print("F %s dist=%.1f size=(%.1f, %.1f, %.1f) alb=(%.2f, %.2f, %.2f) tex=%s" % [r[1], r[0], s.x, s.y, s.z, alb.r, alb.g, alb.b, r[4]])
	quit()
