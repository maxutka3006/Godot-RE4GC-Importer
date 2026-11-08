extends SceneTree
## r100.das carries an SMX chunk (scroll.h: cSmxData header 0x10, then cSmxWork 0x90 each). These are
## the per-object parameters the Scroll Tool shows in its ID / LIT_MASK / OT / COL columns, and the
## source of MaterialColor, SpecularColor and the TexU/TexV scroll offsets the importer ignores.
const P = preload("res://re4/RE4BinaryParser.gd")
const SMX_ENTRY_SIZE := 0x90

func _be32(d: PackedByteArray, o: int) -> int:
	return (int(d[o]) << 24) | (int(d[o + 1]) << 16) | (int(d[o + 2]) << 8) | int(d[o + 3])

func _initialize() -> void:
	var c: Dictionary = P.open_container("res://../re4data/St1/r100.das")
	if not c.get("ok", false):
		print("OPEN err=%s" % String(c.get("error", "")))
		quit()
		return
	var data := PackedByteArray()
	for e in c.get("entries", []):
		if String(e.get("tag", "")) == "SMX":
			data = e.get("data", PackedByteArray())
			break
	if data.is_empty():
		print("SMX missing")
		quit()
		return
	var ver: int = int(data[0])
	var n: int = int(data[1])
	print("SMX size=%d version=%d nData=%d fits=%s" % [data.size(), ver, n,
			str(16 + n * SMX_ENTRY_SIZE == data.size())])
	var ot_set := 0
	var cull_set := 0
	var mask_set := 0
	var col_set := 0
	var uv_set := 0
	var id_set := 0
	var ot_hist := {}
	var cull_hist := {}
	for i in n:
		var o := 16 + i * SMX_ENTRY_SIZE
		var id: int = int(data[o + 1])
		var ot: int = int(data[o + 2])
		var cull: int = int(data[o + 3])
		var mask := _be32(data, o + 4)
		var col := _be32(data, o + 0x0C)
		var tu := data.decode_float(o + 0x88)
		var tv := data.decode_float(o + 0x8C)
		if id != 0:
			id_set += 1
		if ot != 3:
			ot_set += 1
		if cull != 0:
			cull_set += 1
		if mask != 0xFFFFFFFF and mask != 0:
			mask_set += 1
		if col != 0 and col != 0xFFFFFFFF:
			col_set += 1
		if absf(tu) > 0.0001 or absf(tv) > 0.0001:
			uv_set += 1
		ot_hist[ot] = int(ot_hist.get(ot, 0)) + 1
		cull_hist[cull] = int(cull_hist.get(cull, 0)) + 1
	print("REC n=%d id_set=%d ot_set=%d cull_set=%d mask_set=%d col_set=%d uv_set=%d" % [n,
			id_set, ot_set, cull_set, mask_set, col_set, uv_set])
	print("OT hist=%s" % str(ot_hist))
	print("CULL hist=%s" % str(cull_hist))
	var shown := 0
	for i in n:
		var o := 16 + i * SMX_ENTRY_SIZE
		var tu := data.decode_float(o + 0x88)
		var tv := data.decode_float(o + 0x8C)
		if (absf(tu) > 0.0001 or absf(tv) > 0.0001) and shown < 6:
			print("UV i=%d model=%d id=%d ot=%d cull=%d col=%08x tu=%.4f tv=%.4f" % [i,
					int(data[o]), int(data[o + 1]), int(data[o + 2]), int(data[o + 3]),
					_be32(data, o + 0x0C), tu, tv])
			shown += 1
	quit()
