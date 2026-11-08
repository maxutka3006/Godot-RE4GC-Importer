extends SceneTree
const EI := preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var imp = EI.new()
	var r: Dictionary = imp.build_event_scene("res://../re4data/Evd/r100s03.evd", {"characters": true})
	if not r.get("ok", false):
		print("fail ", r.get("error", ""))
		return
	var root: Node3D = r["root"]
	for ch in root.get_children():
		for c in ch.get_children():
			if c is MeshInstance3D and c.mesh != null:
				var mi: MeshInstance3D = c
				if mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_blend_shape_arrays(0).size() > 0:
					print("BS %s/%s surf=%d shapes=%d" % [ch.name, mi.name, mi.mesh.get_surface_count(), mi.mesh.surface_get_blend_shape_arrays(0).size()])
	var ap: AnimationPlayer = null
	for n in root.get_children():
		if n is AnimationPlayer:
			ap = n
		if n is Node3D and n.name == "Characters":
			for c in n.get_children():
				var a := c.get_node_or_null("AnimationPlayer")
				if a != null:
					ap = a
					print("char player on ", c.name)
	if ap == null:
		print("no player")
		return
	var an: Animation = ap.get_animation("cuts")
	var n_bs := 0
	var names := []
	for i in an.get_track_count():
		var p := String(an.track_get_path(i))
		if p.contains("blend_shapes"):
			n_bs += 1
			if names.size() < 6:
				names.append(p)
	print("tracks=%d blend=%d" % [an.get_track_count(), n_bs])
	for nm in names:
		print("  ", nm)
