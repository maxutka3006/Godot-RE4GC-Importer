extends SceneTree

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const R101 := "/home/user/workspace/re4data/St1/r101.das"
const R100 := "/home/user/workspace/re4data/St1/r100.das"

func _box_of(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in n.get_children():
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var b: AABB = mi.transform * mi.mesh.get_aabb()
		if first:
			box = b
			first = false
		else:
			box = box.merge(b)
	return box

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(R101)
	var on: Dictionary = RS.build(st, {"textures": false, "sat_ground": true, "sat_ground_slopes": true})
	var off: Dictionary = RS.build(st, {"textures": false, "sat_ground": true, "sat_ground_slopes": false})
	print("A r101 slopes_on polys=%d tris=%d" % [int(on["stats"].get("sat_ground_polys", -1)), int(on["stats"].get("sat_ground_tris", -1))])
	print("A r101 slopes_off polys=%d tris=%d" % [int(off["stats"].get("sat_ground_polys", -1)), int(off["stats"].get("sat_ground_tris", -1))])
	for c in (on["root"] as Node3D).get_children():
		if str(c.name) == "SATGround":
			var b := _box_of(c)
			print("A ground box pos=(%.1f, %.1f, %.1f) size=%.1f x %.1f x %.1f" % [b.position.x, b.position.y, b.position.z, b.size.x, b.size.y, b.size.z])
	var st2: Dictionary = SL.load_stage(R100)
	var r100: Dictionary = RS.build(st2, {"textures": false, "block": -1})
	var n := 0
	for c in (r100["root"] as Node3D).get_children():
		for m in c.get_children():
			var mi := m as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var bb: AABB = mi.transform * mi.mesh.get_aabb()
			var wide: float = maxf(bb.size.x, bb.size.z)
			if wide < 20.0 or bb.size.y < 2.0:
				continue
			n += 1
			if n <= 12:
				print("T %s %.1f x %.1f x %.1f at (%.1f, %.1f, %.1f) y=%.1f..%.1f" % [mi.name, bb.size.x, bb.size.y, bb.size.z, bb.position.x, bb.position.y, bb.position.z, bb.position.y, bb.position.y + bb.size.y])
	print("T terrain candidates=%d" % n)
	quit()
