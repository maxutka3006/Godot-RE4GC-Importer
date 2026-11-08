extends SceneTree
## Hex dump of the first two cLightEnv blocks plus a field-by-field decode, to settle the layout of
## FocusZ in a version 0x2C .lit.

const P = preload("res://re4/RE4BinaryParser.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"


static func be32(d: PackedByteArray, o: int) -> int:
	return (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3]


static func be16(d: PackedByteArray, o: int) -> int:
	return (d[o] << 8) | d[o + 1]


func _hex(d: PackedByteArray, from: int, to: int) -> String:
	var s := ""
	for i in range(from, mini(to, d.size())):
		s += "%02x" % d[i]
		if (i - from) % 4 == 3:
			s += " "
	return s


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	var ents: Array = c.get("entries", [])
	for it in ents:
		var e: Dictionary = it
		if str(e.get("tag", "")) != "LIT":
			continue
		var d: PackedByteArray = e["data"]
		var n: int = be16(d, 0)
		print("LIT bytes=%d ver=%d nmax=%d cuts=%d" % [d.size(), int(d[2]), int(d[3]), n])
		for i in [0, 1]:
			var off: int = be32(d, 4 + i * 4)
			print("CUT %d off=%d head=%s" % [i, off, _hex(d, off, off + 0x48)])
			print("  nLight=%d fogType=%d fogStart=%d fogEnd=%d fogCol=%s" % [be32(d, off + 4),
					be32(d, off + 8), be32(d, off + 0x0C), be32(d, off + 0x10), _hex(d, off + 0x14, off + 0x18)])
			print("  @0x24=%d @0x28=%d @0x2c=%d @0x30=%d @0x34=%s" % [be32(d, off + 0x24),
					be32(d, off + 0x28), be32(d, off + 0x2C), be32(d, off + 0x30), _hex(d, off + 0x34, off + 0x40)])
	quit()
