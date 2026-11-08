extends SceneTree
## Does the fringe move while Leon stands? Seeks the 8th cut, then accumulates the tip link's path
## over 60 engine frames and prints the wind phase and the per-frame travel.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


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
		print("W no hair")
		quit()
		return
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	ap.seek(8.0, true)
	# the seek teleport moves the root about ninety metres in one tick; the guard puts the chain on
	# the bones there, and forty frames let the first swing die out before the path is accumulated
	for i in 40:
		await process_frame
	var n: int = hair.links.size()
	var prev: Vector3 = (hair.links[n - 1] as Dictionary)["pos"]
	var root0: Vector3 = (hair.links[0] as Dictionary)["pos"]
	var path := 0.0
	var big := 0.0
	var ws0: float = hair.wind_sin
	var rootpath := 0.0
	var root_prev: Vector3 = root0
	for f in 60:
		await process_frame
		var p: Vector3 = (hair.links[n - 1] as Dictionary)["pos"]
		path += (p - prev).length()
		big = maxf(big, (p - prev).length())
		prev = p
		var r: Vector3 = (hair.links[0] as Dictionary)["pos"]
		rootpath += (r - root_prev).length()
		root_prev = r
	var ws1: float = hair.wind_sin
	print("W tip_path=%.4f m, max_step=%.4f, root_path=%.4f, wind_sin %.3f -> %.3f" % [path, big, rootpath, ws0, ws1])
	print("W tip=%.3f %.3f %.3f" % [prev.x, prev.y, prev.z])
	quit()
