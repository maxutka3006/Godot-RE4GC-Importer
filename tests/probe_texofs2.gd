extends SceneTree
## Raw TPL walk of the common palette: every descriptor's format, size and data offset, checked
## against the end of its SMD block. A texture that decodes to black because its bytes are past
## the block end looks exactly like a black texture otherwise, so the offsets decide.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DAS := "res://../re4data/St1/r100.das"

const FMT := ["I4", "I8", "IA4", "IA8", "RGB565", "RGB5A3", "RGBA8", "?", "C4", "C8", "C14X2"]
const BPP := [0.5, 1.0, 1.0, 2.0, 2.0, 2.0, 4.0, 0.0, 0.5, 1.0, 2.0]


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	for e in c.get("entries", []):
		if String(e["tag"]) != "SMD":
			continue
		var data: PackedByteArray = e["data"]
		var smd: Dictionary = SL.parse_csmd(data)
		if int(smd.get("n_model", 0)) < 18:
			continue
		var tbl: int = int(smd.get("tpl_table", 0))
		var base: int = tbl + P.be_u32(data, tbl)
		var n: int = P.be_u32(data, base + 4)
		var darr: int = P.be_u32(data, base + 8)
		print("BLOCK size=%d pal=%x n=%d darr_ofs=%x" % [data.size(), base, n, darr])
		for i in n:
			var d: int = base + darr + i * 8
			var th_ofs: int = P.be_u32(data, d)
			if th_ofs == 0:
				print("T%-2d no header" % i)
				continue
			var th: int = base + th_ofs
			var h: int = P.be_u16(data, th)
			var w: int = P.be_u16(data, th + 2)
			var fmt: int = P.be_u32(data, th + 4)
			var dofs: int = P.be_u32(data, th + 8)
			var abs_ofs: int = base + dofs
			var bpp: float = BPP[fmt] if fmt < BPP.size() else 0.0
			var sz: int = int(ceil(float(w) * float(h) * bpp))
			var state := "in"
			if abs_ofs + sz > data.size():
				state = "PAST-END by %d" % (abs_ofs + sz - data.size())
			var head := ""
			if abs_ofs + 8 <= data.size():
				head = "%02x%02x%02x%02x %02x%02x%02x%02x" % [data[abs_ofs], data[abs_ofs + 1],
						data[abs_ofs + 2], data[abs_ofs + 3], data[abs_ofs + 4], data[abs_ofs + 5],
						data[abs_ofs + 6], data[abs_ofs + 7]]
			print("T%-2d %-5s %dx%d th=%x dofs=%d abs=%x size=%d %s %s" % [i,
					FMT[fmt] if fmt < FMT.size() else "f%d" % fmt, w, h, th, dofs, abs_ofs, sz, state, head])
		break
	quit()
