extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	if not st.get("ok", false):
		print("G load fail ", st.get("error", ""))
		quit()
		return
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": false})
	var root: Node3D = res.root
	var n := 0
	for blk in root.get_children():
		if not (blk is Node3D):
			continue
		for mi in blk.get_children():
			if not (mi is MeshInstance3D):
				continue
			var m: Mesh = mi.mesh
			if m == null:
				continue
			for si in m.get_surface_count():
				var aabb: AABB = m.get_aabb()
				# ground: thin in Y and wide in XZ
				if aabb.size.y > 4.0 or aabb.size.x * aabb.size.z < 60.0:
					continue
				var mat: Material = m.surface_get_material(si)
				var _tid := -1
				var tsz := ""
				var mean := ""
				if mat is StandardMaterial3D:
					var sm := mat as StandardMaterial3D
					var tx: Texture2D = sm.albedo_texture
					if tx != null:
						var img: Image = tx.get_image()
						if img != null:
							tsz = "%dx%d" % [img.get_width(), img.get_height()]
							var r := 0.0
							var g := 0.0
							var b := 0.0
							var cnt := 0
							@warning_ignore("integer_division")
							for yy in range(0, img.get_height(), max(1, img.get_height() / 8)):
								@warning_ignore("integer_division")
								for xx in range(0, img.get_width(), max(1, img.get_width() / 8)):
									var c := img.get_pixel(xx, yy)
									r += c.r
									g += c.g
									b += c.b
									cnt += 1
							if cnt > 0:
								mean = "(%.2f,%.2f,%.2f)" % [r / cnt, g / cnt, b / cnt]
					else:
						tsz = "none"
					mean += " " + str(sm.albedo_color)
				print("G %s s%d size=(%.1f,%.1f,%.1f) tex=%s mean=%s" % [mi.name, si, aabb.size.x, aabb.size.y, aabb.size.z, tsz, mean])
				n += 1
				if n > 24:
					break
		if n > 24:
			break
	print("DONE ", n)
	quit()
