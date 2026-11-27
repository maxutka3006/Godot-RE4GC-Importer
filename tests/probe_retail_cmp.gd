extends SceneTree
## Retail vs debug r100: does the retail image keep the same palette, and are the slots that are
## uniform filler in the debug build filled with real texels there?

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const FILES := ["res://../re4data/St1/r100.das", "res://../re4retail/r100.das"]
const WATCH := [1, 9, 14, 16, 18, 21, 36]


func _scan(path: String) -> void:
	var c: Dictionary = P.open_container(path)
	if not c.get("ok", false):
		print("DAS %s FAIL %s" % [path.get_file(), String(c.get("error", ""))])
		return
	var entries: Array = c.get("entries", [])
	var best_n := -1
	var data := PackedByteArray()
	for e in entries:
		if String(e["tag"]) != "SMD":
			continue
		var d: PackedByteArray = e["data"]
		var smd: Dictionary = SL.parse_csmd(d)
		if int(smd.get("n_model", 0)) > best_n:
			best_n = int(smd.get("n_model", 0))
			data = d
	if best_n < 0:
		print("DAS %s entries=%d no SMD" % [path.get_file(), entries.size()])
		return
	var smd: Dictionary = SL.parse_csmd(data)
	var tbl: int = int(smd.get("tpl_table", 0))
	var base: int = tbl + P.be_u32(data, tbl)
	var n: int = P.be_u32(data, base + 4)
	var darr: int = P.be_u32(data, base + 8)
	var filler: Array = []
	var zero: Array = []
	for i in n:
		var d: int = base + darr + i * 8
		var th: int = base + P.be_u32(data, d)
		var h: int = P.be_u16(data, th)
		var w: int = P.be_u16(data, th + 2)
		var fmt: int = P.be_u32(data, th + 4)
		var dofs: int = base + P.be_u32(data, th + 8)
		@warning_ignore("integer_division")
		var sz: int = w * h / 2
		if dofs + 8 > data.size() or sz < 16:
			continue
		var same := true
		var k := 0
		@warning_ignore("integer_division")
		while k < sz / 4:
			var want: int = 1 if k % 2 == 0 else 0
			if P.be_u32(data, dofs + k * 4) != want:
				same = false
				break
			k += 1
		if same:
			filler.append(i)
		var allzero := true
		var q := 0
		@warning_ignore("integer_division")
		while q < sz / 4:
			if P.be_u32(data, dofs + q * 4) != 0:
				allzero = false
				break
			q += 1
		if allzero:
			zero.append(i)
		if i in WATCH:
			var distinct: Dictionary = {}
			@warning_ignore("integer_division")
			for m in mini(sz, 8192) / 4:
				distinct[P.be_u32(data, dofs + m * 4)] = true
			print(" T%02d %dx%d fmt=%d head=%08x %08x distinct=%d" % [i, w, h, fmt,
					P.be_u32(data, dofs), P.be_u32(data, dofs + 4), distinct.size()])
	print("DAS %s models=%d texs=%d filler=%s zero=%s" % [path.get_file(), best_n, n,
			str(filler), str(zero)])


func _initialize() -> void:
	for p in FILES:
		_scan(p)
	quit()
