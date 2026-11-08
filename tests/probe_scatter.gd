extends SceneTree
## The room reads as pieces scattered in a flat horizontal heap. Two suspects: the rotation order
## of a record (the game's RotMatrix is Rz*Ry*Rx, see src/game/math_sub.cpp:2) and the positions
## themselves. This dumps the raw angles/positions and compares the basis the importer builds now
## (Basis.from_euler YXZ) with an explicit Rz*Ry*Rx.
const SL = preload("res://re4/StageLoader.gd")

func _initialize() -> void:
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
	var smds: Array = []
	for sm in st.get("smds", []):
		smds.append(sm)
	if smds.is_empty():
		for block in st.get("blocks", []):
			smds.append(block["smd"])
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	var n := 0
	var nz_ang := 0
	var nz_scale := 0
	var rows: Array = []
	for sm in smds:
		for w in sm.get("works", []):
			if int(w["work_no"]) == SL.WORK_NO_UNUSED:
				continue
			n += 1
			var p: Vector3 = (w["pos"] as Vector3) * 0.001
			var a3: Vector3 = w["ang"]
			var s3: Vector3 = w["scale"]
			if absf(a3.x) + absf(a3.y) + absf(a3.z) > 0.001:
				nz_ang += 1
			if absf(s3.x - 1.0) + absf(s3.y - 1.0) + absf(s3.z - 1.0) > 0.001:
				nz_scale += 1
			lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
			hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
			if rows.size() < 10:
				rows.append([int(w["index"]), p, a3, s3])
	print("SPREAD works=%d rotated=%d scaled=%d lo=%s hi=%s span=%s" % [n, nz_ang, nz_scale, lo, hi, hi - lo])
	for r in rows:
		print("W%03d pos=%s ang=%s scale=%s" % [r[0], r[1], r[2], r[3]])
	# the game's convention: Rz * Ry * Rx (X first)
	var test := Vector3(0.3, -0.7, 1.1)
	var rx := Basis(Vector3.RIGHT, test.x)
	var ry := Basis(Vector3.UP, test.y)
	var rz := Basis(Vector3.BACK, test.z)
	var game := rz * ry * rx
	var cur: Basis = Basis.from_euler(test, EULER_ORDER_YXZ)
	var e_xyz: Basis = Basis.from_euler(test, EULER_ORDER_XYZ)
	print("CMP game_xy_axes=%s game_to_yxz=%s game_to_xyz=%s" % [
			game.x, (game.inverse() * cur).get_euler(), (game.inverse() * e_xyz).get_euler()])
	quit()
