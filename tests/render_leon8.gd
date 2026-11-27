extends SceneTree
## Leon alone from eight sides. r100s03 builds the Ganado 6 mm from him, so every closeup so far had
## the Ganado's head drawn over Leon's: this one hides every body but pl0000 before shooting.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/leon8"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.17, 0.19)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 1.0
	env.environment = e
	world.add_child(env)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-40, 35, 0)
	dl.light_energy = 1.1
	world.add_child(dl)

	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	var rn: Node3D = res.get("root", null)
	if rn == null:
		print("L no root")
		quit()
		return
	world.add_child(rn)
	var body: Node3D = null
	for c in rn.get_children():
		var nm := String(c.name)
		if nm.begins_with("pl0000"):
			body = c
		else:
			for n in c.find_children("*", "MeshInstance3D", true, false):
				(n as MeshInstance3D).visible = false
			print("L hidden body %s" % nm)
	for i in 3:
		await process_frame

	var target: MeshInstance3D = null
	for n in body.find_children("*", "MeshInstance3D", true, false):
		if String(n.name) == "ev0001":
			target = n
	if target == null:
		print("L no ev0001")
		quit()
		return
	var box: AABB = (target as MeshInstance3D).global_transform * (target as MeshInstance3D).get_aabb()
	var c := box.get_center()
	var dist: float = maxf(box.size.y, box.size.x) * 2.4
	print("L head at %.3f,%.3f,%.3f size=%.3f,%.3f,%.3f" % [c.x, c.y, c.z,
			box.size.x, box.size.y, box.size.z])

	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 26.0
	cam.current = true
	for i in 8:
		var ang := deg_to_rad(i * 45.0)
		cam.global_position = c + Vector3(sin(ang) * dist, 0.03, cos(ang) * dist)
		cam.look_at(c, Vector3.UP)
		for f in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png("%s/v%02d.png" % [OUT, i])
		print("L shot %d deg" % (i * 45))
	quit()
