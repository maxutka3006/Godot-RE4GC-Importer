extends SceneTree
## The close views show thin black triangles sweeping across the whole room, so some placed mesh is
## far bigger than its geometry should be. This lists the placed meshes by bounding box diagonal,
## with their triangle count and the average luminance of their albedo, so the stretched ones can be
## named instead of guessed.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const DAS := "res://../re4data/St1/r100.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var rows: Array = []
	_walk(res["root"], rows)
	rows.sort_custom(func(a, b): return float(a["diag"]) > float(b["diag"]))
	print("MESHES total=%d" % rows.size())
	for r in rows.slice(0, 14):
		print("M %-6s diag=%7.1f size=(%.1f,%.1f,%.1f) tris=%5d lum=%.3f" % [
				String(r["name"]), float(r["diag"]), r["size"].x, r["size"].y, r["size"].z,
				int(r["tris"]), float(r["lum"])])
	quit()


func _walk(n: Node, rows: Array) -> void:
	if n is MeshInstance3D and n.mesh != null:
		var mi: MeshInstance3D = n
		var aabb: AABB = mi.mesh.get_aabb()
		var tris := 0
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_INDEX] != null:
				@warning_ignore("integer_division")
				tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var lum := 1.0
		var tex: Texture2D = null
		if mi.mesh.get_surface_count() > 0:
			var mat = mi.mesh.surface_get_material(0)
			if mat is BaseMaterial3D:
				tex = (mat as BaseMaterial3D).albedo_texture
		if tex != null:
			var img: Image = tex.get_image()
			if img != null:
				var acc := 0.0
				var cnt := 0
				@warning_ignore("integer_division")
				for yy in range(0, img.get_height(), maxi(1, img.get_height() / 6)):
					@warning_ignore("integer_division")
					for xx in range(0, img.get_width(), maxi(1, img.get_width() / 6)):
						var c := img.get_pixel(xx, yy)
						acc += 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
						cnt += 1
				lum = acc / float(maxi(1, cnt))
		rows.append({"name": mi.name, "diag": aabb.size.length(), "size": aabb.size,
				"tris": tris, "lum": lum})
	for c in n.get_children():
		_walk(c, rows)
