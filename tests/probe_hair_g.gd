extends SceneTree
## The same frame with three gravity scales: the rest pose (0.0), the old compromise (0.15) and the
## game value from pl_cloth.cpp (1.0).
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/hairg/"
const T := 7.5
const GS := [0.0, 0.15, 1.0]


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
	if hair == null:
		quit()
		return
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	for g in GS:
		hair.prepare()
		hair.gravity_scale = g
		hair.set("primed", false)
		hair.set("acc", 0.0)
		ap.seek(T, true)
		for f in 30:
			await process_frame
		var ls: Array = hair.links
		var low := 1e9
		var high := -1e9
		var spd := 0.0
		for e in ls:
			var p: Vector3 = e["pos"]
			low = minf(low, p.y)
			high = maxf(high, p.y)
			spd = maxf(spd, (e["speed"] as Vector3).length())
		print("G g=%.2f span=%.0f maxspeed=%.2f" % [g, high - low, spd])
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "g_%03d.png" % int(round(g * 100)))
	quit()
