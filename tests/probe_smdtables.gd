extends SceneTree
## The room SMD and the common SMD each carry their own TPL and BIN offset tables. Only entry 0 of
## each table was checked so far, and the room's entry 0 is the dummy palette; this walks every
## entry of both tables in both blocks, so a real palette behind TplId > 0 cannot be missed.

const TP = preload("res://re4/TplTexture.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DAS := "res://../re4data/St1/r100.das"


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	for e in c.get("entries", []):
		if String(e["tag"]) != "SMD":
			continue
		var data: PackedByteArray = e["data"]
		var smd: Dictionary = SL.parse_csmd(data)
		var tpl_tbl: int = int(smd.get("tpl_table", 0))
		var bin_tbl: int = int(smd.get("bin_table", 0))
		var ids: Dictionary = {}
		for w in smd.get("works", []):
			ids["b%d" % int(w.get("bin_id", -1))] = true
			ids["t%d" % int(w.get("tpl_id", -1))] = true
		print("SMD #%d size=%d nModel=%d tpl_table=%x bin_table=%x ids=%s" % [int(e["index"]), data.size(),
				int(smd.get("n_model", 0)), tpl_tbl, bin_tbl, str(ids.keys())])
		for i in 24:
			if tpl_tbl <= 0 or tpl_tbl + (i + 1) * 4 > data.size():
				break
			var ofs: int = P.be_u32(data, tpl_tbl + i * 4)
			var base: int = tpl_tbl + ofs
			if ofs < 4 or base + 12 > data.size():
				print("  TPL %d ofs=%x OUT" % [i, ofs])
				break
			var ver: int = P.be_u32(data, base)
			if ver != 0x0020AF30:
				print("  TPL %d ofs=%x ver=%08x STOP" % [i, ofs, ver])
				break
			var tpl: Dictionary = TP.parse(data.slice(base, data.size()))
			var texs: Array = tpl.get("textures", [])
			var f: Dictionary = {}
			var blk := 0
			for tx in texs:
				var k := String(tx.get("fmt_name", "?"))
				f[k] = int(f.get(k, 0)) + 1
				var img: Image = TP.to_image(tx)
				if img != null:
					@warning_ignore("integer_division")
					var col := img.get_pixel(img.get_width() / 2, img.get_height() / 2)
					if 0.2126 * col.r + 0.7152 * col.g + 0.0722 * col.b < 0.10:
						blk += 1
			print("  TPL %d ofs=%x base=%x texs=%d dark=%d %s" % [i, ofs, base, texs.size(), blk,
					str(f)])
		for i in 8:
			if bin_tbl <= 0 or bin_tbl + (i + 1) * 4 > data.size():
				break
			var ofs2: int = P.be_u32(data, bin_tbl + i * 4)
			var b2: int = bin_tbl + ofs2
			var head := ""
			if b2 + 8 <= data.size():
				head = "%02x %02x %02x %02x %02x %02x %02x %02x" % [data[b2], data[b2 + 1], data[b2 + 2],
						data[b2 + 3], data[b2 + 4], data[b2 + 5], data[b2 + 6], data[b2 + 7]]
			print("  BIN %d ofs=%x base=%x head=%s" % [i, ofs2, b2, head])
	quit()
