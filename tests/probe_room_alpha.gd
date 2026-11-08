extends SceneTree
## The triangle counts match the reference (109 867 here, 102 436 in the glTF), so the level is
## built but not drawn. The suspect is the alpha scissor: every GX intensity texture decodes with
## alpha = intensity, and a scissored material cuts out whatever the texture leaves dark.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const RL = preload("res://re4/Re4Light.gd")

const DAS := "res://../re4data/St1/r100.das"
const OUT := "res://../frames/"


func _shot(name: String) -> void:
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("SHOT ", name)


func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out


func _cover(img: Image, bg: Color) -> int:
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b) > 0.02:
				n += 1
	return n


func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.current = true
	cam.near = 0.05
	cam.fov = 60.0

	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var room: Node3D = res["root"]
	room.rotation_degrees.y = -90.0
	world.add_child(room)

	var c := Vector3(-10.4, 2.0, -22.6)
	cam.look_at_from_position(c + Vector3(0, 420, 1), c, Vector3.FORWARD)
	cam.far = 2000.0
	await _shot("alpha_before")
	var before: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT + "alpha_before.png"))
	var bg: Color = before.get_pixel(4, 4)
	print("COVER before=%d bg=%s" % [_cover(before, bg), str(bg)])

	var scissored := 0
	var total := 0
	for mi in _meshes(room):
		var m: Mesh = (mi as MeshInstance3D).mesh
		for si in m.get_surface_count():
			total += 1
			var mat: Material = (mi as MeshInstance3D).get_active_material(si)
			if mat is StandardMaterial3D:
				var sm := mat as StandardMaterial3D
				if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					scissored += 1
				var d := sm.duplicate() as StandardMaterial3D
				d.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				(mi as MeshInstance3D).set_surface_override_material(si, d)
	print("SURF total=%d scissored=%d" % [total, scissored])
	await _shot("alpha_after")
	var after: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT + "alpha_after.png"))
	print("COVER after=%d" % _cover(after, bg))
	quit()
