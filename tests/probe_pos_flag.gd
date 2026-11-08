extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var st: Dictionary = EI.read_packets(d)
	for pk in st.packets:
		if int(pk.id) != 9:
			continue
		var o: int = int(pk.offset)
		var fl: int = int(pk.flag)
		print("pos flag=0x%08x cut=%d name=%s oya=%s partsNo=%d xyz=%d,%d,%d" % [fl, int(pk.cut),
				EI.Parser._ascii_z(d, o + 0x10, 0x0C), EI.Parser._ascii_z(d, o + 0x1C, 0x0C),
				EI.Parser.be_s32(d, o + 0x40), EI.Parser.be_s32(d, o + 0x28),
				EI.Parser.be_s32(d, o + 0x2C), EI.Parser.be_s32(d, o + 0x30)])
