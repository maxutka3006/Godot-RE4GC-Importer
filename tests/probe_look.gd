extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd", {"characters": true})
	var root: Node3D = r["root"]
	get_root().add_child(root)
	var player: AnimationPlayer = r["player"]
	player.play("cuts")
	player.seek(0.0, true)
	await process_frame
	await process_frame
	var ch: Node3D = root.get_node("Characters/pl0000")
	var sk: Skeleton3D = ch.get_node("Skeleton3D")
	var hips: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
	print("hips=", hips)
	var meshes := 0
	for n in ch.get_children():
		if n is MeshInstance3D:
			meshes += 1
			print("  mesh ", n.name, " surf=", (n.mesh as Mesh).get_surface_count() if n.mesh else -1,
					" aabb=", (n as MeshInstance3D).get_aabb())
		elif n is Skeleton3D:
			print("  skeleton ", n.name, " children=", n.get_child_count())
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = 45.0
	cam.near = 0.05
	cam.far = 200.0
	cam.global_position = hips + Vector3(2.0, 0.2, 2.0)
	cam.look_at(hips, Vector3.UP)
	await process_frame
	await process_frame
	var img: Image = get_root().get_texture().get_image()
	img.save_png("/home/user/workspace/frames/look.png")
	print("saved look")
	quit(0)
