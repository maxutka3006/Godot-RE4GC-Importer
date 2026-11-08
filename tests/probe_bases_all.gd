extends SceneTree
## Are the identity rest bases of the hair bones (65..85) a hair-only defect or a property of the
## whole skeleton? Counts identity rest bases over every bone of every character in r100s03 and
## prints the first non-identity ones, so the hair question can be settled against the body.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	if ev == null or ev.get("root", null) == null:
		print("B build failed: %s" % str(ev.get("error", "no root")))
		quit()
		return
	var rn: Node3D = ev["root"]
	var sks: Array = rn.find_children("*", "Skeleton3D", true, false)
	print("B skeletons=%d" % sks.size())
	for sk in sks:
		var n: int = sk.get_bone_count()
		var ident := 0
		var shown := 0
		for i in n:
			var b: Basis = sk.get_bone_rest(i).basis
			var d: float = absf(b.x.x - 1.0) + absf(b.y.y - 1.0) + absf(b.z.z - 1.0)
			d += absf(b.x.y) + absf(b.x.z) + absf(b.y.x) + absf(b.y.z) + absf(b.z.x) + absf(b.z.y)
			if d < 0.001:
				ident += 1
			elif shown < 6:
				shown += 1
				print("B %s bone=%d non-identity det=%.3f" % [str(sk.name), i, b.determinant()])
		print("B %s bones=%d identity=%d" % [str(sk.name), n, ident])
	print("B done")
	quit()
