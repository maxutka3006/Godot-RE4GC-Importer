extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 4:
		await process_frame
	var head: MeshInstance3D = sc.get_node_or_null("Characters/pl0000/ev0001")
	var m: ArrayMesh = head.mesh
	print("F surf=", m.get_surface_count(), " fmt0=", m.surface_get_format(0))
	var a0: Array = m.surface_get_arrays(0)
	var v0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
	print("F before v[0]=", v0[0], " v[5]=", v0[5])
	for i in 33:
		head.set("w%d" % i, 0.0)
	head.set("w3", 1.0)
	for i in 4:
		await process_frame
	var a1: Array = m.surface_get_arrays(0)
	var v1: PackedVector3Array = a1[Mesh.ARRAY_VERTEX]
	print("F after  v[0]=", v1[0], " v[5]=", v1[5], " applied=", head.get("applied"))
	var changed := 0
	for i in mini(v0.size(), v1.size()):
		if v0[i].distance_to(v1[i]) > 0.0001:
			changed += 1
	print("F changed=", changed, " of ", v0.size())
	quit()
