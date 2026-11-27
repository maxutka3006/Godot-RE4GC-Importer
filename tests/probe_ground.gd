extends SceneTree
## What the built room actually holds: how many meshes, and which of them are the flat ground.
## A ground piece is a mesh whose own vertical extent is small against its footprint; the list is
## sorted by footprint so the terrain shows up at the top.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const PATH := "/home/user/workspace/re4data/St1/r120.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	print("G stage ok=%s" % st.get("ok"))
	var r: Dictionary = RS.build(st, {"script_models": false})
	print("G build ok=%s stats=%s" % [r.get("ok"), str(r.get("stats", {}))])
	var root: Node3D = r["root"]
	var all: Array = []
	_walk(root, all)
	print("G meshes=%d" % all.size())
	var total := AABB()
	var first := true
	var flat: Array = []
	for mi in all:
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		var b: AABB = m.mesh.get_aabb()
		var bb: AABB = _world(m) * b
		if first:
			total = bb
			first = false
		else:
			total = total.merge(bb)
		var foot: float = maxf(bb.size.x, 1e-4) * maxf(bb.size.z, 1e-4)
		var thin: bool = bb.size.y < 0.35 * maxf(bb.size.x, bb.size.z)
		if thin and foot > 4.0:
			flat.append({"name": m.name, "foot": foot, "size": bb.size, "pos": bb.get_center()})
	print("G total box size=%s center=%s" % [str(total.size.snapped(Vector3.ONE * 0.1)),
			str(total.get_center().snapped(Vector3.ONE * 0.1))])
	flat.sort_custom(func(a, b): return float(a["foot"]) > float(b["foot"]))
	print("G flat pieces=%d" % flat.size())
	for i in mini(12, flat.size()):
		var e: Dictionary = flat[i]
		print("G  " + str(e["name"]) + " foot=" + str(snappedf(float(e["foot"]), 0.1))
				+ " size=" + str((e["size"] as Vector3).snapped(Vector3.ONE * 0.1))
				+ " at=" + str((e["pos"] as Vector3).snapped(Vector3.ONE * 0.1)))
	quit()


func _walk(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_walk(c, out)


## A node outside the scene tree reports a zero global transform, so the chain is composed by
## hand: this is what the room looks like once the root is added to a scene.
func _world(n: Node) -> Transform3D:
	var t := Transform3D()
	var cur: Node = n
	while cur != null:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t
