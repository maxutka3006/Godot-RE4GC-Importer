extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var imp = EI.new()
	var d := FileAccess.get_file_as_bytes(EVD)
	var stream: Dictionary = imp.read_packets(d)
	for pk in stream.packets:
		var id := int(pk.id)
		if id != 9 and id != 10:
			continue
		var o: int = int(pk.offset)
		var nm := P._ascii_z(d, o + 0x10, 0x0C)
		var oya := P._ascii_z(d, o + 0x1C, 0x0C)
		var px := P.be_s32(d, o + 0x28)
		var py := P.be_s32(d, o + 0x2C)
		var pz := P.be_s32(d, o + 0x30)
		var rx := P.be_s32(d, o + 0x34)
		var ry := P.be_s32(d, o + 0x38)
		var rz := P.be_s32(d, o + 0x3C)
		print("S id=%d cut=%d frame=%d flag=0x%08X name=%s oya=%s pos=(%d,%d,%d) rot=(%d,%d,%d)" % [
				id, int(pk.cut), int(pk.frame), int(pk.flag), nm, oya, px, py, pz, rx, ry, rz])
	quit()
