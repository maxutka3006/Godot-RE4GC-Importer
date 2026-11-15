extends SceneTree
## The 5th frame of cut 1 of r120s00 — the shot where the two cops are already in the front seats.
## Rendered to check the glass blend fix in Re4Stage._smx_apply: the cabin has to show through the
## windshield instead of the opaque slabs that filled the frame before.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const ROOM := "/home/user/workspace/re4data/St1/r120.das"
const OUT := "/home/user/workspace/frames/r120cut1/"
const FOV_SCALE := 0.752
const CUT1_START := 19.0
const FPS := 29.97
const FRAME := 4


func _initialize() -> void:
	_go()


func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


func _sky(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.33, 0.43, 0.60)
	psm.sky_horizon_color = Color(0.70, 0.73, 0.76)
	psm.ground_horizon_color = Color(0.55, 0.54, 0.50)
	psm.ground_bottom_color = Color(0.16, 0.15, 0.14)
	sky.sky_material = psm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	world.add_child(we)


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	_sky(world)

	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": true, "texrender_cuts": "0,2,6", "sound": false})
	print("C event ok=", ev.get("ok", false))
	for e in imp.errors:
		print("C err ", e)
	var rn: Node3D = ev["root"]
	world.add_child(rn)

	var st = SL.load_stage(ROOM)
	var rr = RS.build(st, {"build_meshes": true, "textures": true,
			"empty_grey": false, "script_models": true, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	print("C room stats=", rr.get("stats", {}))
	rn.add_child(rr["root"])

	var meshes: Array = []
	_collect(rr["root"], meshes)
	var blended := 0
	var scissored := 0
	for mi in meshes:
		var mc = mi.mesh
		if mc == null:
			continue
		for si in mc.get_surface_count():
			var m: Material = mi.get_surface_override_material(si)
			if m == null:
				m = mc.surface_get_material(si)
			if m is BaseMaterial3D:
				var bm: BaseMaterial3D = m as BaseMaterial3D
				if bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
					blended += 1
				elif bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
					scissored += 1
	print("C blended=", blended, " scissored=", scissored, " meshes=", meshes.size())

	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var t: float = CUT1_START + float(FRAME) / FPS
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(t, true)
	ap.speed_scale = 0.0
	await process_frame
	cam.fov = cam.fov * FOV_SCALE
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(OUT + "cut1_f005.png")
	print("C shot cut1_f005 t=%.4f fov=%.2f" % [t, cam.fov])
	quit()
