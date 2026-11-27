extends SceneTree
## Every placed piece of r120 as a plan: name, XZ box, height, triangles. Written as JSON so the
## picture is drawn from the same numbers that are quoted.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const PATH := "/home/user/workspace/re4data/St1/r120.das"
const OUT := "/home/user/workspace/frames/r120plan/pieces.json"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
	var st: Dictionary = SL.load_stage(PATH)
	var r: Dictionary = RS.build(st, {"script_models": false})
	print("J hidden=" + str(int(r.stats.get("hidden_works", 0)))
			+ " placed=" + str(int(r.stats.get("placed", 0)))
			+ " meshes=" + str(int(r.stats.get("meshes", 0))))
	var root: Node3D = r["root"]
	var out: Array = []
	_walk(root, out)
	var rows: Array = []
	for mi in out:
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		var bb: AABB = _world(m) * m.mesh.get_aabb()
		@warning_ignore("integer_division")
		rows.append({"n": String(m.name), "x0": bb.position.x, "x1": bb.position.x + bb.size.x,
				"z0": bb.position.z, "z1": bb.position.z + bb.size.z, "y": bb.position.y,
				"h": bb.size.y, "t": int(m.mesh.get_faces().size() / 3)})
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"room": st.get("room", ""), "pieces": rows}))
	f.close()
	print("J wrote " + OUT + " pieces=" + str(rows.size()))
	quit()


func _walk(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_walk(c, out)


func _world(n: Node) -> Transform3D:
	var t := Transform3D()
	var cur: Node = n
	while cur != null:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t
