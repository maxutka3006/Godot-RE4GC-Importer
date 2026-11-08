extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var imp = EI.new()
	var st: Dictionary = imp.read_packets(d)
	for pk in st.get("packets", []):
		var o: int = int(pk.offset)
		if int(pk.id) == 4:
			print("P cut=%d nm=%-7s oya=%-7s bin=%-26s tpl=%s" % [int(pk.cut),
				EI.Parser._ascii_z(d, o + 0x10, 0x0C), EI.Parser._ascii_z(d, o + 0x1C, 0x0C),
				EI.Parser._ascii_z(d, o + 0x28, 0x30), EI.Parser._ascii_z(d, o + 0x58, 0x30)])
		elif int(pk.id) == 12:
			print("S cut=%d fr=%d nm=%-7s bin=%s" % [int(pk.cut), int(pk.frame),
				EI.Parser._ascii_z(d, o + 0x10, 0x0C), EI.Parser._ascii_z(d, o + 0x1C, 0x30)])
