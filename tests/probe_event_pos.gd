extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var imp = EI.new()
	var st: Dictionary = imp.read_packets(d)
	var h := {}
	for pk in st.get("packets", []):
		h[int(pk.id)] = int(h.get(int(pk.id), 0)) + 1
	var keys := h.keys()
	keys.sort()
	for k in keys:
		print("id %d: %d" % [k, h[k]])
	# names and raw words of the first Pos packets
	var n := 0
	for pk in st.get("packets", []):
		if int(pk.id) == 9 and n < 6:
			n += 1
			var o: int = int(pk.offset)
			var nm := EI.Parser._ascii_z(d, o + 0x10, 0x0C)
			var oya := EI.Parser._ascii_z(d, o + 0x1C, 0x0C)
			print("pos @%x name=%s oya=%s x=%d y=%d z=%d rx=%d ry=%d rz=%d parts=%d" % [o, nm, oya,
					EI.Parser.be_s32(d, o + 0x28), EI.Parser.be_s32(d, o + 0x2C),
					EI.Parser.be_s32(d, o + 0x30), EI.Parser.be_s32(d, o + 0x34),
					EI.Parser.be_s32(d, o + 0x38), EI.Parser.be_s32(d, o + 0x3C),
					EI.Parser.be_s32(d, o + 0x40)])
	quit()
