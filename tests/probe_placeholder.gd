extends SceneTree
## Same scan on another room: a palette that is uniformly the eight-byte pattern
## 00000001 00000000 in this room too means it is how this build fills unused slots, not a
## truncation of r100.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const FILES := ["res://../re4data/St1/r100.das", "res://../re4data/St1/r120.das"]


func _scan(path: String) -> void:
	var c: Dictionary = P.open_container(path)
	if not c.get("ok", false):
		print("%s no container: %s" % [path, String(c.get("error", ""))])
		return
	var best: Dictionary = {}
	var best_n := -1
	for e in c.get("entries", []):
		if String(e["tag"]) != "SMD":
			continue
		var data: PackedByteArray = e["data"]
		var smd: Dictionary = SL.parse_csmd(data)
		if int(smd.get("n_model", 0)) > best_n:
			best_n = int(smd.get("n_model", 0))
			best = {"data": data, "smd": smd}
	if best_n < 0:
		print("%s no SMD" % path)
		return
	var data: PackedByteArray = best["data"]
	var smd: Dictionary = best["smd"]
	var tbl: int = int(smd.get("tpl_table", 0))
	var base: int = tbl + P.be_u32(data, tbl)
	var n: int = P.be_u32(data, base + 4)
	var darr: int = P.be_u32(data, base + 8)
	var uniform := 0
	var listed: Array = []
	for i in n:
		var d: int = base + darr + i * 8
		var th: int = base + P.be_u32(data, d)
		var h: int = P.be_u16(data, th)
		var w: int = P.be_u16(data, th + 2)
		var _fmt: int = P.be_u32(data, th + 4)
		var dofs: int = base + P.be_u32(data, th + 8)
		@warning_ignore("integer_division")
		var sz: int = w * h / 2
		if dofs + 8 > data.size() or sz < 16:
			continue
		var a: int = P.be_u32(data, dofs)
		var b: int = P.be_u32(data, dofs + 4)
		if a == 1 and b == 0:
			# confirm it repeats through the whole body
			var same := true
			var k := 0
			@warning_ignore("integer_division")
			while k < sz / 4:
				if P.be_u32(data, dofs + k * 4) != (1 if k % 2 == 0 else 0):
					same = false
					break
				k += 1
			if same:
				uniform += 1
				listed.append(i)
	print("%s models=%d texs=%d uniform-placeholder=%d at %s" % [path.get_file(), best_n, n, uniform,
			str(listed)])


func _initialize() -> void:
	for p in FILES:
		_scan(p)
	quit()
