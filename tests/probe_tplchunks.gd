extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")

func be32(b: PackedByteArray, o: int) -> int:
	return (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3]

func be16(b: PackedByteArray, o: int) -> int:
	return (b[o] << 8) | b[o + 1]

func hex(b: PackedByteArray, from: int, n: int) -> String:
	var s := ""
	for i in range(from, mini(from + n, b.size())):
		s += "%02x" % b[i]
	return s

func _initialize() -> void:
	var path := "/home/user/workspace/re4data/St1/r101.das"
	if not FileAccess.file_exists(path):
		path = "/home/user/workspace/uploads/r101.das"
	var c: Dictionary = P.open_container(path)
	var i := 0
	for e in c.get("entries", []):
		var t := str(e.get("tag", ""))
		var d: PackedByteArray = e.get("data", PackedByteArray())
		if t == "TEX":
			print("E %d TEX size=%d hex=%s" % [i, d.size(), hex(d, 0, mini(64, d.size()))])
		elif t == "TPL":
			var ver := be32(d, 0)
			var nd := be32(d, 4)
			var da := be32(d, 8)
			var line := "E %d TPL size=%d ver=%d nd=%d" % [i, d.size(), ver, nd]
			if nd > 0 and nd < 64 and da > 0 and da < d.size():
				for k in range(mini(nd, 4)):
					var d0 := da + k * 8
					var th := be32(d, d0)
					var hp := th
					if hp + 8 <= d.size():
						line += " [%d] %dx%d fmt=%d" % [k, be16(d, hp + 2), be16(d, hp), be32(d, hp + 4)]
			print(line)
		elif t == "SMD":
			print("E %d SMD size=%d" % [i, d.size()])
		i += 1
	quit()
