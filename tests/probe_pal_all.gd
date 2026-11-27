extends SceneTree
## The four flat slots are identical in retail and debug, so they are how the game ships this
## room. This lists EVERY SMD entry of the archive with its own palette: if another entry
## carries a palette where slots 9, 14, 16 and 18 hold real texels, the meshes are bound to the
## wrong palette rather than to a missing one.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DAS := "res://../re4retail/r100.das"
const WATCH := [9, 14, 16, 18]


func _palette(data: PackedByteArray, smd: Dictionary) -> Dictionary:
	var tbl: int = int(smd.get("tpl_table", 0))
	if tbl <= 0 or tbl + 8 > data.size():
		return {"n": 0}
	var base: int = tbl + P.be_u32(data, tbl)
	if base + 12 > data.size():
		return {"n": 0}
	var n: int = P.be_u32(data, base + 4)
	var darr: int = P.be_u32(data, base + 8)
	var filler: Array = []
	var watch: Array = []
	for i in n:
		var d: int = base + darr + i * 8
		if d + 8 > data.size():
			break
		var th: int = base + P.be_u32(data, d)
		if th + 20 > data.size():
			continue
		var h: int = P.be_u16(data, th)
		var w: int = P.be_u16(data, th + 2)
		var _fmt: int = P.be_u32(data, th + 4)
		var dofs: int = base + P.be_u32(data, th + 8)
		@warning_ignore("integer_division")
		var sz: int = w * h / 2
		if dofs + 8 > data.size() or sz < 16:
			continue
		var unif := false
		if P.be_u32(data, dofs) == 1 and P.be_u32(data, dofs + 4) == 0:
			unif = true
			var k := 0
			@warning_ignore("integer_division")
			while k < sz / 4:
				var want: int = 1 if k % 2 == 0 else 0
				if P.be_u32(data, dofs + k * 4) != want:
					unif = false
					break
				k += 1
		if unif:
			filler.append(i)
		if i in WATCH:
			var distinct: Dictionary = {}
			@warning_ignore("integer_division")
			for m in mini(sz, 4096) / 4:
				distinct[P.be_u32(data, dofs + m * 4)] = true
			watch.append("%d:%dx%d d=%d" % [i, w, h, distinct.size()])
	return {"n": n, "filler": filler, "watch": watch}


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	if not c.get("ok", false):
		print("DAS FAIL ", String(c.get("error", "")))
		quit()
		return
	var entries: Array = c.get("entries", [])
	print("ENTRIES ", entries.size())
	var k := 0
	for e in entries:
		if String(e["tag"]) != "SMD":
			continue
		var data: PackedByteArray = e["data"]
		var smd: Dictionary = SL.parse_csmd(data)
		var pal: Dictionary = _palette(data, smd)
		print("SMD#%d size=%d n_model=%d texs=%d filler=%s watch=%s" % [k,
				data.size(), int(smd.get("n_model", 0)), int(pal.get("n", 0)),
				str(pal.get("filler", [])), str(pal.get("watch", []))])
		k += 1
	print("SMD_ENTRIES ", k)
	quit()
