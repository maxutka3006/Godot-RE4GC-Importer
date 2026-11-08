extends SceneTree
## The alpha of the albedo is what tells material_invisible (a = 0) apart from material_shadow
## (a = 1, black tint): both print the same RGB, which is why the cap looked like it did nothing.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"block_area": 1, "textures": true,
			"room_works": true, "dedupe_overlap": 0.6})
	if not res.get("ok", false):
		print("D build failed: %s" % str(res.get("error")))
		quit()
		return
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame
	await process_frame
	var n := 0
	var gone := 0
	var shade := 0
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
		var span: float = maxf(bb.size.x, bb.size.z)
		if span < 35.0:
			continue
		n += 1
		var alb := Color(1, 1, 1, 1)
		var dd := -1
		var blend := -1
		var nm := ""
		var m: Material = mi.get_active_material(0)
		if m is StandardMaterial3D:
			var sm := m as StandardMaterial3D
			alb = sm.albedo_color
			dd = int(sm.depth_draw_mode)
			blend = int(sm.transparency)
			nm = sm.resource_name
		if alb.a < 0.01:
			gone += 1
		elif alb.a > 0.0 and alb.r + alb.g + alb.b < 0.05:
			shade += 1
		print("D %-10s span=%5.1f alb=(%.2f,%.2f,%.2f,%.2f) blend=%d dd=%d nm=%s" % [
				mi.name, span, alb.r, alb.g, alb.b, alb.a, blend, dd, nm])
	print("D big=%d invisible=%d black_opaque=%d" % [n, gone, shade])
	print("D done")
	quit()
