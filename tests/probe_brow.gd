extends SceneTree
## Parts of Leon's models and the alpha of every texture the header points at. The question is
## whether a brow is a binary cut-out or a soft veil: a scissor at ref + 1/255 keeps every texel
## above 0.004, so a soft brow edge draws solid and the brow reads heavier than in the game.

const P := preload("res://re4/RE4BinaryParser.gd")
const MB := preload("res://re4/MeshBuilder.gd")
const TP := preload("res://re4/TplTexture.gd")

const DRS := "/home/user/workspace/re4data/em/pl00.drs"


func _initialize() -> void:
	_go()


func _go() -> void:
	var c: Dictionary = P.open_container(DRS)
	if not bool(c.get("ok", false)):
		print("B open failed %s" % String(c.get("error", "")))
		quit()
		return
	var ents: Array = c.get("entries", [])
	var bins := {}
	var tpls := {}
	for e in ents:
		var ed: Dictionary = e
		var tag := String(ed.get("tag", ""))
		var idx := int(ed.get("index", 0))
		if tag == "BIN":
			bins[idx] = ed.get("data", PackedByteArray())
		elif tag == "TPL":
			tpls[idx] = ed.get("data", PackedByteArray())
	print("B entries=%d bins=%s tpls=%s" % [ents.size(), str(bins.keys()), str(tpls.keys())])
	for bi in bins.keys():
		var d: PackedByteArray = bins[bi]
		var mesh: Dictionary = MB.parse(d)
		var parts: Array = mesh.get("parts", [])
		print("B bin=%d bytes=%d ok=%s parts=%d" % [bi, d.size(), str(mesh.get("ok", false)), parts.size()])
		# textures come from the tpl with the same entry index
		var texs: Array = []
		if tpls.has(bi + 1):
			var t: Dictionary = TP.parse(tpls[bi + 1])
			for tx in t.get("textures", []):
				texs.append(tx)
		print("B bin=%d slots=%d" % [bi, texs.size()])
		for i in parts.size():
			var p: Dictionary = parts[i]
			var flags := int(p.get("flags", 0))
			var tid := int(p.get("tex_id", -1))
			var atex := int(p.get("alpha_tex", -1))
			var ref := int(p.get("alpha_ref", 0))
			if not (flags & 0x04) and atex < 0 and ref == 0:
				continue
			var line := "B s%d flags=0x%02x tex=%d atex=%d ref=%d stex=%d npoly=%d" % [
					i, flags, tid, atex, ref, int(p.get("spec_tex", -1)), int(p.get("n_poly", 0))]
			if tid >= 0 and tid < texs.size():
				var t0: Dictionary = texs[tid]
				line += " texsz=%dx%d %s" % [int(t0.width), int(t0.height), String(t0.fmt_name)]
			if atex >= 0 and atex < texs.size():
				var tm: Dictionary = texs[atex]
				line += " atesz=%dx%d %s" % [int(tm.width), int(tm.height), String(tm.fmt_name)]
				line += " hist=%s" % _hist(TP.to_image(tm))
			print(line)
	quit()


## Alpha buckets: fully clear, faint, soft, solid. A cut-out is all 0 and 255.
func _hist(img: Image) -> String:
	if img == null:
		return "none"
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var has_a := img.detect_alpha() != Image.ALPHA_NONE
	var b := [0, 0, 0, 0, 0, 0]
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var a: float = c.a if has_a else (0.299 * c.r + 0.587 * c.g + 0.114 * c.b)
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
	return "alpha=%s 0/0.02/0.25/0.75/0.99/1=%s n=%d" % [str(has_a), str(b), n]
