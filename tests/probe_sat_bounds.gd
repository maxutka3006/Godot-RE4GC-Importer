extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")

func u16(b: PackedByteArray, o: int) -> int:
	return (b[o] << 8) | b[o + 1]

func u32(b: PackedByteArray, o: int) -> int:
	return (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3]

func f32(b: PackedByteArray, o: int) -> float:
	var t := PackedByteArray()
	t.resize(4)
	t[0] = b[o + 3]
	t[1] = b[o + 2]
	t[2] = b[o + 1]
	t[3] = b[o]
	return t.decode_float(0)

func _initialize() -> void:
	var d: Dictionary = P.open_container("/home/user/workspace/re4data/St1/r100.das")
	for it in d.get("entries", []):
		if str(it.get("tag", "")) != "SAT":
			continue
		var b: PackedByteArray = it["data"]
		print("SAT size=", b.size(), " ver=0x", "%02x" % int(b[0]))
		var starts: Array = []
		if (int(b[0]) & 0x80) != 0:
			for k in 8:
				var o: int = u32(b, 4 + k * 4)
				print("  ofs[", k, "]=", o)
				if o == 0 or o + 0x14 > b.size():
					break
				starts.append(o)
		else:
			starts.append(0)
		for bs in starts:
			var base: int = int(bs)
			var nv := u16(b, base + 2)
			var nn := u16(b, base + 4)
			var ne := u16(b, base + 6)
			var np := u16(b, base + 0x0A)
			print("  file@", base, " vtx=", nv, " nrm=", nn, " edge=", ne, " poly=", np)
			var pv: int = base + 0x14
			var lo := Vector3(1e9, 1e9, 1e9)
			var hi := Vector3(-1e9, -1e9, -1e9)
			for i in mini(nv, 400):
				var o: int = pv + i * 12
				var v := Vector3(f32(b, o), f32(b, o + 4), f32(b, o + 8))
				lo = Vector3(minf(lo.x, v.x), minf(lo.y, v.y), minf(lo.z, v.z))
				hi = Vector3(maxf(hi.x, v.x), maxf(hi.y, v.y), maxf(hi.z, v.z))
			print("  v0=", f32(b, pv), ",", f32(b, pv + 4), ",", f32(b, pv + 8))
			print("  bounds(", mini(nv, 400), ") lo=", lo, " hi=", hi)
	quit()
