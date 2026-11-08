extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var d: Dictionary = P.open_container("/home/user/workspace/re4data/St1/r100.das")
	for it in d.get("entries", []):
		var tag := str(it.get("tag", ""))
		var b: PackedByteArray = it["data"]
		if tag == "ETM":
			var n: int = (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3]
			print("EM num=%d size=%d" % [n, b.size()])
			var o := 0x20
			for k in n:
				if o + 0x40 > b.size(): break
				var nm := ""
				for c in 0x20:
					var ch: int = b[o + c]
					if ch == 0: break
					nm += char(ch)
				var ex := ""
				for c2 in 0x10:
					ex += "%02x" % b[o + 0x20 + c2]
				print("EM f%d %s %s" % [k, nm, ex])
				o += 0x40
		if tag == "ETS":
			var n2: int = (b[0] << 8) | b[1]
			print("ETS n=%d" % n2)
			for k2 in n2:
				var o2 := 0x10 + k2 * 0x28
				if o2 + 0x28 > b.size(): break
				var id: int = (b[o2] << 8) | b[o2 + 1]
				var no: int = (b[o2 + 2] << 8) | b[o2 + 3]
				print("ETS r%d id=%d no=%d pos=(%.1f,%.1f,%.1f) rotY=%.3f" % [k2, id, no,
					b.decode_float(o2 + 0x1C), b.decode_float(o2 + 0x20), b.decode_float(o2 + 0x24),
					b.decode_float(o2 + 0x14)])
	print("DONE")
	quit()
