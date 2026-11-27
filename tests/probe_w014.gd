extends SceneTree
## What work is the white sheet? w014, surface 3 — its material and its own world bounds, so we can
## say whether the surface is a prop that hangs in the air or a card that belongs on a wall.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const T := 4.838


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": false, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": false, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	for mi in rr["root"].find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if String(m.name) != "w014":
			continue
		print("W node=%s xf=%s" % [String(m.name), str(m.global_transform.origin)])
		var par: Node = m.get_parent()
		print("W parent=%s" % String(par.name))
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var mn := Vector3(1e9, 1e9, 1e9)
			var mx := Vector3(-1e9, -1e9, -1e9)
			for v in vs:
				var wv: Vector3 = m.global_transform * v
				mn = mn.min(wv)
				mx = mx.max(wv)
			var mat: Material = m.get_surface_override_material(si)
			if mat == null:
				mat = m.mesh.surface_get_material(si)
			var sm: StandardMaterial3D = mat
			var tex := "none"
			var alb := "?"
			var shade := "?"
			var alph := "?"
			if sm != null:
				if sm.albedo_texture != null:
					tex = "%dx%d" % [sm.albedo_texture.get_width(), sm.albedo_texture.get_height()]
				alb = str(sm.albedo_color)
				shade = str(sm.shading_mode)
				alph = str(sm.transparency)
			@warning_ignore("integer_division")
			print("W s=%d tris=%d y=%.2f..%.2f x=%.2f..%.2f z=%.2f..%.2f mat=%s tex=%s alb=%s shade=%s alpha=%s" % [
					si, vs.size() / 3, mn.y, mx.y, mn.x, mx.x, mn.z, mx.z,
					"null" if sm == null else "std", tex, alb, shade, alph])
	quit()
