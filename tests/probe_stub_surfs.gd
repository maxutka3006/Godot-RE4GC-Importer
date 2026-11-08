extends SceneTree
## Which room surfaces end up with the black shadow material (albedo alpha 0.55)? Prints the work
## name, the surface index and the surface box, so a flat quad at floor level (a real baked shadow)
## can be told apart from a vertical wall panel that just points at a filler palette slot.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const ROOM := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	_go()


func _go() -> void:
	var stage: Dictionary = SL.load_stage(ROOM, {})
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": false, "fog": false, "etc": false, "collision": false,
			"block": -1})
	if not rr.get("ok", false):
		print("Q fail %s" % str(rr.get("error", "")))
		quit()
		return
	var room: Node3D = rr["root"]
	var n := 0
	var flat := 0
	var walls := 0
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for si in mesh.get_surface_count():
			var mat: Material = mesh.surface_get_material(si)
			if mat == null or not (mat is StandardMaterial3D):
				continue
			var bm: StandardMaterial3D = mat
			if absf(bm.albedo_color.a - 0.55) > 0.01:
				continue
			var arr: Array = mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if v.size() == 0:
				continue
			var bb := AABB(v[0], Vector3.ZERO)
			for p in v:
				bb = bb.expand(p)
			var sz: Vector3 = bb.size
			var kind := "?"
			if sz.y < 0.05:
				kind = "flat"
				flat += 1
			else:
				kind = "wall"
				walls += 1
			print("Q node=%s surf=%d verts=%d size=(%.2f,%.2f,%.2f) y=%.2f..%.2f %s" % [
				mi.name, si, v.size(), sz.x, sz.y, sz.z, bb.position.y, bb.end.y, kind])
			n += 1
	print("Q total=%d flat=%d wall=%d" % [n, flat, walls])
	quit()
