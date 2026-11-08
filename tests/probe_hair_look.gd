extends SceneTree
## Hair look: the same frame with the material as imported, with a specular term, with a higher
## alpha scissor and with both. The fringe reads as one flat cap, and the only material knobs left
## are specular (SPECULAR_DISABLED in MeshBuilder) and the scissor threshold from alpha_ref.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/hair7/"
const T := 8.0
const FPS := 29.97


func _initialize() -> void:
	_go()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(path)


func _apply(mesh: MeshInstance3D, mode: String) -> void:
	for i in mesh.mesh.get_surface_count():
		var m: Material = mesh.mesh.surface_get_material(i)
		if m == null or not (m is BaseMaterial3D):
			continue
		var bm: BaseMaterial3D = (m as BaseMaterial3D).duplicate()
		if mode == "spec" or mode == "both":
			bm.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
			bm.roughness = 0.35
			bm.metallic_specular = 0.5
		if mode == "scissor" or mode == "both":
			if bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				bm.alpha_scissor_threshold = 0.5
		mesh.mesh.surface_set_material(i, bm)


func _go() -> void:
	root.size = Vector2i(1152, 648)
	DirAccess.make_dir_recursive_absolute(OUT)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	if not ev.get("ok", true):
		print("L build failed %s" % str(ev.get("error", "")))
		quit()
		return
	var scene: Node = ev["root"]
	root.add_child(scene)
	var ap: AnimationPlayer = ev["player"]
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	var hair: Node = scene.find_child("hair", true, false)
	if hair == null:
		print("L no hair node")
		quit()
		return
	print("L hair node=%s surfs=%d" % [hair.name, (hair as MeshInstance3D).mesh.get_surface_count()])
	for mode in ["base", "spec", "scissor", "both"]:
		# rebuild the materials from the imported ones every time, so the variants do not stack
		var fresh: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
		var s2: Node = fresh["root"]
		root.remove_child(scene)
		scene.queue_free()
		scene = s2
		root.add_child(scene)
		ap = fresh["player"]
		ap.play("cuts")
		ap.pause()
		for i in 4:
			await process_frame
		var h: MeshInstance3D = scene.find_child("hair", true, false)
		_apply(h, mode)
		ap.seek(T, true)
		for i in 6:
			await process_frame
		var mm: Material = h.mesh.surface_get_material(0)
		if mm is BaseMaterial3D:
			var b: BaseMaterial3D = mm
			print("L %s spec=%d rough=%.2f met_spec=%.2f scissor=%.2f" % [
				mode, b.specular_mode, b.roughness, b.metallic_specular, b.alpha_scissor_threshold])
		await _shot(OUT + mode + "_0800.png")
		print("L shot %s" % mode)
	print("L done")
	quit()
