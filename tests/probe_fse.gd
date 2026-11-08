extends SceneTree
## FSE ("Floor Sound Environment") carries FLR_AT_DATA records, and each one holds an AREA_XZ4 with a
## floor height and four XZ corners (include/flr_at.h, include/area.h). That is a description of the
## walkable ground patch by patch, which no SMD work gives us. Print whether the bytes fit exactly.
const P = preload("res://re4/RE4BinaryParser.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"

func _initialize() -> void:
	var c: Dictionary = P.open_container(PATH)
	var fse := PackedByteArray()
	for e in c.get("entries", []):
		if str(e.get("tag", "")) == "FSE":
			fse = e["data"]
	print("F bytes=%d" % fse.size())
	if fse.size() < 0x20:
		quit()
		return
	print("F head=%s" % fse.slice(0, 0x40).hex_encode())
	# FLR_AT_DATA is 0x84; a short header may precede the records
	for hdr in [0, 4, 8, 0x0C, 0x10, 0x14]:
		var n: int = int((fse.size() - hdr) / 0x84)
		var rem: int = int((fse.size() - hdr) % 0x84)
		print("F hdr=0x%02x records=%d rem=%d" % [hdr, n, rem])
	# dump the first records as AREA_XZ4: flag, type, pad u16, floor f32, height f32, radius f32, 4 x (x,z)
	# "FSE\0" + u16 version + u16 count, then 81 records of 0x84: the magic and count eat 28 bytes
	var base := 0x1C
	for i in range(0, 6):
		var o: int = base + i * 0x84
		if o + 0x84 > fse.size():
			break
		print("F rec%d flag=0x%02x type=0x%02x no=0x%02x group=0x%02x pri=0x%02x" % [i, fse[o], fse[o + 1], fse[o + 2], fse[o + 3], fse[o + 4]])
		print("F rec%d area flag=0x%02x type=0x%02x floor=%.3f height=%.3f radius=%.3f" % [i, fse[o + 0x14], fse[o + 0x15], P.be_f32(fse, o + 0x18), P.be_f32(fse, o + 0x1C), P.be_f32(fse, o + 0x20)])
		var corners := []
		for k in range(4):
			corners.append("%.2f/%.2f" % [P.be_f32(fse, o + 0x24 + k * 8), P.be_f32(fse, o + 0x28 + k * 8)])
		print("F rec%d corners=%s" % [i, str(corners)])
	quit()
