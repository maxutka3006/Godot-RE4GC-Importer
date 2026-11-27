extends SceneTree
## The room builds and is readable from inside (houses, fences, a stream), but a lot of it renders
## black. This finds out which of the three inputs is black: a missing albedo texture, a decoded
## texture that is itself dark, or the vertex colours that GX multiplies the albedo by.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const DAS := "res://../re4data/St1/r100.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var info := {"surf": 0, "nulltex": 0, "darktex": 0, "darkvcol": 0, "novcol": 0,
			"bright": 0, "ids": {}, "samples": []}
	_walk(res["root"], info)
	print("TEXSURF surf=%d nulltex=%d darktex=%d darkvcol=%d novcol=%d bright=%d" % [
			info.surf, info.nulltex, info.darktex, info.darkvcol, info.novcol, info.bright])
	var ids: Array = info.ids.keys()
	ids.sort()
	print("DARKTEX ids=%s" % str(ids))
	for s in info.samples.slice(0, 6):
		print("S %s" % String(s))
	quit()


func _walk(n: Node, info: Dictionary) -> void:
	if n is MeshInstance3D and n.mesh != null:
		var mi: MeshInstance3D = n
		for s in mi.mesh.get_surface_count():
			info.surf += 1
			var mat = mi.mesh.surface_get_material(s)
			if mat == null:
				mat = mi.get_surface_override_material(s)
			var tex: Texture2D = null
			if mat is BaseMaterial3D:
				tex = (mat as BaseMaterial3D).albedo_texture
			if tex == null:
				info.nulltex += 1
			else:
				var img: Image = tex.get_image()
				if img != null:
					var lum := 0.0
					var w: int = img.get_width()
					var h: int = img.get_height()
					@warning_ignore("integer_division")
					for yy in range(0, h, maxi(1, h / 8)):
						@warning_ignore("integer_division")
						for xx in range(0, w, maxi(1, w / 8)):
							var c := img.get_pixel(xx, yy)
							lum += 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
					lum /= 64.0
					if lum < 0.10:
						info.darktex += 1
						if info.samples.size() < 6:
							info.samples.append("%s s%d tex %dx%d lum=%.3f" % [String(n.name), s, w, h, lum])
					else:
						info.bright += 1
			var arr: Array = mi.mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_COLOR] != null and (arr[Mesh.ARRAY_COLOR] as PackedColorArray).size() > 0:
				var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
				var cs := 0.0
				for c in cols:
					cs += 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
				cs /= float(cols.size())
				if cs < 0.05:
					info.darkvcol += 1
			else:
				info.novcol += 1
	for c in n.get_children():
		_walk(c, info)
