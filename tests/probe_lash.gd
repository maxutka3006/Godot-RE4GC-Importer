extends SceneTree
## Every mesh of Leon's model, not just head/face/hair: the lash cards were never in that list.
## For each surface: texture size, whether it carries alpha, the material mode and threshold, and the
## alpha histogram that tells a cut-out from a soft gradient.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "res://../re4data_stub.evd"
const EVD_REAL := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD_REAL, {"face_morphs": true})
	var rn: Node3D = res["root"]
	var keep: Node3D = null
	for c in rn.get_children():
		if String(c.name).begins_with("pl0000"):
			keep = c
	if keep == null:
		print("L no pl0000")
		quit()
		return
	var nodes := keep.find_children("*", "MeshInstance3D", true, false)
	print("L meshes=%d" % nodes.size())
	for n in nodes:
		var mi := n as MeshInstance3D
		print("L node=%s surfaces=%d vis=%s" % [String(mi.name), mi.mesh.get_surface_count(),
				str(mi.visible)])
		for si in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(si)
			if m == null:
				m = mi.mesh.surface_get_material(si)
			if not (m is BaseMaterial3D):
				continue
			var bm := m as BaseMaterial3D
			var tx: Texture2D = bm.albedo_texture
			if tx == null or tx.get_image() == null:
				print("L   s%d no texture" % si)
				continue
			var img: Image = tx.get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			var has_a := img.detect_alpha() != Image.ALPHA_NONE
			var hist := [0, 0, 0, 0]
			for y in range(0, img.get_height(), 2):
				for x in range(0, img.get_width(), 2):
					var a := img.get_pixel(x, y).a
					if a <= 0.002:
						hist[0] += 1
					elif a < 0.25:
						hist[1] += 1
					elif a < 0.99:
						hist[2] += 1
					else:
						hist[3] += 1
			# a brow or lash card is dark paint with a soft edge: report the colour too
			var lum := 0.0
			var cnt := 0
			for y in range(0, img.get_height(), 4):
				for x in range(0, img.get_width(), 4):
					var c := img.get_pixel(x, y)
					if c.a > 0.5:
						lum += (c.r + c.g + c.b) / 3.0
						cnt += 1
			if cnt > 0:
				lum /= float(cnt)
			print("L   s%d tex=%dx%d has_a=%s mode=%d thr=%.4f cull=%d hist=%s lum=%.2f" % [si,
					img.get_width(), img.get_height(), str(has_a), bm.transparency,
					bm.alpha_scissor_threshold, bm.cull_mode, str(hist), lum])
	print("L done")
	quit()
