extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var path := "/home/user/workspace/re4data/St1/r100.das"
	var d: Dictionary = P.open_container(path)
	var want := ["EMI", "ETS", "ETM", "EFF", "SHD", "CAM", "ESE", "SAR", "EAR", "ITM", "AEV", "MDT", "CNS", "STB", "SAT", "RTP"]
	for it in d.get("entries", []):
		var tag := str(it.get("tag", ""))
		if tag in want:
			var b: PackedByteArray = it["data"]
			print("CH %s size=%d" % [tag, b.size()])
			if tag == "EMI" and b.size() >= 8:
				var n: int = (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3]
				print("EMI n=%d" % n)
				for k in mini(n, 6):
					var o := 8 + k * 0x40
					if o + 0x14 > b.size(): break
					print("EMI e%d type=%d sub=%d pos=(%.2f,%.2f,%.2f)" % [k, b[o], b[o+1], _f(b, o+4), _f(b, o+8), _f(b, o+12)])
			if tag == "ETS" and b.size() >= 0x10:
				var n2: int = (b[0] << 8) | b[1]
				print("ETS num=%d" % n2)
				for k2 in mini(n2, 8):
					var o2 := 0x10 + k2 * 0x28
					if o2 + 0x28 > b.size(): break
					var id: int = (b[o2] << 8) | b[o2+1]
					var no: int = (b[o2+2] << 8) | b[o2+3]
					print("ETS r%d id=0x%02X no=%d ang=(%.2f,%.2f,%.2f) pos=(%.2f,%.2f,%.2f)" % [k2, id, no, _f(b,o2+0x10), _f(b,o2+0x14), _f(b,o2+0x18), _f(b,o2+0x1C), _f(b,o2+0x20), _f(b,o2+0x24)])
			if tag == "ETM" and b.size() >= 0x20:
				var n3: int = (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3]
				print("ETM num=%d" % n3)
				for k3 in mini(n3, 8):
					var o3 := 0x20 + k3 * 0x40
					if o3 + 0x40 > b.size(): break
					var nm := ""
					for c in 0x20:
						var ch: int = b[o3 + 0x20 + c]
						if ch == 0: break
						nm += char(ch)
					print("ETM f%d %s" % [k3, nm])
			if tag == "EFF" and b.size() >= 0x40:
				print("EFF hdr=%d %d %d %d %d" % [_u(b,0), _u(b,4), _u(b,8), _u(b,12), _u(b,16)])
	print("DONE")
	quit()

func _u(b: PackedByteArray, o: int) -> int:
	return (b[o] << 24) | (b[o+1] << 16) | (b[o+2] << 8) | b[o+3]

func _f(b: PackedByteArray, o: int) -> float:
	var v: int = _u(b, o)
	if v & 0x80000000: v -= 0x100000000
	return float(v) / 1000.0
