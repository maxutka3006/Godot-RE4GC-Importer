extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")

func bef(b: PackedByteArray, o: int) -> float:
	var t := PackedByteArray([b[o + 3], b[o + 2], b[o + 1], b[o]])
	return t.decode_float(0)

func _initialize() -> void:
	var d: Dictionary = P.open_container("/home/user/workspace/re4data/St1/r100.das")
	for it in d.get("entries", []):
		var tag := str(it.get("tag", ""))
		var b: PackedByteArray = it["data"]
		if tag == "ETS":
			var n: int = (b[0] << 8) | b[1]
			for k in n:
				var o := 0x10 + k * 0x28
				if o + 0x28 > b.size(): break
				var id: int = (b[o] << 8) | b[o + 1]
				var no: int = (b[o + 2] << 8) | b[o + 3]
				print("ETS r%d id=%d no=%d rotY=%.3f pos=(%.1f,%.1f,%.1f)mm sc=%.2f" % [k, id, no,
					bef(b, o + 0x14), bef(b, o + 0x1C), bef(b, o + 0x20), bef(b, o + 0x24), bef(b, o + 0x04)])
		if tag == "EMI":
			var n2: int = (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3]
			for k2 in n2:
				var o2 := 8 + k2 * 0x40
				print("EMI e%d type=%d pos=(%.1f,%.1f,%.1f)" % [k2, b[o2], bef(b, o2 + 4), bef(b, o2 + 8), bef(b, o2 + 12)])
	print("DONE")
	quit()
