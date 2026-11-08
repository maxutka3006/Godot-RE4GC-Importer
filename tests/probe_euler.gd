extends SceneTree
## The game builds its model matrix with RotMatrix = Rz * Ry * Rx (src/game/math_sub.cpp:2 and the
## comment above RotMatrix). The importer uses Basis.from_euler(ang, EULER_ORDER_YXZ), which was a
## guess. This measures, for all six Godot orders, how far each is from the game's product, both on
## a synthetic angle and on real records of r100.
const SL = preload("res://re4/StageLoader.gd")

func _game_basis(a: Vector3) -> Basis:
	return Basis(Vector3.BACK, a.z) * Basis(Vector3.UP, a.y) * Basis(Vector3.RIGHT, a.x)

func _deg_diff(a: Basis, b: Basis) -> float:
	var q: Quaternion = (a.inverse() * b).get_rotation_quaternion()
	return rad_to_deg(q.get_angle())

func _initialize() -> void:
	var orders := {
		"XYZ": EULER_ORDER_XYZ, "XZY": EULER_ORDER_XZY, "YXZ": EULER_ORDER_YXZ,
		"YZX": EULER_ORDER_YZX, "ZXY": EULER_ORDER_ZXY, "ZYX": EULER_ORDER_ZYX,
	}
	var test := Vector3(0.3, -0.7, 1.1)
	var g := _game_basis(test)
	for k in orders:
		var b: Basis = Basis.from_euler(test, orders[k])
		print("ORD %-3s diff=%.3f deg" % [k, _deg_diff(g, b)])
	# real records: how far the current YXZ guess is from the game formula
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
	var rows: Array = []
	for block in st.get("blocks", []):
		for w in block["smd"]["works"]:
			if int(w["work_no"]) == SL.WORK_NO_UNUSED:
				continue
			rows.append(w["ang"])
	var worst := 0.0
	var sum := 0.0
	var n := 0
	var straight := 0
	for a3 in rows:
		var gg := _game_basis(a3)
		var cur: Basis = Basis.from_euler(a3, EULER_ORDER_YXZ)
		var d := _deg_diff(gg, cur)
		worst = maxf(worst, d)
		sum += d
		n += 1
		if d < 0.01:
			straight += 1
	print("REAL n=%d worst=%.2f mean=%.2f exact=%d" % [n, worst, sum / maxf(1.0, n), straight])
	quit()
