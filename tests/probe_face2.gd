extends SceneTree
## Every surface of Leon in r100s03 with the alpha its material cuts at. The brow and the hair cards
## are the surfaces whose texture carries a soft alpha gradient; a scissor at ref + 1/255 keeps all
## of it and the edge draws hard.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": false})
	if not res.get("ok", false):
		print("G fail %s" % String(res.get("error", "")))
		quit()
		return
	var root: Node = res.get("root", null)
	if root == null:
		print("G no root")
		quit()
		return
	var seen := {}
	_walk(root, seen, "")
	print("G done")
	quit()


func _walk(n: Node, seen: Dictionary, chain: String) -> void:
	var here := chain + "/" + n.name
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var mesh := mi.mesh
		if mesh != null:
			for si in mesh.get_surface_count():
				var m := mi.get_surface_override_material(si)
				if m == null:
					m = mesh.surface_get_material(si)
				if not (m is BaseMaterial3D):
					continue
				var bm := m as BaseMaterial3D
				var tex: Texture2D = bm.albedo_texture
				if tex == null:
					print("G %s s%d no-tex mode=%d" % [here, si, bm.transparency])
					continue
				var key: int = tex.get_instance_id()
				var hist: String = String(seen.get(key, ""))
				if hist == "":
					hist = _hist(tex.get_image())
					seen[key] = hist
				var sz := tex.get_size()
				print("G %s s%d %dx%d mode=%d thr=%.4f %s" % [here, si, int(sz.x), int(sz.y),
						bm.transparency, bm.alpha_scissor_threshold, hist])
	for c in n.get_children():
		_walk(c, seen, here)


func _hist(img: Image) -> String:
	if img == null:
		return "none"
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var b := [0, 0, 0, 0, 0, 0]
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var a: float = img.get_pixel(x, y).a
			n += 1
			if a <= 0.002:
				b[0] += 1
			elif a <= 0.02:
				b[1] += 1
			elif a <= 0.25:
				b[2] += 1
			elif a <= 0.75:
				b[3] += 1
			elif a < 0.998:
				b[4] += 1
			else:
				b[5] += 1
	if b[0] + b[5] == n:
		return "BINARY n=%d" % n
	return "soft 0/0.02/0.25/0.75/0.99/1=%s n=%d" % [str(b), n]
