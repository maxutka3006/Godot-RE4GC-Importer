extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	var path := "res://../re4data/Evd/r100s03.evd"
	var d := FileAccess.get_file_as_bytes(path)
	var st: Dictionary = EI.read_packets(d)
	var rv: Dictionary = EI.new().read_cuts(path)
	var i := 0
	for c in rv.cuts:
		print("cut %d frames=%d kind=%s name=%s" % [i, int(c.frames), c.kind, c.name])
		i += 1
	print("---- setom / parts / pos / mot")
	for pk in st.packets:
		var o: int = int(pk.offset)
		match int(pk.id):
			3:
				print("om  cut=%d frame=%d name=%s bin=%s tpl=%s" % [int(pk.cut), int(pk.frame),
						EI.Parser._ascii_z(d, o + 0x10, 0x0C), EI.Parser._ascii_z(d, o + 0x1C, 0x30),
						EI.Parser._ascii_z(d, o + 0x4C, 0x30)])
			4:
				print("prt cut=%d name=%s oya=%s bin=%s" % [int(pk.cut),
						EI.Parser._ascii_z(d, o + 0x10, 0x0C), EI.Parser._ascii_z(d, o + 0x1C, 0x0C),
						EI.Parser._ascii_z(d, o + 0x28, 0x30)])
			9:
				print("pos cut=%d frame=%d name=%s xyz=%d,%d,%d" % [int(pk.cut), int(pk.frame),
						EI.Parser._ascii_z(d, o + 0x10, 0x0C),
						EI.Parser.be_s32(d, o + 0x28), EI.Parser.be_s32(d, o + 0x2C),
						EI.Parser.be_s32(d, o + 0x30)])
			11:
				var bn := EI.Parser._ascii_z(d, o + 0x1C, 0x30)
				print("mot cut=%d frame=%d name=%s bin=%s" % [int(pk.cut), int(pk.frame),
						EI.Parser._ascii_z(d, o + 0x10, 0x0C), bn])
