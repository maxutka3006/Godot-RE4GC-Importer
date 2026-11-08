extends SceneTree
## Is Leon where the room script puts him now? Prints the node and the head on screen, then shoots the
## cut camera at 0,00 and 2,00 s plus a free view of the room so the spot itself can be judged.
const EI = preload("res://re4/EvdImporter.gd")
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/place/"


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
	var anchors: Dictionary = EI.event_anchors("r100s03")
	print("P anchors pl=%s em=%s" % [str(anchors["pl0000"]["pos"]), str(anchors["em1000"]["pos"])])
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"sound": false, "room": false, "lights": false, "anchors": anchors})
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	var room: Node3D = rr["root"]
	room.name = "Room_r100"
	rn.add_child(room)
	var ap: AnimationPlayer = null
	for n in rn.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	var cam: Camera3D = null
	for n in rn.find_children("*", "Camera3D", true, false):
		if String(n.name).begins_with("Camera"):
			cam = n
			break
	var pl: Node3D = rn.get_node_or_null("Characters/pl0000")
	var em: Node3D = rn.get_node_or_null("Characters/em1000")
	ap.play("cuts")
	for i in 6:
		await process_frame
	for t in [0.0, 2.0, 4.8]:
		ap.seek(t, true)
		await process_frame
		await process_frame
		cam.current = true
		var head: Vector3 = pl.global_position + Vector3(0, 1.6, 0)
		var scr: Vector2 = cam.unproject_position(head)
		print("P t=%.2f pl=%s yaw=%.1f em=%s cam=%s head_px=%s behind=%s" % [t,
				str(pl.position.snapped(Vector3.ONE * 0.01)), rad_to_deg(pl.rotation.y),
				str(em.position.snapped(Vector3.ONE * 0.01)),
				str(cam.global_position.snapped(Vector3.ONE * 0.01)), str(scr.snapped(Vector2.ONE)),
				str(cam.is_position_behind(head))])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT + "c_%05.2f.png" % t)
		print("P saved %.2f" % t)
	ap.seek(2.0, true)
	await process_frame
	await process_frame
	var free := Camera3D.new()
	free.name = "FreeCam"
	world.add_child(free)
	free.fov = 55.0
	free.global_position = pl.global_position + Vector3(0.2, 2.3, -4.2)
	free.look_at(pl.global_position + Vector3(0, 1.2, 0), Vector3.UP)
	free.current = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "free_02.00.png")
	print("P saved free")
	quit()
