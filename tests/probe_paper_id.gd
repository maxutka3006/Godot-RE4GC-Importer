extends SceneTree
## Which surface is the white sheet at the left of the last frame of the second cut? Every surface
## of the room gets a unique id colour, the frame is drawn once and the sheet's pixels are decoded
## back to mesh + surface. That surface's own world bounds say whether it really hangs in the air.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const T := 4.838
const BOX := Rect2i(110, 530, 90, 80)


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	ap.seek(T, true)
	for i in 3:
		await process_frame
	# id colours: index i -> (low byte, high byte, 0)
	var table: Dictionary = {}
	var idx := 1
	var meshes: Array = rr["root"].find_children("*", "MeshInstance3D", true, false)
	for mi in meshes:
		var m: MeshInstance3D = mi
		for si in m.mesh.get_surface_count():
			var c := Color8(idx & 255, (idx >> 8) & 255, 0)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = c
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.disable_receive_shadows = true
			m.set_surface_override_material(si, mat)
			table[idx] = {"name": String(m.name), "surf": si}
			idx += 1
	for ch in rn.find_children("*", "MeshInstance3D", true, false):
		if not meshes.has(ch):
			ch.visible = false
	var we: WorldEnvironment = rn.find_child("WorldEnvironment", true, false)
	if we != null and we.environment != null:
		we.environment.background_mode = Environment.BG_COLOR
		we.environment.background_color = Color(0, 0, 0)
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("/home/user/workspace/frames/sh2/id145.png")
	var ref: Image = Image.load_from_file("/home/user/workspace/frames/s5av/r0145.png")
	var tally: Dictionary = {}
	for y in range(BOX.position.y, BOX.position.y + BOX.size.y):
		for x in range(BOX.position.x, BOX.position.x + BOX.size.x):
			var rc := ref.get_pixel(x, y)
			var luma: float = 0.2126 * rc.r + 0.7152 * rc.g + 0.0722 * rc.b
			if luma < 0.55:
				continue
			var c := img.get_pixel(x, y)
			var i: int = int(round(c.r * 255.0)) + int(round(c.g * 255.0)) * 256
			if i <= 0:
				continue
			tally[i] = int(tally.get(i, 0)) + 1
	print("I meshes=%d surfaces=%d found=%d" % [meshes.size(), idx - 1, tally.size()])
	var keys: Array = tally.keys()
	keys.sort_custom(func(a, b): return tally[a] > tally[b])
	for k in keys.slice(0, 6):
		var e: Dictionary = table.get(k, {})
		print("I id=%d px=%d %s surf=%s" % [k, tally[k], str(e.get("name", "?")),
				str(e.get("surf", "?"))])
	quit()
