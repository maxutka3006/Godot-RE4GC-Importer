extends SceneTree
## The rig is posed now, but the cut camera shows an empty room. Is the body inside the camera, off
## to the side, or not drawn at all? One free camera looking at him answers it.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/pose5/"
const ANCHORS := {
	"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
	"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)},
}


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
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"sound": false, "room": false, "lights": false, "anchors": ANCHORS})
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
	ap.play("cuts")
	for i in 6:
		await process_frame
	ap.seek(2.0, true)
	await process_frame
	await process_frame
	for c in rn.get_node("Characters").get_children():
		var vis := 0
		var all := 0
		for m in c.find_children("*", "MeshInstance3D", true, false):
			all += 1
			if (m as MeshInstance3D).is_visible_in_tree():
				vis += 1
		print("V %s visible=%s in_tree=%s meshes=%d visible_meshes=%d" % [c.name,
				str((c as Node3D).visible), str((c as Node3D).is_visible_in_tree()), all, vis])
	var leon: Node3D = rn.get_node("Characters/pl0000")
	var body: Vector3 = leon.global_position
	var free := Camera3D.new()
	free.name = "FreeCam"
	world.add_child(free)
	free.fov = 40.0
	free.global_position = body + Vector3(2.2, 1.7, 2.6)
	free.look_at(body + Vector3(0, 1.0, 0), Vector3.UP)
	free.current = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "free_02.00.png")
	print("V saved free")
	var cam: Camera3D = null
	for n in rn.find_children("*", "Camera3D", true, false):
		if String(n.name).begins_with("Camera"):
			cam = n
			break
	cam.current = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "cut_02.00.png")
	print("V saved cut cam_dist=%.2f" % cam.global_position.distance_to(body))
	quit()
