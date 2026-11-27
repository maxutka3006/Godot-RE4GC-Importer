extends SceneTree
## Every surface of Leon's head, face and hair with the material it ends up with, and for the ones
## whose texture carries alpha, the histogram that decides whether a scissor is right: a brow painted
## into an opaque skin cannot be cut, a lash card with a soft gradient can.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	var rn: Node3D = res["root"]
	var keep: Node3D = null
	for c in rn.get_children():
		if String(c.name).begins_with("pl0000"):
			keep = c
	if keep == null:
		print("F no pl0000")
		quit()
		return
	for n in keep.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nm := String(mi.name)
		if nm != "head" and nm != "face" and nm != "hair":
			continue
		print("F %s surfaces=%d" % [nm, mi.mesh.get_surface_count()])
		for si in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(si)
			if m == null:
				m = mi.mesh.surface_get_material(si)
			if not (m is BaseMaterial3D):
				print("F   s%d material=%s" % [si, m.get_class() if m else "null"])
				continue
			var bm := m as BaseMaterial3D
			var tx: Texture2D = bm.albedo_texture
			var w := 0
			var h := 0
			var has_a := false
			var hist := [0, 0, 0, 0, 0]
			if tx != null and tx.get_image() != null:
				var img: Image = tx.get_image()
				w = img.get_width()
				h = img.get_height()
				if img.is_compressed():
					img.decompress()
				img.convert(Image.FORMAT_RGBA8)
				has_a = img.detect_alpha() != Image.ALPHA_NONE
				var bins := [0, 0, 0, 0]
				for y in range(0, img.get_height(), 2):
					for x in range(0, img.get_width(), 2):
						var a := img.get_pixel(x, y).a
						if a <= 0.002:
							bins[0] += 1
						elif a < 0.25:
							bins[1] += 1
						elif a < 0.99:
							bins[2] += 1
						else:
							bins[3] += 1
				hist = bins
			print("F   s%d tex=%dx%d has_a=%s mode=%d thr=%.4f cull=%d hist=%s" % [si, w, h,
					str(has_a), bm.transparency, bm.alpha_scissor_threshold,
					bm.cull_mode, str(hist)])
	print("F done")
	quit()
