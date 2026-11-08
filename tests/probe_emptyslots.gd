extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")

func hex(b: PackedByteArray, from: int, n: int) -> String:
	var s := ""
	for i in range(from, mini(from + n, b.size())):
		s += "%02x" % b[i]
	return s

func _initialize() -> void:
	var path := "/home/user/workspace/re4data/St1/r101.das"
	if not FileAccess.file_exists(path):
		path = "/home/user/workspace/uploads/r101.das"
	var c: Dictionary = P.open_container(path)
	for e in c.get("entries", []):
		if str(e.get("tag", "")) != "SMD":
			continue
		var data: PackedByteArray = e.get("data", PackedByteArray())
		var smd: Dictionary = SL.parse_csmd(data)
		if not smd.get("ok", false):
			continue
		var tbl: int = int(smd["tpl_table"])
		var begin: int = tbl + P.be_u32(data, tbl)
		var pal: Array = TP.palette_textures(data.slice(begin, data.size()))
		var empty: Array = []
		for i in range(pal.size()):
			if pal[i] == null:
				empty.append(i)
		print("S smd=%d pal=%d empty=%d ids=%s" % [int(e.index), pal.size(), empty.size(), str(empty)])
		for i in empty:
			var ofs: int = SL.tpl_offset(data, smd, i)
			var abs0: int = begin + ofs
			var ver := 0
			var nd := -1
			if abs0 >= 0 and abs0 + 12 <= data.size():
				ver = P.be_u32(data, abs0)
				nd = P.be_u32(data, abs0 + 4)
			print("S id=%d ofs=%d abs=%d ver=%d nd=%d head=%s" % [i, ofs, abs0, ver, nd, hex(data, abs0, 16)])
	quit()
