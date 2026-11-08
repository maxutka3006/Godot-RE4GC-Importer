extends SceneTree
## Does the fringe drift aside over the cut, the way the game's chain does once the body has been
## walking? Walks the cut frame by frame the way playback does (no seek jumps, so the drag stays
## continuous) and reports where the chain sits against the bones at 8.00 s.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const FPS := 29.97
const MM := 0.001


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var hair: Node = rn.find_child("HairPendulum", true, false)
	if hair == null or ap == null:
		print("P no hair")
		quit()
		return
	var sk: Skeleton3D = hair.skel
	ap.play("cuts")
	ap.pause()
	var n: int = int(round(8.0 * FPS))
	for f in n:
		ap.seek(float(f) / FPS, true)
		await process_frame
	var last: Dictionary = hair.links[hair.links.size() - 1]
	# the chain lives in millimetres, the bones in metres: convert before comparing
	var p: Vector3 = (last["pos"] as Vector3) * MM
	var b: Vector3 = sk.get_bone_global_pose(int(last["bone"])).origin
	var first: Dictionary = hair.links[0]
	var p0: Vector3 = (first["pos"] as Vector3) * MM
	var b0: Vector3 = sk.get_bone_global_pose(int(first["bone"])).origin
	print("P played %d frames, tip_from_bone=%.3f m, root_from_bone=%.3f m, wind_sin=%.3f" % [n, (p - b).length(), (p0 - b0).length(), hair.wind_sin])
	print("P tip_world=%.2f %.2f %.2f bone=%.2f %.2f %.2f" % [p.x, p.y, p.z, b.x, b.y, b.z])
	quit()
