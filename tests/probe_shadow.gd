extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	root.add_child(res["root"])
	_walk(res["root"])

func _walk(n: Node) -> void:
	if n is MeshInstance3D:
		var nm := String(n.name)
		if nm in ["w020", "w036", "w089", "w004", "w001"]:
			var mm: Mesh = (n as MeshInstance3D).mesh
			for i in mm.get_surface_count():
				var m := mm.surface_get_material(i) as StandardMaterial3D
				var t: Texture2D = m.albedo_texture if m != null else null
				var samp := "none"
				var fb := false
				if t != null:
					if t is ImageTexture:
						var im: Image = (t as ImageTexture).get_image()
						if im != null:
							@warning_ignore("integer_division")
							var c: Color = im.get_pixel(im.get_width() / 2, im.get_height() / 2)
							samp = "(%.3f,%.3f,%.3f,%.3f) %dx%d" % [c.r, c.g, c.b, c.a, im.get_width(), im.get_height()]
					fb = MB.flat_black(t)
				print("S %s surf=%d tex=%s transp=%d flat=%s col=(%.2f,%.2f,%.2f,%.2f)" % [nm, i, samp, int(m.transparency) if m != null else -1, str(fb),
					m.albedo_color.r if m != null else -1.0, m.albedo_color.g if m != null else -1.0,
					m.albedo_color.b if m != null else -1.0, m.albedo_color.a if m != null else -1.0])
	for c in n.get_children():
		_walk(c)
	print("DONE")
