extends SceneTree
## Is w000 a skybox imported too small? A skybox would be the largest thing in the room and would
## carry a texture; this lists the biggest meshes with their node scale, so a dropped or ignored
## cSmdWork Scale field shows up as a work sitting at 1.0 while its data says more.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": true})
	var root: Node3D = res.root
	get_root().add_child(root)
	var rows: Array = []
	_collect(root, rows)
	rows.sort_custom(func(a, b): return float(a["vol"]) > float(b["vol"]))
	print("X nodes=%d" % rows.size())
	for i in mini(6, rows.size()):
		var r: Dictionary = rows[i]
		var s: Vector3 = r["s"]
		var sc: Vector3 = r["sc"]
		print("X %s size=(%.1f, %.1f, %.1f) scale=(%.2f, %.2f, %.2f) vol=%.0f" % [r["n"], s.x, s.y, s.z, sc.x, sc.y, sc.z, float(r["vol"])])
	var scaled := 0
	for r in rows:
		if not (r["sc"] as Vector3).is_equal_approx(Vector3.ONE):
			scaled += 1
	print("X scaled=%d of %d" % [scaled, rows.size()])
	for i in mini(4, rows.size()):
		var r: Dictionary = rows[i]
		var mi := r["mi"] as MeshInstance3D
		var m: Material = mi.get_surface_override_material(0)
		if m == null:
			m = mi.mesh.surface_get_material(0)
		if m is BaseMaterial3D:
			var bm := m as BaseMaterial3D
			var tp := ""
			if bm.albedo_texture != null:
				tp = bm.albedo_texture.resource_path
			print("X mat %s alb=(%.2f, %.2f, %.2f) trans=%d tex=%s" % [r["n"], bm.albedo_color.r, bm.albedo_color.g, bm.albedo_color.b, bm.transparency, tp])
		else:
			print("X mat %s none" % r["n"])
	quit()


func _collect(n: Node, rows: Array) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			var a: AABB = mi.mesh.get_aabb()
			var s: Vector3 = a.size * mi.scale.abs()
			rows.append({"n": String(n.name), "s": s, "sc": mi.scale, "vol": s.x * s.y * s.z, "mi": mi})
	for c in n.get_children():
		_collect(c, rows)
