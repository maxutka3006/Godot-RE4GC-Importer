extends SceneTree
## The scene the "every model" toggle writes, rendered as one frame: a camera over the whole grid,
## so the archive can be seen in one look. Reads the .tscn the probe wrote, not the builder again.
var SRC := _env_or("SRC", "/home/user/workspace/frames/modelall/em10_all.tscn")
var OUT := _env_or("OUT", "/home/user/workspace/frames/modelall/em10_all.png")

var _f := 0


## The scene and the picture come from the environment, so the same probe renders any archive.
func _env_or(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return fallback if v.is_empty() else v


func _initialize() -> void:
	var ps: PackedScene = ResourceLoader.load(SRC)
	if ps == null:
		print("R no scene")
		quit()
		return
	var root: Node3D = ps.instantiate()
	get_root().add_child(root)
	var mi := 0
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for c in root.get_children():
		if c is MeshInstance3D:
			mi += 1
			var gp: Vector3 = (c as MeshInstance3D).position
			lo = lo.min(gp)
			hi = hi.max(gp)
	print("R models=%d grid=%s..%s" % [mi, str(lo), str(hi)])
	var mid := (lo + hi) * 0.5
	var span: float = max((hi - lo).x, (hi - lo).z)
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 4000.0
	get_root().add_child(cam)
	cam.look_at_from_position(mid + Vector3(0.0, span * 0.42, span * 0.72), mid, Vector3.UP)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.6
	sun.rotation_degrees = Vector3(-58.0, -35.0, 0.0)
	get_root().add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.10, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.44, 0.50)
	env.ambient_light_energy = 1.0
	we.environment = env
	get_root().add_child(we)
	process_frame.connect(_shot)
	process_frame.connect(func(): _f += 1)


func _shot() -> void:
	if _f < 3:
		return
	var img := get_root().get_viewport().get_texture().get_image()
	img.save_png(OUT)
	print("R saved %s %s" % [OUT, str(img.get_size())])
	quit()
