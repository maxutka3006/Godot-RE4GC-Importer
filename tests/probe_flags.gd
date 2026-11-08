extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const Parser := preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var f := FileAccess.open("res://../re4data/Evd/r100s03.evd", FileAccess.READ)
	var d := f.get_buffer(f.get_length())
	var r: Dictionary = EI.read_packets(d)
	for pk in r.get("packets", []):
		var id := int(pk["id"])
		var o := int(pk["offset"])
		if id == 3:
			var nm := Parser._ascii_z(d, o + 0x10, 0x0C)
			print("OM %-10s cut=%d flag=%08X  bit26=%d" % [nm, int(pk["cut"]), int(pk["flag"]), (int(pk["flag"]) >> 26) & 1])
		elif id == 9:
			var nm2 := Parser._ascii_z(d, o + 0x10, 0x0C)
			var oya := Parser._ascii_z(d, o + 0x2C, 0x0C)
			print("POS %-10s cut=%d oya=%-10s flag=%08X" % [nm2, int(pk["cut"]), oya, int(pk["flag"])])
	quit()
