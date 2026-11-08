extends SceneTree
## What each ETC node actually is: a built mesh or the yellow fallback box. Prints the AABB size
## and whether any surface carries a texture, so a marker cannot pass for a model.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	var res: Dictionary = RS.build(st, {"textures": true, "etc_models": true})
	var room: Node3D = res.root
	var box := 0
	var real := 0
	var tex := 0
	var etc: Node = room.get_node_or_null("EtcModels")
	if etc == null:
		print("N no EtcModels node")
		quit()
		return
	for c in etc.get_children():
		if not (c is MeshInstance3D):
			continue
		var mi: MeshInstance3D = c
		var size: Vector3 = mi.mesh.get_aabb().size if mi.mesh != null else Vector3.ZERO
		var surfs: int = mi.mesh.get_surface_count() if mi.mesh != null else 0
		var has_tex := false
		for si in surfs:
			var mat: Material = mi.mesh.surface_get_material(si)
			if mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
				has_tex = true
		var is_box: bool = absf(size.x - 0.4) < 0.001 and absf(size.y - 2.0) < 0.001
		if is_box:
			box += 1
		else:
			real += 1
		if has_tex:
			tex += 1
		if not String(mi.name).begins_with("emi"):
			print("N %s size=(%.2f %.2f %.2f) surfs=%d tex=%s%s" % [
				mi.name, size.x, size.y, size.z, surfs, str(has_tex), "  <-- MARKER" if is_box else ""])
	print("N markers=%d real=%d textured=%d" % [box, real, tex])
	quit()
