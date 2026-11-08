extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const Fcv = preload("res://re4/FcvMotion.gd")
const RC = preload("res://re4/Re4Character.gd")
const P = preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var d: PackedByteArray = FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev = P.parse_event(d)
	var want := ["em1000", "pl0000"]
	for it in ev.items:
		var lab := String(it.label)
		if not lab.ends_with(".fcv"):
			continue
		var nm := lab.get_file().get_basename()
		var hit := false
		for w in want:
			if nm.begins_with(w):
				hit = true
		if not hit:
			continue
		if not lab.contains("s03"):
			continue
		var fm = Fcv.parse(it.data)
		if fm == null or not fm.ok:
			print("%s not ok" % lab)
			continue
		var ks := []
		var ps := []
		for j in fm.joints:
			ks.append(int(j.kind))
			ps.append(int(j.get("parts", -1)))
		print("%s camera=%s n=%d frames=%d" % [lab, fm.is_camera, fm.joints.size(), fm.n_frames])
		print("   kinds=%s" % str(ks))
		print("   parts=%s" % str(ps))
		var a := Animation.new()
		var made: int = RC.add_root_motion(a, fm, "Characters/x", 0, fm.n_frames - 1, 0.0)
		print("   root_tracks=%d" % made)
		break
