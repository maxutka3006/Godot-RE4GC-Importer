extends SceneTree
## Do the four leonHairAt spheres ever touch the hair chain? Builds r100s03, seeks the 4th cut,
## lets the pendulum settle and counts the links the collision pass flagged, frame by frame.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var hair: Node = rn.find_child("HairPendulum", true, false)
	if hair == null:
		print("H no hair")
		quit()
		return
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	ap.seek(8.0, true)
	var total := 0
	for f in 40:
		await process_frame
		var hits := 0
		for e in hair.links:
			if int(e.get("hit", 0)) != 0:
				hits += 1
		total += hits
		if f % 10 == 0 or f == 39:
			print("H f=%d hits=%d of %d" % [f, hits, hair.links.size()])
	print("H total_hits=%d links=%d" % [total, hair.links.size()])
	var lowest := 9e9
	var lowest_i := -1
	for i in hair.links.size():
		var p: Vector3 = (hair.links[i] as Dictionary)["pos"]
		if p.y < lowest:
			lowest = p.y
			lowest_i = i
	print("H lowest_link=%d y=%.3f" % [lowest_i, lowest])
	print("H done")
	quit()
