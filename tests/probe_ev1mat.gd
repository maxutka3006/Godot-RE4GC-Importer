extends SceneTree
## ev0001 is the head the event actually shows; `head` and `face` are hidden by the substitution.
## Its second surface is a 64x64 image that came out entirely black - either an alpha mask that
## must be baked in, or a texture nobody reads. This prints what each surface ends up with.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_run()


func _run() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	var rn: Node3D = res["root"]
	var keep: Node3D = null
	for c in rn.get_children():
		if String(c.name).begins_with("pl0000"):
			keep = c
	for n in keep.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nm := String(mi.name)
		if nm != "ev0001":
			continue
		print("E %s surfaces=%d" % [nm, mi.mesh.get_surface_count()])
		for si in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(si)
			if m == null:
				m = mi.mesh.surface_get_material(si)
			if not (m is BaseMaterial3D):
				print("E   s%d not BaseMaterial3D" % si)
				continue
			var bm := m as BaseMaterial3D
			var tx: Texture2D = bm.albedo_texture
			var w := 0
			var h := 0
			var has_a := false
			var hist := [0, 0, 0, 0]
			if tx != null and tx.get_image() != null:
				var img: Image = tx.get_image()
				w = img.get_width()
				h = img.get_height()
				if img.is_compressed():
					img.decompress()
				img.convert(Image.FORMAT_RGBA8)
				has_a = img.detect_alpha() != Image.ALPHA_NONE
				for y in range(0, img.get_height(), 4):
					for x in range(0, img.get_width(), 4):
						var a := img.get_pixel(x, y).a
						if a <= 0.002:
							hist[0] += 1
						elif a < 0.25:
							hist[1] += 1
						elif a < 0.99:
							hist[2] += 1
						else:
							hist[3] += 1
			print("E   s%d tex=%dx%d has_a=%s mode=%d thr=%.4f cull=%d hist=%s blend=%s" % [
					si, w, h, str(has_a), bm.transparency, bm.alpha_scissor_threshold,
					bm.cull_mode, str(hist), str(bm.albedo_color.a < 0.99)])
	quit()
