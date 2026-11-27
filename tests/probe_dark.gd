extends SceneTree
## Finds what actually paints black: for every surface it measures the mean colour of the
## albedo texture and the mean of the vertex colours, so a black sheet can be blamed on the
## texture, on the vertex colour or on the lighting instead of a guess.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const START := Vector3(-99.685, 1.2, -1.343)

var tex_cache := {}


func _initialize() -> void:
	await _run()


func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out


## [mean of the rgb channels of the image, mean of its alpha]
func _tex_stats(t: Texture2D) -> Array:
	var id: int = t.get_instance_id()
	if tex_cache.has(id):
		return tex_cache[id]
	var res := [1.0, 1.0]
	var im: Image = t.get_image()
	if im != null:
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		var d: PackedByteArray = im.get_data()
		var px: int = im.get_width() * im.get_height()
		if px > 0 and d.size() >= px * 4:
			@warning_ignore("integer_division")
			var step: int = maxi(1, px / 4096)
			var sr := 0
			var sg := 0
			var sb := 0
			var sa := 0
			var n := 0
			var p := 0
			var i := 0
			while i < px:
				p = i * 4
				sr += d[p]
				sg += d[p + 1]
				sb += d[p + 2]
				sa += d[p + 3]
				n += 1
				i += step
			if n > 0:
				res = [float(sr + sg + sb) / (3.0 * 255.0 * float(n)), float(sa) / (255.0 * float(n))]
	tex_cache[id] = res
	return res


func _tris(m: Mesh) -> int:
	var t := 0
	for s in m.get_surface_count():
		var arr: Array = m.surface_get_arrays(s)
		if arr[0] != null:
			@warning_ignore("integer_division")
			t += int((arr[0] as PackedVector3Array).size() / 3)
	return t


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
		var tmean := 1.0
		var amean := 1.0
		var has_tex := false
		var vmean := 1.0
		var vmin := 1.0
		var has_col := false
		var mat := mi.mesh.surface_get_material(0) as StandardMaterial3D
		if mat != null and mat.albedo_texture != null:
			var st := _tex_stats(mat.albedo_texture)
			tmean = float(st[0])
			amean = float(st[1])
			has_tex = true
		var arr: Array = mi.mesh.surface_get_arrays(0)
		if arr.size() > Mesh.ARRAY_COLOR and arr[Mesh.ARRAY_COLOR] != null:
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			if cols.size() > 0:
				var s := 0.0
				var lo := 1.0
				@warning_ignore("integer_division")
				var step: int = maxi(1, cols.size() / 256)
				var n := 0
				var i := 0
				while i < cols.size():
					var l: float = (cols[i].r + cols[i].g + cols[i].b) / 3.0
					s += l
					lo = minf(lo, l)
					n += 1
					i += step
				if n > 0:
					vmean = s / float(n)
					vmin = lo
					has_col = true
		rows.append({"name": str(mi.name), "tris": _tris(mi.mesh), "aabb": aabb, "tex": tmean,
				"alpha": amean, "has_tex": has_tex, "vcol": vmean, "vmin": vmin, "has_col": has_col})

	print("D meshes=%d tex_cache=%d" % [rows.size(), tex_cache.size()])

	var black_tex: Array = []
	var black_col: Array = []
	var no_tex: Array = []
	for row in rows:
		if not bool(row["has_tex"]):
			no_tex.append(row)
		elif float(row["tex"]) < 0.10:
			black_tex.append(row)
		if bool(row["has_col"]) and float(row["vcol"]) < 0.20:
			black_col.append(row)

	print("D no_tex=%d black_tex=%d dark_vcol=%d" % [no_tex.size(), black_tex.size(), black_col.size()])

	black_tex.sort_custom(func(a, b): return (a["aabb"] as AABB).size.length() > (b["aabb"] as AABB).size.length())
	print("D black textures:")
	for i in mini(black_tex.size(), 14):
		var row: Dictionary = black_tex[i]
		var a: AABB = row["aabb"]
		print("D T %s tris=%d c=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f) tex=%.3f a=%.2f" % [
			str(row["name"]), int(row["tris"]), a.get_center().x, a.get_center().y, a.get_center().z,
			a.size.x, a.size.y, a.size.z, float(row["tex"]), float(row["alpha"])])

	black_col.sort_custom(func(a, b): return (a["aabb"] as AABB).size.length() > (b["aabb"] as AABB).size.length())
	print("D dark vertex colours:")
	for i in mini(black_col.size(), 14):
		var row: Dictionary = black_col[i]
		var a: AABB = row["aabb"]
		print("D C %s tris=%d c=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f) vcol=%.3f vmin=%.3f tex=%.3f" % [
			str(row["name"]), int(row["tris"]), a.get_center().x, a.get_center().y, a.get_center().z,
			a.size.x, a.size.y, a.size.z, float(row["vcol"]), float(row["vmin"]), float(row["tex"])])

	no_tex.sort_custom(func(a, b): return (a["aabb"] as AABB).size.length() > (b["aabb"] as AABB).size.length())
	print("D untextured:")
	for i in mini(no_tex.size(), 20):
		var row: Dictionary = no_tex[i]
		var a: AABB = row["aabb"]
		var mat := (row["mi"] as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
		var alb := "-"
		var shading := -1
		if mat != null:
			alb = str(mat.albedo_color)
			shading = int(mat.shading_mode)
		print("D U %s tris=%d c=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f) alb=%s sh=%d vcol=%s" % [
			str(row["name"]), int(row["tris"]), a.get_center().x, a.get_center().y, a.get_center().z,
			a.size.x, a.size.y, a.size.z, alb, shading,
			("%.3f" % float(row["vcol"])) if bool(row["has_col"]) else "none"])

	print("D done")
	quit()
