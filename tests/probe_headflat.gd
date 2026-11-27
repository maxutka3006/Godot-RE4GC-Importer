extends SceneTree
## The head's silhouette with the texture taken away: a flat grey material shows the geometry and
## nothing else. A narrow jaw and a small nose mean the mesh is Leon's and only its UVs land in the
## wrong part of the atlas; a heavy brow and a broad chin mean the mesh itself is another body's.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/flat"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.10, 0.12)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 1.0
	env.environment = e
	world.add_child(env)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-35, 40, 0)
	dl.light_energy = 1.2
	world.add_child(dl)

	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	var rn: Node3D = res.get("root", null)
	if rn == null:
		print("N no root")
		quit()
		return
	world.add_child(rn)
	for i in 3:
		await process_frame

	var body: Node3D = null
	for c in rn.get_children():
		if String(c.name).begins_with("pl0000"):
			body = c
	if body == null:
		print("N no pl0000")
		quit()
		return

	var flat := StandardMaterial3D.new()
	flat.albedo_color = Color(0.72, 0.70, 0.68)
	flat.roughness = 0.9
	var keep := ["head", "ev0001", "face", "ev0002"]
	var target: MeshInstance3D = null
	var all: Array = []
	for n in body.find_children("*", "MeshInstance3D", true, false):
		all.append(n)
		var mi := n as MeshInstance3D
		if String(mi.name) == "head" and target == null:
			target = mi
		for si in mi.mesh.get_surface_count():
			if String(mi.name) in keep:
				mi.set_surface_override_material(si, flat)
	for n in all:
		var mi := n as MeshInstance3D
		mi.visible = String(mi.name) in keep
		if String(mi.name) == "face":
			mi.visible = false
	print("N flat on %s" % str(keep))
	var box: AABB = (target as MeshInstance3D).global_transform * (target as MeshInstance3D).get_aabb()
	var c := box.get_center()
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 26.0
	cam.current = true
	for a in [0.0, 40.0, 90.0]:
		var r := deg_to_rad(a)
		cam.global_position = c + Vector3(sin(r) * 0.55, 0.02, cos(r) * 0.55)
		cam.look_at(c, Vector3.UP)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png("%s/flat_%03d.png" % [OUT, int(a)])
		print("N shot %d" % int(a))
	quit()
