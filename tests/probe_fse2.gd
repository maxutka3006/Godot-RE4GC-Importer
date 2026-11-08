extends SceneTree
## FSE laid out from its own bytes rather than from the PS2 struct: 0x1C + 81 * 0x84 is exact, so the
## records are there, but every field we read from FLR_AT_DATA lands a few bytes off. Print one record
## as 4-byte words in both readings and let the numbers pick the layout.
const P = preload("res://re4/RE4BinaryParser.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"

func _initialize() -> void:
	var c: Dictionary = P.open_container(PATH)
	print("F ok=%s entries=%d" % [c.get("ok", false), (c.get("entries", []) as Array).size()])
	for e in c.get("entries", []):
		if str(e.get("tag", "")) != "FSE":
			continue
		var b: PackedByteArray = e["data"]
		print("F bytes=%d offset=%s" % [b.size(), str(e.get("offset", -1))])
		print("F hdr=%s" % b.slice(0, 0x1C).hex_encode())
		for k in range(0, 2):
			var o: int = 0x1C + k * 0x84
			print("F rec%d=%s" % [k, b.slice(o, o + 0x84).hex_encode()])
			for j in range(0, 0x84, 4):
				var f: float = _f32(b, o + j)
				var s: int = _s32(b, o + j)
				print("F   +%02x  f=%12.3f  s=%11d  b=%s" % [j, f, s, b.slice(o + j, o + j + 4).hex_encode()])
		break
	quit(0)

static func _f32(d: PackedByteArray, o: int) -> float:
	return d.decode_float(o) if false else _be32(d, o)

static func _be32(d: PackedByteArray, o: int) -> float:
	var v: int = (int(d[o]) << 24) | (int(d[o + 1]) << 16) | (int(d[o + 2]) << 8) | int(d[o + 3])
	return float(v) if (v & 0x80000000) == 0 else float(v - 0x100000000)

static func _s32(d: PackedByteArray, o: int) -> int:
	var v: int = (int(d[o]) << 24) | (int(d[o + 1]) << 16) | (int(d[o + 2]) << 8) | int(d[o + 3])
	return v if (v & 0x80000000) == 0 else v - 0x100000000
