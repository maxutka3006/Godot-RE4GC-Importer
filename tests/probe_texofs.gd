extends SceneTree
## Every texture of the common palette is checked against the end of its SMD block: a data offset
## that runs past the block means the file is cut, not that the texture is black.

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
		if int(smd.get("n_model", 0)) < 18:
			continue
		var tbl: int = int(smd.get("tpl_table", 0))
		var base: int = tbl + P.be_u32(data, tbl)
		var tpl: Dictionary = TP.parse(data.slice(base, data.size()))
		print("BLOCK size=%d palbase=%x keys=%s" % [data.size(), base,
				str((tpl.get("textures", []) as Array).size())])
		var i := 0
		for tx in tpl.get("textures", []):
			var keys: Array = (tx as Dictionary).keys()
			var ofs := -1
			for k in ["data_ofs", "ofs", "data_offset", "data"]:
				if (tx as Dictionary).has(k):
					ofs = int((tx as Dictionary)[k])
					break
			var sz := 0
			for k in ["data_size", "size", "byte_size"]:
				if (tx as Dictionary).has(k):
					sz = int((tx as Dictionary)[k])
					break
			var abs_ofs: int = base + ofs if ofs >= 0 else -1
			var end: int = abs_ofs + sz if abs_ofs >= 0 else -1
			var state := "?"
			if abs_ofs < 0:
				state = "no-ofs"
			elif end > data.size():
				state = "PAST-END by %d" % (end - data.size())
			else:
				state = "in"
			var head := ""
			if abs_ofs >= 0 and abs_ofs + 8 <= data.size():
				head = "%02x %02x %02x %02x %02x %02x %02x %02x" % [data[abs_ofs], data[abs_ofs + 1],
						data[abs_ofs + 2], data[abs_ofs + 3], data[abs_ofs + 4], data[abs_ofs + 5],
						data[abs_ofs + 6], data[abs_ofs + 7]]
			print("T%-2d %-5s %dx%d ofs=%x abs=%x size=%d %s head=%s" % [i, String(tx.get("fmt_name", "?")),
					int(tx.get("width", 0)), int(tx.get("height", 0)), ofs, abs_ofs, sz, state, head])
			if i == 0:
				print("  TEXKEYS %s" % str(keys))
			i += 1
		break
	quit()
