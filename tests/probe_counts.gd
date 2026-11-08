extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true, "block": -1})
	var root_node: Node3D = res["root"]
	for c in root_node.get_children():
		var uniq := {}
		var n := _count(c, uniq)
		print("C %s nodes=%d uniq=%d" % [c.name, n, uniq.size()])
	var all := {}
	print("C TOTAL nodes=%d uniq=%d tris=%d" % [_count(root_node, all), all.size(), int(res["stats"].triangles)])
	print("DONE")
	quit()

func _count(n: Node, uniq: Dictionary) -> int:
	var k := 0
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		k = 1
		uniq[(n as MeshInstance3D).mesh.get_instance_id()] = true
	for c in n.get_children():
		k += _count(c, uniq)
	return k
