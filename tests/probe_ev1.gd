extends SceneTree
## Lists every mesh of the r120s00 event scene with its node path and world AABB, to see whether the
## police car (obm1a00) is in the tree at all and where the meshes sit around the cut 1 camera.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	await _run()


func _walk(n: Node, rn: Node, out: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			var mi: MeshInstance3D = c
			if mi.mesh != null:
				var a: AABB = mi.global_transform * mi.get_aabb()
				out.append([String(rn.get_path_to(mi)), a.get_center(), a.size])
		_walk(c, rn, out)


func _run() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false})
	print("M ok=", ev.get("ok", false))
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var out: Array = []
	_walk(rn, rn, out)
	print("M meshes=", out.size())
	for r in out:
		var c: Vector3 = r[1]
		var s: Vector3 = r[2]
		print("M %-54s c=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f)" % [r[0], c.x, c.y, c.z,
				s.x, s.y, s.z])
	quit()
