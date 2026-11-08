extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _summ(tag: String, mi: MeshInstance3D) -> void:
	if mi == null:
		print(tag, " NO NODE")
		return
	var m: ArrayMesh = mi.mesh
	var mm: Array = m.get_meta("morph", [])
	var nm: Array = mi.get_meta("morph", [])
	var line := "%s node=%s surf=%d meta_mesh=%d" % [tag, mi.name, m.get_surface_count(), mm.size()]
	var first := ""
	for e in mm:
		var d: Array = (e as Dictionary).get("deltas", [])
		first += " %d" % d.size()
	line += " deltas=" + first
	line += " meta_node=%d" % nm.size()
	line += " script=" + str(mi.get_script() != null)
	print(line)

func _initialize() -> void:
	var imp = EI.new()
	var r: Dictionary = imp.build_event_scene("res://../re4data/Evd/r100s03.evd",
			{"characters": true, "face_morphs": true})
	if not r.get("ok", false):
		print("FAIL ", r.get("error", ""))
		quit(1)
		return
	var root: Node3D = r["root"]
	_summ("MEM ", root.get_node_or_null("Characters/pl0000/ev0001") as MeshInstance3D)
	root.owner = null
	EI.set_owner(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "res://imported/meta_test.tscn")
	var p2: PackedScene = load("res://imported/meta_test.tscn")
	var r2: Node3D = p2.instantiate()
	_summ("REL ", r2.get_node_or_null("Characters/pl0000/ev0001") as MeshInstance3D)
	quit()
