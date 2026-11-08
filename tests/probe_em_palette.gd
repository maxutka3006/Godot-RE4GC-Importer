extends SceneTree
## The Ganado body the event uses (em10.drs record 440) with the palette the game pairs it with,
## plus its neighbours, so the fix can be judged on the model that actually appears in cut scenes.

const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const TP = preload("res://re4/TplTexture.gd")
const PL = preload("res://addons/re4_importer/plugin.gd")

const DRS := "/home/user/workspace/re4data/em/em10.drs"
const OUT := "/home/user/workspace/frames/empal.png"


func _initialize() -> void:
	var c: Dictionary = P.open_container(DRS)
	if not c.get("ok", false):
		print("V fail %s" % c.get("error", ""))
		quit()
		return
	var want := [440, 442, 256, 258, 351]
	# what the plugin now answers for each of them
	for b in want:
		var pi: int = PL.palette_index(c.entries, "em10", b)
		var tpl: PackedByteArray = PL.palette_data(c.entries, "em10", b)
		var texs: Array = TP.palette_textures(tpl) if not tpl.is_empty() else []
		print("V bin=%d tpl=%d bytes=%d texs=%d" % [b, pi, tpl.size(), texs.size()])
	var root := Node3D.new()
	for b in want:
		for e in c.entries:
			if e.tag != "BIN" or int(e.index) != b:
				continue
			var m: Dictionary = MB.parse(e.data)
			if not m.get("ok", false):
				continue
			var texs: Array = TP.palette_textures(PL.palette_data(c.entries, "em10", b))
			var mi := MeshInstance3D.new()
			mi.mesh = MB.to_array_mesh(m, {"textures": texs})
			mi.position = Vector3(float(want.find(b)) * 1.6, 0.0, 0.0)
			root.add_child(mi)
	get_root().add_child(root)
	var cam := Camera3D.new()
	cam.fov = 45.0
	var mid := Vector3(float(want.size() - 1) * 0.8, 1.0, 0.0)
	cam.look_at_from_position(mid + Vector3(0.0, 2.2, 7.0), mid, Vector3.UP)
	get_root().add_child(cam)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.6
	sun.rotation_degrees = Vector3(-40.0, -35.0, 0.0)
	get_root().add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.34, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.57, 0.62)
	env.environment.ambient_light_energy = 0.7
	get_root().add_child(env)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	img.save_png(OUT)
	print("V saved %s %s" % [OUT, str(img.get_size())])
	quit()
