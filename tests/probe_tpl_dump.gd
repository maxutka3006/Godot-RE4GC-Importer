extends SceneTree
## Dumps every texture of the room palette with its GX format and mean luminance, so the black
## ones (the trees and props) can be traced to a format the decoder gets wrong. Reads the .das
## container directly instead of borrowing the stage builder, to keep the path obvious.

const TP = preload("res://re4/TplTexture.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DAS := "res://../re4data/St1/r100.das"


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	print("CONT ok=%s entries=%d" % [c.get("ok", false), (c.get("entries", []) as Array).size()])
	var best: PackedByteArray = PackedByteArray()
	var best_n := 0
	for e in c.get("entries", []):
		if String(e["tag"]) != "SMD":
			continue
		var data: PackedByteArray = e["data"]
		var smd: Dictionary = SL.parse_csmd(data)
		if not smd.get("ok", false):
			continue
		var tbl: int = int(smd["tpl_table"])
		if tbl <= 0 or tbl + 4 > data.size():
			continue
		var begin: int = tbl + P.be_u32(data, tbl)
		if begin < 0 or begin + 12 > data.size():
			continue
		var cand: PackedByteArray = data.slice(begin, data.size())
		var t: Dictionary = TP.parse(cand)
		var n: int = int(t.get("count", 0))
		if n > best_n:
			best_n = n
			best = cand
			print("SMD #%d tpl_table=%x begin=%x count=%d" % [int(e["index"]), tbl, begin, n])
	var tpl: Dictionary = TP.parse(best)
	print("TPL count=%d ok=%s err=%s" % [int(tpl.get("count", 0)), tpl.get("ok", false), String(tpl.get("error", ""))])
	var i := 0
	var black := 0
	var by_fmt := {}
	for tx in tpl.get("textures", []):
		var img: Image = TP.to_image(tx)
		var lum := 0.0
		var w: int = 1
		var h: int = 1
		if img != null:
			w = img.get_width()
			h = img.get_height()
			var n := 0
			@warning_ignore("integer_division")
			for yy in range(0, h, maxi(1, h / 8)):
				@warning_ignore("integer_division")
				for xx in range(0, w, maxi(1, w / 8)):
					var col := img.get_pixel(xx, yy)
					lum += 0.2126 * col.r + 0.7152 * col.g + 0.0722 * col.b
					n += 1
			lum /= maxf(1.0, float(n))
		var fname: String = String(tx.get("fmt_name", "?"))
		if lum < 0.10:
			black += 1
			by_fmt[fname] = int(by_fmt.get(fname, 0)) + 1
			if black <= 10:
				print("B #%d %s %dx%d clut=%s pal=%d lum=%.3f" % [i, fname, w, h,
						str(tx.get("clut", false)), int(tx.get("pal_count", 0)), lum])
		i += 1
	print("BLACK %d of %d formats=%s" % [black, i, str(by_fmt)])
	quit()
