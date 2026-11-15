extends SceneTree
## Which joints the cut-1 packets of r120s00 actually carry: kind and parts per joint. The parser
## says kind 1 is the root position, 0x40 the root rotation, bit 1 a rotation and bit 2 a position,
## so a model with no 0x40 joint carries no root rotation and its facing has to come from outside
## the motion.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": false})
	if not res.get("ok", false):
		print("J fail ", res.get("error", ""))
		quit()
		return
	for r in res.get("rigs", []):
		var nm := String(r.get("name", ""))
		var rot: Vector3 = r.get("rot", Vector3.ZERO)
		print("J %-10s rot=%.1f,%.1f,%.1f" % [nm, rot.x, rot.y, rot.z])
		for e in r.get("mots", []):
			if int(e.get("cut", -1)) != 1:
				continue
			var m = e.get("motion")
			if m == null or not m.ok:
				print("J   cut1 motion unusable")
				continue
			var kinds := []
			var rot_j := -1
			for i in m.joints.size():
				var k: int = int(m.joints[i].kind)
				var p: int = int(m.joints[i].get("parts", -1))
				kinds.append("%d/%d" % [k, p])
				if k & 0x40:
					rot_j = i
			print("J   cut1 joints=%d frames=%d %s" % [m.joints.size(), m.n_frames,
					", ".join(kinds)])
			if rot_j >= 0:
				var a: Vector3 = m.sample_vec(rot_j, 0.0)
				print("J   rot joint %d -> %.2f,%.2f,%.2f" % [rot_j, a.x, a.y, a.z])
			else:
				print("J   no 0x40 joint in cut1")
	print("J done")
	quit()
