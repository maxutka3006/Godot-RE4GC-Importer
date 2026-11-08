extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd",
			{"characters": true})
	var root: Node3D = r["root"]
	get_root().add_child(root)
	var player: AnimationPlayer = r["player"]
	player.play("cuts")
	player.seek(0.0, true)
	await process_frame
	await process_frame
	print("cam pos=%s fwd=%s" % [str((root.get_node("Camera3D") as Camera3D).global_position.snapped(Vector3(0.01,0.01,0.01))),
			str(-(root.get_node("Camera3D") as Camera3D).global_transform.basis.z.snapped(Vector3(0.01,0.01,0.01)))])
	for nm0 in ["pl0000", "em1000"]:
		print("%s node pos=%s" % [nm0, str((root.get_node("Characters/" + nm0) as Node3D).global_position.snapped(Vector3(0.01,0.01,0.01)))])
	for nm in ["pl0000", "em1000"]:
		var ch: Node3D = root.get_node("Characters/" + nm)
		var bb := AABB()
		var first := true
		for mi in ch.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			var a: AABB = m.global_transform * m.mesh.get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		print("%s global aabb y %.2f..%.2f  size %.2f x %.2f x %.2f" % [nm, bb.position.y,
				bb.end.y, bb.size.x, bb.size.y, bb.size.z])
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.global_position = Vector3(-80.0, 1.4, -31.0)
	cam.look_at(Vector3(-82.6, 0.9, -33.0))
	cam.fov = 55.0
	cam.current = true
	for i in 10:
		await process_frame
	var img: Image = get_root().get_texture().get_image()
	img.save_png("res://../frames/dbg.png")
	print("saved dbg")
	quit()
