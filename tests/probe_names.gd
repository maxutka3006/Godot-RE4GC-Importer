extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _names(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(str(n.name))
	for c in n.get_children():
		_names(c, out)

func _initialize() -> void:
	var solo: Array = []
	var st1: Dictionary = SL.load_stage(DAS, {})
	var r1: Dictionary = RS.build(st1, {"textures": true, "block": 1})
	_names(r1["root"], solo)
	solo.sort()
	print("N solo nodes=%d" % solo.size())
	var st2: Dictionary = SL.load_stage(DAS, {})
	var r2: Dictionary = RS.build(st2, {"textures": true, "block": -1})
	var full: Array = []
	for c in (r2["root"] as Node3D).get_children():
		if str(c.name) == "Block01":
			_names(c, full)
	full.sort()
	print("N full nodes=%d" % full.size())
	var a := {}
	for s in solo:
		a[str(s)] = int(a.get(str(s), 0)) + 1
	var b := {}
	for s in full:
		b[str(s)] = int(b.get(str(s), 0)) + 1
	var keys := {}
	for k in a.keys():
		keys[k] = true
	for k in b.keys():
		keys[k] = true
	var kk: Array = keys.keys()
	kk.sort()
	for k in kk:
		if int(a.get(k, 0)) != int(b.get(k, 0)):
			print("DIFF %s solo=%d full=%d" % [k, int(a.get(k, 0)), int(b.get(k, 0))])
	print("DONE")
	quit()
