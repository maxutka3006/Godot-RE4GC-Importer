extends SceneTree
## Slot 0x1D (CORE_COCKPIT_TEXTURE) is a TexData block with version 0xB, the same layout that
## IdTexDataLoad reads (id_tex.cpp:62): ofsId -> TexIdTbl, ofsTpl -> TexOfsTbl of TPLs,
## ofsAnm -> TexOfsTbl of TexAnms. Offsets of the TPL table are relative to the table itself.
const P = preload("res://re4/RE4BinaryParser.gd")
const TP := preload("res://re4/TplTexture.gd")
const A := "/home/user/workspace/re4data/etc/core.das"
const OUT := "/home/user/workspace/frames/cockpit/"


func _u32(d: PackedByteArray, p: int) -> int:
	if p < 0 or p + 4 > d.size():
		return -1
	return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3]


func _u16(d: PackedByteArray, p: int) -> int:
	if p < 0 or p + 2 > d.size():
		return -1
	return (d[p] << 8) | d[p + 1]


func _initialize() -> void:
	var c: Dictionary = P.open_container(A)
	var d: PackedByteArray = (c["entries"][25] as Dictionary).data
	print("K size=%d head=%s" % [d.size(), String(d.slice(0, 64).hex_encode())])
	var hw: Array = []
	for k in 16:
		hw.append(_u32(d, k * 4))
	print("K header=%s" % str(hw))
	var ofs_id: int = _u32(d, 0x04)
	var ofs_tpl: int = _u32(d, 0x08)
	var ofs_anm: int = _u32(d, 0x0C)
	var n_id: int = _u32(d, ofs_id)
	print("K idtbl at 0x%X num=%d" % [ofs_id, n_id])
	for i in mini(n_id, 24):
		var p: int = ofs_id + 4 + i * 8
		print("  id[%d] id=0x%02X x2=0x%02X x4=0x%08X" % [i, _u16(d, p), _u16(d, p + 2), _u32(d, p + 4)])
	var n_tpl: int = _u32(d, ofs_tpl)
	var n_anm: int = _u32(d, ofs_anm)
	print("K tpltbl at 0x%X num=%d | anmtbl at 0x%X num=%d" % [ofs_tpl, n_tpl, ofs_anm, n_anm])
	var total := 0
	for i in n_tpl:
		var rel: int = _u32(d, ofs_tpl + 4 + i * 4)
		var abs_p: int = ofs_tpl + rel
		var magic: int = _u32(d, abs_p)
		var texs: Array = TP.palette_textures(d.slice(abs_p))
		print("  tpl[%d] ofs=0x%X magic=0x%08X images=%d" % [i, abs_p, magic, texs.size()])
		for j in texs.size():
			var img: Image = (texs[j] as Texture2D).get_image()
			var f: String = "%st%02d_%02d.png" % [OUT, i, j]
			img.save_png(f)
			print("    img %d %dx%d" % [j, img.get_width(), img.get_height()])
			total += 1
	print("K images=%d" % total)
	print("K done")
