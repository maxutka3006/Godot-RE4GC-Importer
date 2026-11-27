extends SceneTree
## One shot per model of a written "every model" scene, so a contact sheet can be laid out from it.
## The camera frames each model by its own AABB: a 0.2 m prop and a 1.8 m body both fill the frame.
const DEF_SRC := "/home/user/workspace/frames/modelall/pl00_all.tscn"
const DEF_OUT := "/home/user/workspace/frames/sheet/m"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var src := _env_or("SRC", DEF_SRC)
	var out := _env_or("OUT", DEF_OUT)
	var ps: PackedScene = ResourceLoader.load(src)
	if ps == null:
		print("S no scene %s" % src)
		quit()
		return
	var root: Node3D = ps.instantiate()
	get_root().add_child(root)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.13, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.57, 0.62)
	env.ambient_light_energy = 1.25
	we.environment = env
	get_root().add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.9
	sun.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	get_root().add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 45.0
	cam.far = 4000.0
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	get_root().add_child(cam)
	var items: Array = []
	for c in root.get_children():
		if c is MeshInstance3D:
			items.append(c)
	for i in items.size():
		var mi: MeshInstance3D = items[i]
		# one model per frame: the rest of the grid stays in the scene and would crowd a prop shot
		for o in items:
			(o as MeshInstance3D).visible = o == mi
		var g: AABB = mi.global_transform * mi.get_aabb()
		var center := g.get_center()
		var radius: float = max(g.size.length() * 0.5, 0.12)
		var d: float = radius / sin(deg_to_rad(cam.fov * 0.5)) * 1.12
		var dir := Vector3(0.55, 0.30, 1.0).normalized()
		cam.look_at_from_position(center + dir * d, center, Vector3.UP)
		cam.current = true
		await process_frame
		await process_frame
		var img := get_root().get_viewport().get_texture().get_image()
		img.save_png("%s%02d.png" % [out, i])
		@warning_ignore("integer_division")
		print("S %02d %s tris=%d size=(%.2f %.2f %.2f)" % [i, mi.name,
			mi.mesh.get_faces().size() / 3, g.size.x, g.size.y, g.size.z])
	quit()


func _env_or(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return fallback if v.is_empty() else v
