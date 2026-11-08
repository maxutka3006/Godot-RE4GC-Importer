extends SceneTree
## BLK: the room's block streaming table (include/block.h). Header, then per-block links, the
## trigger areas, and the connect table that says which blocks stay in MRAM or ARAM for an area.
const P = preload("res://re4/RE4BinaryParser.gd")

func _u16(d: PackedByteArray, o: int) -> int:
	return (int(d[o]) << 8) | int(d[o + 1])

func _u32(d: PackedByteArray, o: int) -> int:
	return (int(d[o]) << 24) | (int(d[o + 1]) << 16) | (int(d[o + 2]) << 8) | int(d[o + 3])

func _s8(v: int) -> int:
	return v - 256 if v >= 128 else v

func _initialize() -> void:
	for path in ["/home/user/workspace/re4data/St1/r100.das",
			"/home/user/workspace/re4data/St1/r101.das"]:
		var das: Dictionary = P.open_container(path)
		var data := PackedByteArray()
		for it in das.get("entries", []):
			if str(it.get("tag", "")) == "BLK":
				data = it["data"]
		print("K file=%s blk_bytes=%d" % [path.get_file(), data.size()])
		if data.size() < 0x18:
			print("K no usable BLK")
			continue
		print("K hex %s" % data.slice(0, 0x40).hex_encode())
		var n_block := int(data[7])
		var n_area := _u16(data, 8)
		var n_conn := _u16(data, 0x0A)
		var ofs_link := _u32(data, 0x0C)
		var ofs_area := _u32(data, 0x10)
		var ofs_conn := _u32(data, 0x14)
		print("K head tag=%s ver=0x%04x blocks=%d areas=%d connect=%d ofs=0x%x/0x%x/0x%x" % [
			data.slice(0, 4).get_string_from_ascii(), _u16(data, 4), n_block, n_area, n_conn,
			ofs_link, ofs_area, ofs_conn])
		if ofs_link + n_block * 0xC > data.size() or ofs_conn + n_conn * 0x14 > data.size():
			print("K table out of range, layout differs")
			continue
		for b in n_block:
			var ol: int = ofs_link + b * 0xC
			var lk: Array = []
			for i in 8:
				lk.append(_s8(int(data[ol + 4 + i])))
			print("K link %d flags=0x%02x next=%s" % [b, int(data[ol]), str(lk)])
		for c in n_conn:
			var oc: int = ofs_conn + c * 0x14
			var mr: Array = []
			var ar: Array = []
			for i in 8:
				mr.append(_s8(int(data[oc + 4 + i])))
				ar.append(_s8(int(data[oc + 12 + i])))
			print("K conn %d flags=0x%02x block=%d mram=%s aram=%s" % [
				c, int(data[oc]), _s8(int(data[oc + 1])), str(mr), str(ar)])
		for a in n_area:
			var oa: int = ofs_area + a * 0x38
			print("K area %d tag=0x%x no=%d pri=%d flags=0x%02x" % [
				a, _u32(data, oa), _s8(int(data[oa + 0x36])), int(data[oa + 0x37]),
				int(data[oa + 0x34])])
	quit()
