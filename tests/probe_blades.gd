extends SceneTree
## Groups the area-0 meshes by triangle count and picks out the thin, very long ones ("blades"),
## printing their size, albedo, texture and transparency so the black sheets can be named.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const START := Vector3(-99.685, 1.2, -1.343)


func _initialize() -> void:
	await _run()


func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out


func _tris(m: Mesh) -> int:
	var t := 0
	for s in m.get_surface_count():
		var arr: Array = m.surface_get_arrays(s)
		if arr[0] != null:
			@warning_ignore("integer_division")
			t += int((arr[0] as PackedVector3Array).size() / 3)
	return t


func _mat_line(mi: MeshInstance3D) -> String:
	var mat := mi.mesh.surface_get_material(0) as StandardMaterial3D
	if mat == null:
		return "alb=- tex=- tr=- sh=- cull=-"
	var tex := "-"
	var im: Image = null
	if mat.albedo_texture != null:
		im = mat.albedo_texture.get_image()
	if im != null:
		tex = "%dx%d" % [im.get_width(), im.get_height()]
	return "alb=%s tex=%s tr=%d sh=%d cull=%d" % [
		str(mat.albedo_color), tex, int(mat.transparency), int(mat.shading_mode), int(mat.cull_mode)]


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area_pos": START, "dedupe_overlap": -1})
	var root: Node3D = r["root"]
	get_root().add_child(root)
	await process_frame

	var rows: Array = []
	for mi in _meshes(root):
		if mi.mesh == null:
			continue
		var aabb: AABB = mi.global_transform * mi.mesh.get_aabb()
		rows.append({"name": str(mi.name), "tris": _tris(mi.mesh), "aabb": aabb, "mi": mi})

	print("Z meshes=%d" % rows.size())

	# groups by triangle count, largest groups first
	var groups := {}
	for row in rows:
		var t: int = int(row["tris"])
		if not groups.has(t):
			groups[t] = []
		groups[t].append(row)
	var keys: Array = groups.keys()
	keys.sort_custom(func(a, b): return (groups[a] as Array).size() > (groups[b] as Array).size())
	var shown := 0
	for t in keys:
		var list: Array = groups[t]
		if list.size() < 3 or shown >= 14:
			continue
		var a: AABB = list[0]["aabb"]
		print("Z tris=%d n=%d size=(%.1f,%.1f,%.1f) %s first=%s" % [
			t, list.size(), a.size.x, a.size.y, a.size.z, _mat_line(list[0]["mi"]), str(list[0]["name"])])
		shown += 1

	# thin and long: one axis under a metre, another over twenty
	print("Z blades:")
	var blades := 0
	for row in rows:
		var s: Vector3 = (row["aabb"] as AABB).size
		var dims := [s.x, s.y, s.z]
		dims.sort()
		if float(dims[0]) < 1.0 and float(dims[2]) > 20.0:
			var a: AABB = row["aabb"]
			print("Z blade %s c=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f) tris=%d %s" % [
				str(row["name"]), a.get_center().x, a.get_center().y, a.get_center().z,
				a.size.x, a.size.y, a.size.z, int(row["tris"]), _mat_line(row["mi"])])
			blades += 1
	print("Z blades=%d" % blades)
	print("Z done")
	quit()
