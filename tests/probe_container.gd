extends SceneTree
## The r100 container carries six TPL entries and one TEX entry besides the two SMD blocks. This
## dumps every non-SMD entry with its size and head, and parses each TPL entry, so the palettes
## that the room's own SMD table does not hold can be read from them.

const TP = preload("res://re4/TplTexture.gd")
const P = preload("res://re4/RE4BinaryParser.gd")

const DAS := "res://../re4data/St1/r100.das"


func _hex(d: PackedByteArray, ofs: int, n: int) -> String:
	var parts: Array = []
	for i in n:
		if ofs + i >= d.size():
			break
		parts.append("%02x" % d[ofs + i])
	return " ".join(parts)


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	for e in c.get("entries", []):
		var tag := String(e["tag"])
		var data: PackedByteArray = e["data"]
		if tag == "SMD" or tag == "BIN" or tag == "FCV":
			continue
		print("ENTRY %-4s #%d size=%d head=%s" % [tag, int(e["index"]), data.size(),
				_hex(data, 0, 32)])
		if tag != "TPL":
			continue
		var tpl: Dictionary = TP.parse(data)
		print("  parse ok=%s err=%s" % [tpl.get("ok", false), String(tpl.get("error", ""))])
		var texs: Array = tpl.get("textures", [])
		print("  textures=%d" % texs.size())
		var f: Dictionary = {}
		var clut := 0
		for tx in texs:
			var k := String(tx.get("fmt_name", "?"))
			f[k] = int(f.get(k, 0)) + 1
			if bool(tx.get("clut", false)):
				clut += 1
		print("  FMTS %s clut=%d" % [str(f), clut])
		for i in texs.size():
			var tx: Dictionary = texs[i]
			print("   t%-2d %-5s %dx%d clut=%s ofs=%d size=%d" % [i, String(tx.get("fmt_name", "?")),
					int(tx.get("width", 0)), int(tx.get("height", 0)), str(tx.get("clut", false)),
					int(tx.get("data_ofs", -1)), int(tx.get("data_size", 0))])
	quit()
