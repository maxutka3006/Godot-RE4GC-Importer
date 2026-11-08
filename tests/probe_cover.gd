extends SceneTree
## Which imported meshes cover the spot the game stands Leon on in room 101?
## The debug HUD prints P[-9700, 0, 1963], so the point is (-9.7, 0.0, 1.963) in the room's own
## units. The previous counter walked stage["blocks"] before RS.build had filled it and measured
## nothing, so this one walks the built node tree instead: every MeshInstance3D carries its work
## name, and an AABB in world units says whether the point is inside it.
## Both z signs are tested, because a mirrored room would put the point at z = -1.963.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": true})
	var root: Node3D = res["root"]
	var meshes: Array = []
	_collect(root, meshes)
	var stats: Dictionary = res["stats"]
	print("C meshes=%d tris=%d placed=%d errors=%d" % [
		meshes.size(), int(stats["triangles"]), int(stats["placed"]), stats["errors"].size()])

	var low := 0
	for mi in meshes:
		var bb: AABB = mi.transform * mi.get_aabb()
		if bb.position.y < 0.6 and bb.size.x > 1.0 and bb.size.z > 1.0:
			low += 1
	print("C low meshes (y<0.6, 1m+ wide)=%d" % low)

	for pz in [1.963, -1.963]:
		var hits: Array = []
		var near: Array = []
		for mi in meshes:
			var bb: AABB = mi.transform * mi.get_aabb()
			var inside: bool = (-9.7 >= bb.position.x and -9.7 <= bb.end.x
				and pz >= bb.position.z and pz <= bb.end.z)
			var dx: float = maxf(0.0, maxf(bb.position.x - (-9.7), (-9.7) - bb.end.x))
			var dz: float = maxf(0.0, maxf(bb.position.z - pz, pz - bb.end.z))
			if inside:
				hits.append({"n": String(mi.name), "bb": bb})
			elif dx < 8.0 and dz < 8.0:
				near.append({"n": String(mi.name), "bb": bb})
		print("P point (-9.7, %.3f) covered=%d near=%d" % [pz, hits.size(), near.size()])
		for e in hits.slice(0, 12):
			_show(e)
		for e in near.slice(0, 8):
			_show(e)
	quit()


func _show(e: Dictionary) -> void:
	var bb: AABB = e["bb"]
	print("  W %s  y=%.2f..%.2f  x=%.2f..%.2f  z=%.2f..%.2f  size=%.1fx%.1fx%.1f" % [
		e["n"], bb.position.y, bb.end.y, bb.position.x, bb.end.x,
		bb.position.z, bb.end.z, bb.size.x, bb.size.y, bb.size.z])


func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)
