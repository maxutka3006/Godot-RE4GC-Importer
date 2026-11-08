extends SceneTree
## One r100 camera, two ground slots from the room palette, so the road bed and the SAT floor
## can be compared with the same lighting.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/gtex/"

var vp: SubViewport
var cam: Camera3D


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.12, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.74, 0.80)
	e.ambient_light_energy = 1.1
	we.environment = e
	get_root().add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -42.0, 0.0)
	sun.light_energy = 1.7
	get_root().add_child(sun)

	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	cam = Camera3D.new()
	cam.fov = 64.0
	vp.add_child(cam)

	var st: Dictionary = SL.load_stage(PATH)
	var variants: Array = [["tex31", 31], ["tex27", 27]]
	for item in variants:
		var idx: int = int(item[1])
		var res: Dictionary = RS.build(st, {"textures": true, "room_works": true,
			"sat_ground": true, "sat_ground_slopes": true,
			"sat_ground_tex": idx, "sat_ground_tile": 4.0})
		if not res.get("ok", false):
			print("T %s build failed %s" % [str(item[0]), str(res.get("error", ""))])
			continue
		var root: Node3D = res["root"]
		vp.add_child(root)
		cam.position = Vector3(-47.3, 3.2, 16.2)
		cam.look_at(Vector3(-3.3, 0.8, -15.9), Vector3.UP)
		await process_frame
		await process_frame
		await process_frame
		var img: Image = vp.get_texture().get_image()
		if img == null:
			print("T %s no image" % str(item[0]))
		else:
			img.save_png(OUT + str(item[0]) + ".png")
			print("T %s saved %dx%d" % [str(item[0]), img.get_width(), img.get_height()])
		vp.remove_child(root)
		root.queue_free()
		await process_frame
	quit()
