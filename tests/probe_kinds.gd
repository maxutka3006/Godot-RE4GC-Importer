extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const Fcv = preload("res://re4/FcvMotion.gd")


func _initialize() -> void:
	var d: PackedByteArray = FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var st: Dictionary = EI.new().read_packets(d)
	print("keys=", st.keys())
	var bins: Dictionary = st.get("bins", {})
	print("bins=", bins.size())
	var shown := 0
	for k in bins.keys():
		var ks := String(k)
		if not ks.ends_with(".fcv"):
			continue
		var m = Fcv.parse(bins[k])
		if m == null or not m.ok or m.is_camera or shown >= 3:
			continue
		shown += 1
		var kinds := []
		for j in m.joints:
			kinds.append("%d:p%d" % [int(j.kind), int(j.parts)])
		print("%s cam=%s frames=%d joints=%s" % [ks.get_file(), str(m.is_camera),
				int(m.n_frames), ", ".join(kinds)])
	quit()
