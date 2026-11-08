extends SceneTree
## The event assembled the way the plugin does it: room r100 attached from the dump, lights on, the
## characters on their anchors, the cut camera. Two frames, 2.00 s and 4.84 s.
const EI = preload("res://re4/EvdImporter.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const DAS := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/roomch"

var ap: AnimationPlayer


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(1152, 648)
	DirAccess.make_dir_recursive_absolute(OUT)
	var stage: Dictionary = SL.load_stage(DAS)
	print("Q stage=%s" % str(stage.get("ok", false)))
	var build := {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "light_shadows": false,
			"fog": false, "etc": false, "collision": false, "block": -1}
	var rs: Dictionary = RS.build(stage, build)
	print("Q room=%s placed=%d tris=%d" % [str(rs.get("ok", false)),
			int(rs.stats.placed), int(rs.stats.triangles)])
	var room: Node3D = rs["root"]
	room.name = "Room_r100"
	root.add_child(room)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var opts := {"characters": true, "face_morphs": false, "hair": true, "coat": false,
			"filters": false, "sound": false, "weapon": true, "holster": false,
			"anchors": {
				"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
				"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}}
	var res: Dictionary = imp.build_event_scene(EVD, opts)
	var ev: Node3D = res["root"]
	ap = res["player"]
	root.add_child(ev)
	var cam: Camera3D = null
	for c in ev.get_children():
		if c is Camera3D:
			cam = c
	if cam != null:
		cam.current = true
	await _shot("rc_2.00.png", 2.0)
	await _shot("rc_4.84.png", 4.84)
	quit(0)


func _shot(fname: String, t: float) -> void:
	ap.play("cuts")
	ap.seek(t, true)
	ap.pause()
	for i in range(6):
		await process_frame
	root.get_texture().get_image().save_png(OUT + "/" + fname)
	print("Q saved %s" % fname)
