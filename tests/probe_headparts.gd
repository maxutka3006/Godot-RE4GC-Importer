extends SceneTree
## Every candidate head mesh drawn on its own: ev0001 (the event's cutscene head), the archive head,
## the archive face and the hair. One closeup per mesh, everything else hidden, so the bearded one
## can be named instead of guessed.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/parts"
const WANT := ["ev0001", "head", "face", "hair", "ev0002"]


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
		print("P no root")
		quit()
		return
	world.add_child(rn)

	var body: Node3D = null
	for c in rn.get_children():
		if String(c.name).begins_with("pl0000"):
			body = c
	if body == null:
		print("P no pl0000")
		quit()
		return

	var all: Array = []
	for n in body.find_children("*", "MeshInstance3D", true, false):
		all.append(n)
	var target: MeshInstance3D = null
	for n in all:
		if String(n.name) == "ev0001":
			target = n
	# the global transform is only valid after a frame: before it the body still sits at the origin
	# and the camera ends up in empty space, which is what the first pass of this probe shot
	for i in 3:
		await process_frame
	print("P body at %s" % str(body.global_position))
	var box: AABB = (target as MeshInstance3D).global_transform * (target as MeshInstance3D).get_aabb()
	var c := box.get_center()
	print("P ev0001 box center=%.3f,%.3f,%.3f size=%.3f,%.3f,%.3f" % [c.x, c.y, c.z,
			box.size.x, box.size.y, box.size.z])

	var cam := Camera3D.new()
	cam.fov = 26.0
	world.add_child(cam)
	cam.global_position = c + Vector3(0.0, 0.02, maxf(box.size.y, box.size.x) * 2.4)
	cam.look_at(c, Vector3.UP)
	cam.current = true

	for want in WANT:
		var shown := 0
		for n in all:
			var mi := n as MeshInstance3D
			mi.visible = String(mi.name) == want
			if mi.visible:
				shown += 1
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png("%s/%s.png" % [OUT, want])
		print("P shot %s meshes=%d" % [want, shown])
	quit()
