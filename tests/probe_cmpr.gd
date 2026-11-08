extends SceneTree
## Four CMPR textures decode to solid black and every tree in r100 uses them. This dumps the raw
## bytes of one such texture: an all-zero body means the data offset is wrong, a non-zero body
## means the block decoder itself is wrong.

const TP = preload("res://re4/TplTexture.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DAS := "res://../re4data/St1/r100.das"


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	for e in c.get("entries", []):
		if String(e["tag"]) != "SMD" or int(e["index"]) != 5:
			continue
		var data: PackedByteArray = e["data"]
		var smd: Dictionary = SL.parse_csmd(data)
		var tbl: int = int(smd["tpl_table"])
		var ofs: int = P.be_u32(data, tbl)
		var tpl: Dictionary = TP.parse(data.slice(tbl + ofs, data.size()))
		for tx in tpl["textures"]:
			if String(tx["fmt_name"]) != "CMPR":
				continue
			var body: PackedByteArray = tx["data"]
			var nz := 0
			for b in body:
				if b != 0:
					nz += 1
					break
			var head := ""
			for k in mini(16, body.size()):
				head += "%02x" % body[k]
			print("C #%d %dx%d bytes=%d nonzero=%s head=%s" % [int(tx["index"]), int(tx["width"]),
					int(tx["height"]), body.size(), str(nz > 0), head])
			# the first 4x4 block: two RGB565 colours and the index bytes
			if body.size() >= 8:
				var c0: int = TP.be16(body, 0)
				var c1: int = TP.be16(body, 2)
				print("  blk0 c0=%04x c1=%04x idx=%02x %02x %02x %02x" % [c0, c1,
						body[4], body[5], body[6], body[7]])
		break
	quit()
