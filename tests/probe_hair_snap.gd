extends SceneTree
## The teleport guard in action: the chain is put back on the animated bones after a seek instead
## of being dragged metres away. Renders the same moments the old solver was rendered at.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/hair2/"
const TIMES := [2.0, 7.5, 8.0]


func _initialize() -> void:
	_go()


func _dist(hair: Node) -> float:
	var sk: Skeleton3D = hair.skel
	var m := 0.0
	for e in hair.links:
		var p: Vector3 = (e["pos"] as Vector3) * 0.001
		var b: Vector3 = sk.get_bone_global_pose(int(e["bone"])).origin
		m = maxf(m, (p - b).length())
	return m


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
		print("S no hair")
		quit()
		return
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	for t in TIMES:
		ap.seek(t, true)
		for i in 2:
			await process_frame
		var d0: float = _dist(hair)
		for i in 28:
			await process_frame
		print("S t=%.2f dist_after_seek=%.3f settled=%.3f" % [t, d0, _dist(hair)])
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "n_%04d.png" % int(round(t * 100)))
	quit()
