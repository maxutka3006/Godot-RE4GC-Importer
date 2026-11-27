extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"
const OUT = "/home/user/workspace/frames/r101tex/"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	if not st.get("ok", false):
		print("DONE load fail ", st.get("error", ""))
		quit()
		return
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": false})
	var root: Node3D = res.root
	var seen := {}
	var idx := 0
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
				var mat: Material = m.surface_get_material(si)
				if not (mat is StandardMaterial3D):
					continue
				var tx: Texture2D = (mat as StandardMaterial3D).albedo_texture
				if tx == null:
					continue
				var img: Image = tx.get_image()
				if img == null:
					continue
				var key := "%dx%d:%d" % [img.get_width(), img.get_height(), img.get_data().size()]
				# cheap content hash so two same-size textures stay apart
				var h := 0
				var d: PackedByteArray = img.get_data()
				@warning_ignore("integer_division")
				var step: int = max(1, d.size() / 512)
				var i := 0
				while i < d.size():
					h = (h * 31 + int(d[i])) & 0x7FFFFFFF
					i += step
				key += ":" + str(h)
				if seen.has(key):
					continue
				seen[key] = true
				img.save_png(OUT + "t%03d.png" % idx)
				@warning_ignore("integer_division")
				var c := img.get_pixel(img.get_width() / 2, img.get_height() / 2)
				print("T %03d %dx%d first=%s mid=(%.2f,%.2f,%.2f)" % [idx, img.get_width(), img.get_height(), mi.name, c.r, c.g, c.b])
				idx += 1
				if idx >= 120:
					break
	print("SUM unique=", idx)
	print("DONE")
	quit()
