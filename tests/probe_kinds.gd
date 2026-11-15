extends SceneTree
## Which motion channels each character of r120s00 actually carries in cut 1: the joint kinds and,
## if any joint has the 0x40 rotation bit, the angle it samples at the first and last frame.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const CUT := 1


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"sound": false, "texrender": false, "fade_in": false})
	var info: Dictionary = ev.get("info", {})
	for r in info.get("placed", []):
		var nm := String(r.get("name", "?"))
		for e in r.get("mots", []):
			if int(e.get("cut", -1)) != CUT:
				continue
			var m = e.get("motion")
			if m == null or not m.ok:
				print("Q %-10s cut=%d motion not ok" % [nm, CUT])
				continue
			var kinds := {}
			var rot_j := -1
			for i in m.joints.size():
				var k := int(m.joints[i].kind)
				kinds[k] = int(kinds.get(k, 0)) + 1
				if (k & 0x40) != 0 and rot_j < 0:
					rot_j = i
			var ks := []
			for k in kinds.keys():
				ks.append("%d x%d" % [k, int(kinds[k])])
			print("Q %-10s frames=%d kinds=%s" % [nm, int(m.n_frames), ", ".join(ks)])
			if rot_j >= 0:
				print("Q %-10s rot_joint=%d kind=%d ang0=%s angEnd=%s" % [nm, rot_j,
						int(m.joints[rot_j].kind), str(m.sample_vec(rot_j, 0.0)),
						str(m.sample_vec(rot_j, float(m.n_frames - 1)))])
			else:
				print("Q %-10s no 0x40 joint" % nm)
	print("Q done")
	quit()
