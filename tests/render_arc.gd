extends SceneTree
## Paint each of the nodes the arc probe hit with its own flat colour, so the band on the church shot
## is matched to one work by eye instead of by elimination.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/arc/"
const TAGS := {
	"w060": ["#e02828", "red"],
	"w000": ["#e028d0", "magenta"],
	"w171": ["#28d0e0", "cyan"],
	"Ground0": ["#28c028", "green"],
	"w106": ["#e0d028", "yellow"],
	"w013": ["#2848e0", "blue"],
	"w173": ["#e08028", "orange"],
}


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": true, "sat_ground": true,
			"sat_ground_slopes": true, "sat_ground_tile": 8.0})
	var root: Node3D = res.root
	get_root().add_child(root)
	for nm in TAGS:
		var n: Node = root.find_child(str(nm), true, false)
		if n == null:
			print("K missing %s" % nm)
			continue
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color.from_string(str(TAGS[nm][0]), Color.MAGENTA)
		for si in mi.mesh.get_surface_count():
			mi.set_surface_override_material(si, m)
		print("K %s = %s" % [nm, TAGS[nm][1]])
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -58.0, 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = false
	get_root().add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.42, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.62)
	e.ambient_light_energy = 0.75
	env.environment = e
	get_root().add_child(env)
	var cam := Camera3D.new()
	get_root().add_child(cam)
	cam.fov = 70.0
	cam.current = true
	cam.global_position = Vector3(-8.0, 6.0, 22.0)
	cam.look_at(Vector3(-0.3, 7.0, 0.0), Vector3.UP)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT + "k1_tagged.png")
	print("R shot k1_tagged")
	print("K done")
	quit()
