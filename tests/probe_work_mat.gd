extends SceneTree
## What makes w059 / w022 / w013 render black: for each surface of those works, the material class,
## its albedo colour, whether the vertex colours are used as albedo, and what the albedo texture
## actually holds (size and mean luminance).
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const WANT := ["w059", "w022", "w013", "w030"]


func _initialize() -> void:
	var stage: Dictionary = SL.load_stage(ROOM, {})
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": false,
			"script_models": false, "lights": false, "fog": false, "etc": false, "collision": false,
			"block": -1})
	if not rr.get("ok", false):
		print("K build fail %s" % str(rr.get("error", "")))
		quit()
		return
	var room: Node3D = rr["root"]
	var all: Array = room.find_children("*", "MeshInstance3D", true, false)
	for mi in all:
		var m3: MeshInstance3D = mi
		if not WANT.has(String(m3.name)):
			continue
		print("K work=%s surfs=%d" % [m3.name, m3.mesh.get_surface_count()])
		for s in m3.mesh.get_surface_count():
			var mat: Material = m3.get_active_material(s)
			var line := "K   surf=%d mat=%s" % [s, (mat.get_class() if mat else "none")]
			if mat is BaseMaterial3D:
				var bm: BaseMaterial3D = mat
				var arr: Array = m3.mesh.surface_get_arrays(s)
				var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
				var vmin := 1.0
				var vmax := 0.0
				for c in cols:
					var l: float = (c.r + c.g + c.b) / 3.0
					vmin = minf(vmin, l)
					vmax = maxf(vmax, l)
				var tex: Texture2D = bm.albedo_texture
				var tinfo := "tex=none"
				if tex != null:
					var img: Image = tex.get_image()
					if img != null:
						var mean := 0.0
						var n := 0
						var w: int = img.get_width()
						var h: int = img.get_height()
						@warning_ignore("integer_division")
						for yy in range(0, h, maxi(1, h / 8)):
							@warning_ignore("integer_division")
							for xx in range(0, w, maxi(1, w / 8)):
								var p: Color = img.get_pixel(xx, yy)
								mean += (p.r + p.g + p.b) / 3.0
								n += 1
						mean = mean / float(maxi(n, 1))
						tinfo = "tex=%dx%d mean=%.3f" % [w, h, mean]
				line += " albedo=%s vcol=%s cols=%.2f..%.2f %s cull=%d alpha=%d shade=%d" % [
						str(bm.albedo_color), str(bm.vertex_color_use_as_albedo), vmin, vmax,
						tinfo, bm.cull_mode, bm.transparency, bm.shading_mode]
			print(line)
	print("K done")
	quit()
