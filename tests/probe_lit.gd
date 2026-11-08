extends SceneTree
## Lists the chunks of r100.das and dumps every LIT chunk: how many cut environments it holds and
## the focus fields of each (cLightEnv FocusZ/FocusFlag/FocusLevel/FocusMode/TuneOn).

const P = preload("res://re4/RE4BinaryParser.gd")
const FLT = preload("res://re4/Re4Filter.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"


static func be32(d: PackedByteArray, o: int) -> int:
	return (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3]


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	if not c.get("ok", false):
		print("L FAIL ", c)
		quit()
		return
	var ents: Array = c.get("entries", [])
	print("L entries=%d" % ents.size())
	if ents.size() > 0:
		print("L keys=%s" % str((ents[0] as Dictionary).keys()))
	var nlit := 0
	for it in ents:
		var d: Dictionary = it
		print("ENT tag=%s size=%d name=%s" % [str(d.get("tag", "")), int(d.get("size", 0)), str(d.get("name", ""))])
		if str(d.get("tag", "")) == "LIT":
			nlit += 1
	print("L lit_chunks=%d" % nlit)
	for it in ents:
		var d2: Dictionary = it
		if str(d2.get("tag", "")) != "LIT":
			continue
		var data: PackedByteArray = d2["data"]
		var n: int = (data[0] << 8) | data[1]
		print("LIT name=%s bytes=%d cuts=%d" % [str(d2.get("name", "")), data.size(), n])
		for i in n:
			var off: int = be32(data, 4 + i * 4)
			if off <= 0 or off + 0x38 > data.size():
				print("  cut %d off=%d OUT" % [i, off])
				continue
			var z: int = be32(data, off + 0x28)
			if z >= 0x80000000:
				z -= 0x100000000
			var m: float = FLT.screen_z_to_metres(z)
			print("  cut %d off=%d z=%d m=%.2f lvl=%d mode=%d flag=%d tuneon=%d" % [i, off, z, m,
					int(data[off + 0x2D]), int(data[off + 0x2E]), int(data[off + 0x2C]), int(data[off + 0x30])])
	quit()
