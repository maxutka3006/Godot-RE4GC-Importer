extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const Fcv = preload("res://re4/FcvMotion.gd")
const EXT = preload("res://re4/ExternalBins.gd")


func _initialize() -> void:
	var imp = EI.new()
	var d: PackedByteArray = FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var st: Dictionary = imp.read_packets(d)
	var bins: Dictionary = st.get("bins", {})
	for k in bins.keys():
		if not String(k).ends_with(".fcv"):
			continue
		var m = Fcv.parse(bins[k])
		if m == null or not m.ok or m.is_camera:
			continue
		var out := []
		for i in m.joints.size():
			var kind: int = int(m.joints[i].kind)
			if kind != 1 and kind != 0x40:
				continue
			out.append("j%d k%02x p%d f0=%s f10=%s" % [i, kind, int(m.joints[i].parts),
					str(m.sample_vec(i, 0.0).snapped(Vector3(0.01, 0.01, 0.01))),
					str(m.sample_vec(i, 10.0).snapped(Vector3(0.01, 0.01, 0.01)))])
		print("%s frames=%d  %s" % [String(k).get_file(), int(m.n_frames), "; ".join(out)])
	quit()
