extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var imp = EI.new()
	var st: Dictionary = imp.read_packets(d)
	for pk in st.get("packets", []):
		var id := int(pk.id)
		if id == 4:
			var o: int = int(pk.offset)
			print("PARTS cut=%d name=%s oya=%s bin=%s tpl=%s" % [int(pk.cut), EI.Parser._ascii_z(d, o + 0x10, 0x0C), EI.Parser._ascii_z(d, o + 0x1C, 0x0C), EI.Parser._ascii_z(d, o + 0x28, 0x30), EI.Parser._ascii_z(d, o + 0x58, 0x30)])
		elif id == 12:
			var o2: int = int(pk.offset)
			print("SHP cut=%d frame=%d name=%s bin=%s" % [int(pk.cut), int(pk.frame), EI.Parser._ascii_z(d, o2 + 0x10, 0x0C), EI.Parser._ascii_z(d, o2 + 0x1C, 0x30)])
