extends SceneTree
const EI := preload("res://re4/EvdImporter.gd")
const SL := preload("res://re4/StageLoader.gd")
const RS := preload("res://re4/Re4Stage.gd")
func _own(node: Node, root: Node) -> void:
	for c in node.get_children():
		c.owner = root
		_own(c, root)
func _initialize() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_event_scene("/home/user/workspace/re4data/Evd/r100s03.evd")
	print("evd ok=", res.get("ok"), " keys=", res.keys())
	var root: Node3D = null
	for k in res:
		if res[k] is Node3D:
			root = res[k]
			break
	print("root found: ", root != null, " name ", root.name if root else "-")
	if root:
		_own(root, root)
		var scene := PackedScene.new()
		print("pack: ", scene.pack(root))
		DirAccess.make_dir_recursive_absolute("res://imported")
		print("save: ", ResourceSaver.save(scene, "res://imported/probe_cuts.tscn"))
		root.free()
	quit(0)
