extends SceneTree
## Why the character meshes draw nothing: camera cull mask against the meshes' layers, the skin and
## the skeleton they bind to, and the material state of the parts the event leaves visible.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	print("K cam.current=%s cull=%d world=%s" % [str(cam.current), cam.cull_mask,
			str(cam.get_world_3d() == rn.get_world_3d())])
	ap.play("cuts")
	ap.seek(2.0, true)
	for i in 6:
		await process_frame
	var n: Node3D = rn.find_child("pl0000", true, false)
	var sk: Skeleton3D = n.find_child("Skeleton3D", true, false)
	print("K leon visible=%s proc=%d skel=%s bones=%d" % [str(n.is_visible_in_tree()),
			n.process_mode, str(sk != null), sk.get_bone_count() if sk else -1])
	if sk:
		print("K bone0 global=(%.2f,%.2f,%.2f)" % [sk.global_position.x, sk.global_position.y,
				sk.global_position.z])
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.is_visible_in_tree():
			continue
		var mat := ""
		if mi.material_override is BaseMaterial3D:
			var bm := mi.material_override as BaseMaterial3D
			mat = "ovr alpha=%.2f transp=%d shade=%d cull=%d" % [bm.albedo_color.a,
					bm.transparency, bm.shading_mode, bm.cull_mode]
		var surf_mat := ""
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var sm = mi.mesh.surface_get_material(0)
			if sm is BaseMaterial3D:
				var bm2 := sm as BaseMaterial3D
				surf_mat = "surf alpha=%.2f transp=%d shade=%d" % [bm2.albedo_color.a,
						bm2.transparency, bm2.shading_mode]
		print("K %-10s layers=%d skin=%s aabb=(%.2f,%.2f,%.2f) %s %s" % [String(mi.name),
				mi.layers, str(mi.skin != null), mi.get_aabb().size.x, mi.get_aabb().size.y,
				mi.get_aabb().size.z, mat, surf_mat])
	quit()
