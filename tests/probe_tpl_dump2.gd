extends SceneTree
## Lists the container entries and, for each SMD, the TPL table it declares, so the palette slice
## can be taken from the right entry and its texture formats read.

const TP = preload("res://re4/TplTexture.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DAS := "res://../re4data/St1/r100.das"


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	var tags := {}
	for e in c.get("entries", []):
		var t := String(e["tag"])
		tags[t] = int(tags.get(t, 0)) + 1
	print("TAGS %s" % str(tags))
	for e in c.get("entries", []):
		if String(e["tag"]) != "SMD":
			continue
		var data: PackedByteArray = e["data"]
		var smd: Dictionary = SL.parse_csmd(data)
		print("SMDE #%d size=%d ok=%s tpl_table=%x" % [int(e["index"]), data.size(),
				str(smd.get("ok", false)), int(smd.get("tpl_table", 0))])
		var tbl: int = int(smd.get("tpl_table", 0))
		if tbl <= 0 or tbl + 8 > data.size():
			continue
		var ofs: int = P.be_u32(data, tbl)
		print("  table[0]=%x base=%x first16=%s" % [ofs, tbl + ofs,
				str(data.slice(tbl + ofs, mini(tbl + ofs + 16, data.size())))])
		var tpl: Dictionary = TP.parse(data.slice(tbl + ofs, data.size()))
		print("  parse ok=%s count=%d err=%s" % [tpl.get("ok", false), int(tpl.get("count", 0)),
				String(tpl.get("error", ""))])
		if (tpl.get("textures", []) as Array).size() > 0:
			var n := 0
			var black := 0
			for tx in tpl["textures"]:
				var img: Image = TP.to_image(tx)
				var lum := 0.0
				if img != null:
					var w: int = img.get_width()
					var h: int = img.get_height()
					var k := 0
					@warning_ignore("integer_division")
					for yy in range(0, h, maxi(1, h / 8)):
						@warning_ignore("integer_division")
						for xx in range(0, w, maxi(1, w / 8)):
							var col := img.get_pixel(xx, yy)
							lum += 0.2126 * col.r + 0.7152 * col.g + 0.0722 * col.b
							k += 1
					lum /= maxf(1.0, float(k))
				var fname := String(tx.get("fmt_name", "?"))
				if lum < 0.10:
					black += 1
					print("  B #%d %s %dx%d clut=%s lum=%.3f" % [n, fname,
							img.get_width() if img != null else 0, img.get_height() if img != null else 0,
							str(tx.get("clut", false)), lum])
				n += 1
			print("  BLACK %d of %d" % [black, n])
			var f: Dictionary = {}
			for tx in tpl["textures"]:
				var k2 := String(tx.get("fmt_name", "?"))
				f[k2] = int(f.get(k2, 0)) + 1
			print("  FMTS %s" % str(f))
			var cl := 0
			for tx in tpl["textures"]:
				if bool(tx.get("clut", false)):
					cl += 1
			print("  CLUT %d" % cl)
	quit()
