extends SceneTree
## Does r100's own SAT collision carry the ground the game stands on? Same reader as r101, but
## the mesh build is switched off so only the collision ground is exercised.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"build_meshes": false, "textures": false,
			"sat_ground": true, "sat_ground_slopes": true})
	print("G ok=%s err=%s" % [str(res.get("ok", false)), str(res.get("error", ""))])
	var s: Dictionary = res.get("stats", {})
	var parts: Array = []
	for k in s.keys():
		if str(k).begins_with("sat"):
			parts.append("%s=%s" % [str(k), str(s[k])])
	print("G %s" % " ".join(parts))
	var root: Node3D = res.get("root")
	if root != null:
		var g: Node = root.get_node_or_null("Ground0")
		print("G ground0=%s" % ("yes" if g != null else "no"))
		if g is MeshInstance3D:
			var m: Mesh = (g as MeshInstance3D).mesh
			if m != null:
				print("G box=%s" % str(m.get_aabb()))
	quit()
