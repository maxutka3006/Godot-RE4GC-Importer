extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

static func be16(d: PackedByteArray, o: int) -> int:
	return (d[o] << 8) | d[o + 1]

static func be32(d: PackedByteArray, o: int) -> int:
	return (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3]

static func _fbe(d: PackedByteArray, o: int) -> float:
	var b := PackedByteArray([d[o + 3], d[o + 2], d[o + 1], d[o]])
	return b.decode_float(0)

func _initialize() -> void:
	var das: Dictionary = P.open_container(DAS)
	var lit: PackedByteArray = PackedByteArray()
	for it in das.get("entries", []):
		if str(it.get("tag", "")) == "LIT" and int(it.get("size", 0)) == 90944:
			lit = it["data"]
	var n: int = be16(lit, 0)
	print("CUTS %d ver=%d max=%d" % [n, int(lit[2]), int(lit[3])])
	var offs: Array = []
	for i in n:
		offs.append(be32(lit, 4 + i * 4))
	print("OFFS %s" % str(offs))
	for c in [0, 1, 2]:
		var base: int = int(offs[c])
		var span: int = (int(offs[c + 1]) - base) if c + 1 < n else (lit.size() - base)
		var words: Array = []
		for k in range(0, min(48, span), 4):
			words.append(be32(lit, base + k))
		print("CUT%d base=%d span=%d w=%s" % [c, base, span, str(words)])
		for k in 3:
			var r: int = base + 0x2C + k * 0x1D4
			if r + 0x28 > base + span:
				break
			print("  L%d type=%d pos=(%.1f,%.1f,%.1f) r=%.1f col=(%d,%d,%d,%d) int=%.3f" % [k,
				int(lit[r + 0x0D]),
				_fbe(lit, r + 0x10), _fbe(lit, r + 0x14), _fbe(lit, r + 0x18),
				_fbe(lit, r + 0x1C),
				int(lit[r + 0x20]), int(lit[r + 0x21]), int(lit[r + 0x22]), int(lit[r + 0x23]),
				_fbe(lit, r + 0x24)])
	print("DONE")
