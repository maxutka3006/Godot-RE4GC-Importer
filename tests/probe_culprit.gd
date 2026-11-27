extends SceneTree
## Are the meshes that paint the black patches black because of their texture or their vertex
## colours? Prints both means for the meshes the id map named.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const WANT := ["w015", "w020", "w021", "w025", "w029", "w046"]


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"block_area": 1, "textures": true,
		"sat_ground": true, "sat_ground_slopes": true, "sat_ground_tile": 8,
		"room_works": true, "dedupe_overlap": 0.6})
	if not res.get("ok", false):
		print("C build failed: %s" % str(res.get("error")))
		return
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame
	await process_frame
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not WANT.has(mi.name):
			continue
		var m: Material = mi.material_override
		if m == null and mi.mesh.get_surface_count() > 0:
			m = mi.mesh.surface_get_material(0)
		var sm := m as StandardMaterial3D
		var tinfo := "no_tex"
		var tmean := -1.0
		if sm != null and sm.albedo_texture != null:
			var im: Image = sm.albedo_texture.get_image()
			if im != null:
				im = im.duplicate()
				im.convert(Image.FORMAT_RGBA8)
				@warning_ignore("integer_division")
				var sx: int = maxi(1, im.get_width() / 24)
				@warning_ignore("integer_division")
				var sy: int = maxi(1, im.get_height() / 24)
				var tot := 0.0
				var n := 0
				for y in range(0, im.get_height(), sy):
					for x in range(0, im.get_width(), sx):
						var p: Color = im.get_pixel(x, y)
						tot += (p.r + p.g + p.b) / 3.0
						n += 1
				tmean = tot / float(maxi(1, n))
				tinfo = "%dx%d" % [im.get_width(), im.get_height()]
		var cm := -1.0
		var arr: Array = mi.mesh.surface_get_arrays(0)
		if arr.size() > Mesh.ARRAY_COLOR and arr[Mesh.ARRAY_COLOR] != null:
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var t2 := 0.0
			for cc in cols:
				t2 += (cc.r + cc.g + cc.b) / 3.0
			cm = t2 / float(maxi(1, cols.size()))
		var alb: String = "none"
		var tr := -1
		if sm != null:
			alb = "(%.2f,%.2f,%.2f,%.2f)" % [sm.albedo_color.r, sm.albedo_color.g,
					sm.albedo_color.b, sm.albedo_color.a]
			tr = sm.transparency
		print("C %s/%s tex=%s texmean=%.3f colmean=%.3f alb=%s tr=%d" % [
				mi.get_parent().name, mi.name, tinfo, tmean, cm, alb, tr])
	print("C done")
	quit()
