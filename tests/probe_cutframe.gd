extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var imp = EI.new()
	var st: Dictionary = imp.read_packets(d)
	var pks: Array = st.get("packets", [])
	print("packets ", pks.size())
	var n := 0
	for pk in pks:
		if int(pk.id) == 11 and n < 10:
			n += 1
			print("mot cut=%d frame=%d name=%s" % [int(pk.cut), int(pk.frame),
					EI.Parser._ascii_z(d, int(pk.offset) + 0x10, 0x0C)])
	var rm: Dictionary = imp.read_models("res://../re4data/Evd/r100s03.evd")
	print("models ", (rm.get("models", []) as Array).size())
	for m in rm.get("models", []):
		print("  %s start=%d mot=%s" % [String(m["name"]), int(m.get("start", -1)), String(m["mot"])])
	quit()
