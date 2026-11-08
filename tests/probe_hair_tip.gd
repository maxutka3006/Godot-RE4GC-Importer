extends SceneTree
## Fringe tilt check: the swing angle each link actually holds against the cone the game allows
## (pendulum.cpp:359-402, MAXANG per link = leonHairMax). A link sitting at its limit means the
## pose is set by the cone, not by gravity or wind; a link far below it means the cone is loose.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const TIMES := [2.0, 8.0]
const CHAIN := [65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85]
const UP := [-1, 0, 1, -1, 3, -1, 5, -1, 7, -1, 9, -1, 11, -1, 13, -1, 15, -1, 17, -1, 19]
const MAXANG := [0.4, 0.5, 0.6, 0.4, 0.5, 0.4, 0.5, 0.3, 0.3, 0.15, 0.15, 0.15, 0.15, 0.15, 0.15,
		0.3, 0.3, 0.4, 0.5, 0.4, 0.5]


func _initialize() -> void:
	_go()


func _report(hair: Node, t: float) -> void:
	var sk: Skeleton3D = hair.skel
	var links: Array = hair.links
	var head_xf: Transform3D = sk.get_bone_global_pose(int(hair.bone_head))
	var pos: Array = []
	var world: Array = []
	var base: Array = []
	for i in links.size():
		var e: Dictionary = links[i]
		var p: int = UP[i]
		var b: int = e["bone"]
		var bs: Basis
		var wp: Vector3
		if p < 0:
			var rest: Transform3D = sk.get_bone_rest(b)
			bs = head_xf.basis * rest.basis
			wp = (head_xf.origin + head_xf.basis * rest.origin) / 0.001
		else:
			bs = (base[p] as Basis) * sk.get_bone_rest(b).basis
			wp = pos[p]
		base.append(bs)
		world.append(wp)
		pos.append(e["pos"])
	var at_limit := 0
	var soft := 0
	for i in links.size():
		var e: Dictionary = links[i]
		var a_dir: Vector3 = ((base[i] as Basis) * (e["axis"] as Vector3)).normalized()
		var b_dir: Vector3 = (pos[i] as Vector3) - (world[i] as Vector3)
		var d: float = b_dir.length()
		var ang: float = 0.0
		if d > 0.0001:
			ang = acos(clampf(a_dir.dot(b_dir / d), -1.0, 1.0)) * 57.2958
		var lim: float = float(MAXANG[i]) * 57.2958
		var ratio: float = ang / lim if lim > 0.01 else 0.0
		if ratio >= 0.98:
			at_limit += 1
		elif ratio <= 0.5:
			soft += 1
		print("P t=%.2f i=%02d bone=%d ang=%5.1f lim=%5.1f ratio=%.2f" % [t, i, int(e["bone"]), ang, lim, ratio])
	for i in [2, 4, 6, 8, 10, 12, 14, 16, 18, 20]:
		var tp: Vector3 = (pos[i] as Vector3) * 0.001
		print("P t=%.2f tip i=%02d (%.3f, %.3f, %.3f)" % [t, i, tp.x, tp.y, tp.z])
	print("P t=%.2f at_limit=%d soft=%d wind_sin=%.2f" % [t, at_limit, soft, float(hair.wind_sin)])


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var hair: Node = rn.find_child("HairPendulum", true, false)
	if hair == null:
		print("P no hair")
		quit()
		return
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	for t in TIMES:
		ap.seek(t, true)
		for i in 30:
			await process_frame
		_report(hair, t)
	quit()
