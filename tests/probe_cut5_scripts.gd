extends SceneTree
## The fifth cut with the room's script-placed models on. The frames sent before were built with
## script_models=false, so any villager the room script puts by the fireplace was simply not there,
## while the event's own em1000 (the one lying over the table) was. Prints the room's child groups
## and any model node so the difference is checkable by name.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/cut5s/"
const TIMES := [10.05, 12.412, 14.77]


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "face_morphs": true,
			"hair": true, "coat": false, "filters": false, "sound": false, "weapon": true,
			"holster": false, "room": false, "lights": false,
			"anchors": EI.event_anchors("r100s03")})
	if not res.get("ok", false):
		print("S fail ", res.get("error", ""))
		return
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": true, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	if not rr.get("ok", true):
		print("S room fail ", rr.get("error", ""))
		return
	var room: Node3D = rr["root"]
	room.name = "Room_r100"
	rn.add_child(room)
	print("S room_children=%d" % room.get_child_count())
	for c in room.get_children():
		print("S child %s kids=%d" % [c.name, c.get_child_count()])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	for t in TIMES:
		ap.seek(float(t), true)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(OUT + "t%.2f.png" % float(t))
		print("S saved %.2f" % float(t))
	print("S done")
