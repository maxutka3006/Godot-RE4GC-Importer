extends SceneTree
## Who should cover the band the game puts Leon in on r101, and why nothing is drawn there.
## Lists every node whose world AABB overlaps the band with its scale, position and the number
## of triangles that actually land inside it, plus any node carrying a zero scale (the game
## hides model parts that way, so a work scaled to zero draws nothing).
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")

const PATH := "/home/user/workspace/re4data/St1/r101.das"
const X0 := -15.0
const X1 := -9.0
const Z0 := -4.0
const Z1 := 7.0


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var r: Dictionary = RS.build(st, {})
	var root: Node3D = r.root
	print("C placed=%d meshes=%d tris=%d" % [
		int(r.stats.get("placed", 0)), int(r.stats.get("meshes", 0)), int(r.stats.get("triangles", 0))])
	var zero := 0
	var hits: Array = []
	var total_inside := 0
	for n in root.get_children():
		for mi in n.get_children():
			if not (mi is MeshInstance3D):
				continue
			var m: Mesh = mi.mesh
			if m == null:
				continue
			var sc: Vector3 = mi.scale
			if absf(sc.x) < 0.001 or absf(sc.y) < 0.001 or absf(sc.z) < 0.001:
				zero += 1
				print("Z %s scale=%s pos=%s" % [mi.name, sc, mi.position])
			var ab: AABB = mi.global_transform * m.get_aabb()
			if ab.position.x > X1 or ab.position.x + ab.size.x < X0:
				continue
			if ab.position.z > Z1 or ab.position.z + ab.size.z < Z0:
				continue
			var inside := 0
			var g := 0
			var gt: Transform3D = mi.global_transform
			for s in m.get_surface_count():
				var arr: Array = m.surface_get_arrays(s)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx = arr[Mesh.ARRAY_INDEX]
				if idx == null or idx.size() == 0:
					for v in vs:
						var p: Vector3 = gt * v
						g += 1
						if p.x >= X0 and p.x <= X1 and p.z >= Z0 and p.z <= Z1:
							inside += 1
				else:
					var i := 0
					while i + 2 < idx.size():
						var a: Vector3 = gt * vs[idx[i]]
						var b: Vector3 = gt * vs[idx[i + 1]]
						var c: Vector3 = gt * vs[idx[i + 2]]
						var cen: Vector3 = (a + b + c) / 3.0
						g += 1
						if cen.x >= X0 and cen.x <= X1 and cen.z >= Z0 and cen.z <= Z1:
							inside += 1
						i += 3
			total_inside += inside
			hits.append([mi.name, ab, g, inside, sc, mi.position])
	print("C zero_scale=%d overlapping=%d inside_total=%d" % [zero, hits.size(), total_inside])
	for h in hits:
		var ab: AABB = h[1]
		print("H %s box=%.1fx%.1fx%.1f at (%.1f,%.1f,%.1f) tris=%d inside=%d scale=%s pos=%s" % [
			h[0], ab.size.x, ab.size.y, ab.size.z, ab.position.x, ab.position.y, ab.position.z,
			h[2], h[3], h[4], h[5]])
	quit()
