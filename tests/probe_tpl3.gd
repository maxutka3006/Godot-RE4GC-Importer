extends SceneTree
## The per-block texture table points at 0x6ea0 in r100_00.dat and the magic is there, yet the
## palette comes out empty: this prints the bytes around it and whatever TplTexture says.

const SL = preload("res://re4/StageLoader.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const TP = preload("res://re4/TplTexture.gd")

const DAS := "res://../re4data/St1/r100.das"


func _dump(d: PackedByteArray, off: int, n: int) -> void:
	var _line := ""
	for r in range(0, n, 16):
		var hexs := ""
		var asc := ""
		for i in range(16):
			var b: int = d[off + r + i]
			hexs += "%02x " % b
			asc += " " if b < 32 or b > 126 else char(b)
		print("  %06x  %s %s" % [off + r, hexs, asc])


func _body(path: String) -> PackedByteArray:
	var data: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var body: Dictionary = P.parse_container(data, path.get_file())
	if body.get("ok", false):
		for it in body["entries"]:
			if it["tag"] == "SMD":
				return it["data"]
	return data


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var b: Dictionary = st["blocks"][0]
	var bdata: PackedByteArray = _body(str(b["path"]))
	var tpl_table: int = int(b["smd"]["tpl_table"])
	print("tpl_table=%x size=%d" % [tpl_table, bdata.size()])
	_dump(bdata, tpl_table, 64)
	var ofs: int = tpl_table + int(P.be_u32(bdata, tpl_table))
	print("entry0 at %x" % ofs)
	_dump(bdata, ofs - 16, 96)
	var slice: PackedByteArray = bdata.slice(ofs, bdata.size())
	var r: Dictionary = TP.parse(slice)
	print("TP.parse ok=%s error=%s" % [r.get("ok"), r.get("error", "")])
	if r.get("ok", false):
		print("textures=%d" % (r.get("textures", []) as Array).size())
	quit()
