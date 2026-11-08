extends SceneTree
## Hair solver check: builds r100s03, steps the chain and reports stability, then saves the frames
## the fringe is visible in.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/hair/"
const TIMES := [2.0, 7.5, 21.05, 39.5]


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "fog": false, "etc": false, "collision": false,
			"block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var hair: Node = rn.find_child("HairPendulum", true, false)
	print("H hair=%s links=%d" % [str(hair != null), (hair.links.size() if hair else 0)])
	if hair == null:
		quit()
		return
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	for t in TIMES:
		ap.seek(t, true)
		for f in 24:
			await process_frame
		var ls: Array = hair.links
		var bad := false
		var spd := 0.0
		var low := 1e9
		var high := -1e9
		for e in ls:
			var p: Vector3 = e["pos"]
			if is_nan(p.x) or is_nan(p.y) or is_nan(p.z):
				bad = true
			var s: Vector3 = e["speed"]
			spd = maxf(spd, s.length())
			low = minf(low, p.y)
			high = maxf(high, p.y)
		print("H t=%.2f nan=%s maxspeed=%.1f span=%.0f" % [t, str(bad), spd, high - low])
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "h_%04d.png" % int(round(t * 100)))
	quit()
