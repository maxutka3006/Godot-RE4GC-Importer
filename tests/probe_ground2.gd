extends SceneTree
## Record position against the transform the built mesh got. If they differ, the room ties every
## piece to the same spot and the terrain reads as one lump.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const PATH := "/home/user/workspace/re4data/St1/r120.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var smd: Dictionary = st.get("common_smd", {})
	var works: Array = smd.get("works", [])
	var r: Dictionary = RS.build(st, {"script_models": false})
	var root: Node3D = r["root"]
	var by_name: Dictionary = {}
	_walk(root, by_name)
	var shown: int = 0
	for i in range(0, works.size(), 12):
		var w: Dictionary = works[i]
		if int(w["work_no"]) == 0xFF:
			continue
		var nm := "w%03d" % int(w["index"])
		var mi: MeshInstance3D = by_name.get(nm)
		var rec: Vector3 = (w["pos"] as Vector3) * 0.001
		var got := Vector3(-999, -999, -999)
		var par := "-"
		if mi != null:
			got = mi.global_transform.origin
			par = str(mi.get_parent().name)
		print("P " + nm + " rec=" + str(rec.snapped(Vector3.ONE * 0.1))
				+ " mesh=" + str(got.snapped(Vector3.ONE * 0.1)) + " parent=" + par
				+ " bin=" + str(int(w["bin"])))
		shown += 1
		if shown >= 14:
			break
	quit()


func _walk(n: Node, out: Dictionary) -> void:
	if n is MeshInstance3D:
		out[String(n.name)] = n
	for c in n.get_children():
		_walk(c, out)
