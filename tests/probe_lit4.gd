extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

static func be16(d: PackedByteArray, o: int) -> int:
	return (d[o] << 8) | d[o + 1]

static func be32(d: PackedByteArray, o: int) -> int:
	return (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3]

static func fbe(d: PackedByteArray, o: int) -> float:
	return PackedByteArray([d[o + 3], d[o + 2], d[o + 1], d[o]]).decode_float(0)

func _initialize() -> void:
	var das: Dictionary = P.open_container(DAS)
	var lit: PackedByteArray = PackedByteArray()
	for it in das.get("entries", []):
		if str(it.get("tag", "")) == "LIT" and int(it.get("size", 0)) == 90944:
			lit = it["data"]
	var n: int = be16(lit, 0)
	var offs: Array = []
	for i in n:
		offs.append(be32(lit, 4 + i * 4))
	for c in [0, 1]:
		var base: int = int(offs[c])
		var cnt: int = be32(lit, base + 4)
		print("CUT%d n=%d w8=%d w0=%08x" % [c, cnt, be32(lit, base + 8), be32(lit, base + 0)])
		for k in min(cnt, 6):
			var r: int = base + 0x104 + k * 0x12C
			print("  L%d type=%d id=%d pos=(%.1f,%.1f,%.1f) rad=%.1f col=(%d,%d,%d) int=%.3f" % [k,
				int(lit[r + 1]), int(lit[r + 2]),
				fbe(lit, r + 4), fbe(lit, r + 8), fbe(lit, r + 12),
				fbe(lit, r + 0x10),
				int(lit[r + 0x14]), int(lit[r + 0x15]), int(lit[r + 0x16]),
				fbe(lit, r + 0x18)])
	print("DONE")
