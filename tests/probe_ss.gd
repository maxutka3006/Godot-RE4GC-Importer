extends SceneTree
## ss is the Sscrn set: item icons, map/chapter screens, weapon models. This counts what the
## loader can actually pull out of it, and then asks the question that matters — the room TPL
## slots that decode to flat black, and whether ss holds a texture of the same size.

const P := preload("res://re4/RE4BinaryParser.gd")
const TP := preload("res://re4/TplTexture.gd")
const EXP := preload("res://re4/Re4Export.gd")

const ROOT := "/home/user/workspace/re4data/ss/ss"
const OUT := "/home/user/workspace/frames/ss_tex"


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var by_size := {}
	for d in ["Cmn", "Eng", "Item"]:
		var images := 0
		var tpls := 0
		var files := 0
		var da := DirAccess.open(ROOT + "/" + d)
		for f in da.get_files():
			var path: String = ROOT + "/" + str(d) + "/" + str(f)
			var r: Dictionary = EXP.export_tpls(path, OUT + "/" + d)
			images += int(r.get("images", 0))
			tpls += int(r.get("tpls", 0))
			if int(r.get("images", 0)) > 0:
				files += 1
			for sz in _sizes_of(path):
				by_size[sz] = int(by_size.get(sz, 0)) + 1
		print("S %s files_with_textures=%d tpl=%d images=%d" % [d, files, tpls, images])
	# room side: which slots of r120 and r100 are flat black
	for room in ["r120", "r100"]:
		var path: String = "/home/user/workspace/re4data/St1/%s.das" % str(room)
		var c: Dictionary = P.open_container(path)
		var ents: Array = c.get("entries", [])
		var total := 0
		var black := {}
		for e in ents:
			if str(e.get("tag", "")) != "TPL":
				continue
			var t: Dictionary = TP.parse(e["data"])
			if not bool(t.get("ok", false)):
				continue
			for tex in t["textures"]:
				total += 1
				var mean := _luma(tex)
				if mean < 0.02:
					var sz := "%dx%d" % [int(tex["width"]), int(tex["height"])]
					black[sz] = int(black.get(sz, 0)) + 1
		print("S %s tpl_entries=%d" % [room, total])
		print("S %s black_slots=%s" % [room, str(black)])
		for sz in black.keys():
			var hit := int(by_size.get(sz, 0))
			print("S %s needs %s x%d — ss has %d" % [room, sz, int(black[sz]), hit])
	print("S done")
	quit()


func _sizes_of(path: String) -> Array:
	var out := []
	var d: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if d.is_empty():
		return out
	var pos := 0
	while pos + 12 <= d.size():
		if TP.be32(d, pos) != 0x0020AF30:
			pos += 4
			continue
		var t: Dictionary = TP.parse(d.slice(pos))
		if not bool(t.get("ok", false)):
			pos += 4
			continue
		for tex in t["textures"]:
			out.append("%dx%d" % [int(tex["width"]), int(tex["height"])])
		pos += 4
	return out


func _luma(tex: Dictionary) -> float:
	var img: Image = TP.to_image(tex)
	if img == null:
		return 1.0
	var sum := 0.0
	var n := 0
	for y in range(0, img.get_height(), 8):
		for x in range(0, img.get_width(), 8):
			var c := img.get_pixel(x, y)
			sum += (c.r + c.g + c.b) / 3.0
			n += 1
	return sum / maxf(1.0, float(n))
