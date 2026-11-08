extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")

func be16(b: PackedByteArray, o: int) -> int:
	return (b[o] << 8) | b[o + 1]

func be32(b: PackedByteArray, o: int) -> int:
	return (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3]

func _initialize() -> void:
	var d: Dictionary = P.open_container("/home/user/workspace/re4data/St1/r100.das")
	for it in d.get("entries", []):
		var tag := str(it.get("tag", ""))
		var b: PackedByteArray = it["data"]
		if tag == "SAT":
			var ver := int(b[0])
			print("SAT size=%d ver=0x%02x" % [b.size(), ver])
			if (ver & 0x80) != 0:
				var n := 0
				var o := 4
				while o + 4 <= b.size():
					var ofs := be32(b, o)
					if ofs == 0 or ofs >= b.size():
						break
					n += 1
					o += 4
				print("SAT header files=%d" % n)
				for k in n:
					var f := be32(b, 4 + k * 4)
					print("SAT f%d ver=0x%02x vtx=%d nrm=%d edge=%d poly=%d floor=%d slope=%d wall=%d block=%d" % [k, int(b[f]), be16(b, f + 2), be16(b, f + 4), be16(b, f + 6), be16(b, f + 0x0A), be16(b, f + 0x0C), be16(b, f + 0x0E), be16(b, f + 0x10), be16(b, f + 0x12)])
			else:
				print("SAT file vtx=%d poly=%d block=%d" % [be16(b, 2), be16(b, 0x0A), be16(b, 0x12)])
		elif tag == "SAR":
			var n := be32(b, 0)
			print("SAR size=%d num=%d" % [b.size(), n])
			for i in mini(n, 6):
				var o := 0x10 + i * 0xD8
				if o + 0x3A > b.size():
					break
				print("SAR r%d pl=0x%02x em=0x%02x sub=0x%02x power=%d" % [i, int(b[o + 2]), int(b[o + 3]), int(b[o + 0x39]), int(b[o + 0x38]) - 256 if int(b[o + 0x38]) > 127 else int(b[o + 0x38])])
		elif tag == "CNS":
			var n := be32(b, 0)
			print("CNS size=%d num=%d" % [b.size(), n])
			var wo := 4 + ((n >> 5) + 1) * 4
			var vals := []
			for i in mini(n, 8):
				if wo + i * 4 + 4 <= b.size():
					vals.append(be32(b, wo + i * 4))
			print("CNS first values=%s" % str(vals))
	print("DONE")
	quit()
