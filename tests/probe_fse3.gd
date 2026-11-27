extends SceneTree
## FSE record laid out from its own bytes: 8 header bytes, three floats, then four corners as (x, z)
## in millimetres. Measured over all 81 records: the area each quad covers and where they all sit.
const P = preload("res://re4/RE4BinaryParser.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"

func _initialize() -> void:
	var c: Dictionary = P.open_container(PATH)
	var total := 0.0
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	var floors: Array = []
	var sizes: Array = []
	var skipped := 0
	for e in c.get("entries", []):
		if str(e.get("tag", "")) != "FSE":
			continue
		var b: PackedByteArray = e["data"]
		for k in range(81):
			var o: int = 0x1C + k * 0x84
			if o + 0x38 > b.size():
				break
			var fl: float = _be(b, o + 0x0C)
			var _hgt: float = _be(b, o + 0x10)
			var pts: Array = []
			var ok := true
			for j in range(4):
				var x: float = _be(b, o + 0x18 + j * 8)
				var z: float = _be(b, o + 0x20 + j * 8)
				if absf(x) > 200000.0 or absf(z) > 200000.0:
					ok = false
					break
				pts.append(Vector2(x, z))
				lo = Vector2(minf(lo.x, x), minf(lo.y, z))
				hi = Vector2(maxf(hi.x, x), maxf(hi.y, z))
			if not ok:
				skipped += 1
				continue
			var a := 0.0
			for j in range(4):
				var p: Vector2 = pts[j]
				var q: Vector2 = pts[(j + 1) % 4]
				a += p.x * q.y - q.x * p.y
			a = absf(a) * 0.5
			total += a
			sizes.append(snappedf(a / 1e6, 0.01))
			floors.append(snappedf(fl / 1000.0, 0.01))
		break
	sizes.sort()
	floors.sort()
	print("F quads=%d skipped=%d" % [sizes.size(), skipped])
	print("F bbox x=%.1f..%.1f m  z=%.1f..%.1f m" % [lo.x / 1000.0, hi.x / 1000.0, lo.y / 1000.0, hi.y / 1000.0])
	@warning_ignore("integer_division")
	print("F total area=%.1f m2  median=%.2f m2  max=%.2f m2  min=%.3f m2" % [total / 1e6, sizes[sizes.size() / 2], sizes[sizes.size() - 1], sizes[0]])
	@warning_ignore("integer_division")
	print("F floor m: min=%.2f max=%.2f median=%.2f" % [floors[0], floors[floors.size() - 1], floors[floors.size() / 2]])
	quit(0)

static func _be(d: PackedByteArray, o: int) -> float:
	var v: int = (int(d[o]) << 24) | (int(d[o + 1]) << 16) | (int(d[o + 2]) << 8) | int(d[o + 3])
	var f: float = float(v & 0x7FFFFFFF)
	f = f * pow(2.0, float((v >> 23) & 0xFF) - 150.0) if (v >> 23) & 0xFF != 0 else 0.0
	return -f if (v & 0x80000000) != 0 else f
