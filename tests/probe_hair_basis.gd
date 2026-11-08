extends SceneTree
## Rest bases of the fringe bones (65..85). If they are all close to identity the per-bone
## orientation the model carries is lost on import, and every strand hangs straight down no
## matter what the solver does.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	for i in 6:
		await process_frame
	var hair: Node = rn.find_child("HairPendulum", true, false)
	if hair == null:
		print("B no hair")
		quit()
		return
	var sk: Skeleton3D = hair.skel
	var ident := 0
	var n := 0
	for b in range(65, 86):
		var bs: Basis = (sk.get_bone_rest(b) as Transform3D).basis
		if bs.is_equal_approx(Basis()):
			ident += 1
		n += 1
		print("B bone=%d x=(%.3f %.3f %.3f) y=(%.3f %.3f %.3f) z=(%.3f %.3f %.3f) det=%.3f" % [
			b, bs.x.x, bs.x.y, bs.x.z, bs.y.x, bs.y.y, bs.y.z, bs.z.x, bs.z.y, bs.z.z, bs.determinant()])
	print("B bones=%d identity=%d" % [n, ident])
	quit()
