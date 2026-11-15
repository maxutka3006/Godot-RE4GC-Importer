extends SceneTree
## The window panes come in pairs at the same depth: 16 glass surfaces (slot 0) and 16 dirt ones
## (slot 2). If both faces of a pane reach the screen, the 0.60 coat blends twice and the glass goes
## to 1-(1-0.6)^2 = 0.84 instead of 0.60. This prints the cull mode and how many triangles face away
## from the camera, i.e. whether the second coat is the back face of the same window.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const FRAME := 575.0


func _initialize() -> void:
	_go()


func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "sound": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var pls = ev.get("players", [])
	if pls != null and pls.size() > 0:
		var player: AnimationPlayer = pls[0]
		player.speed_scale = 0.0
		player.seek(FRAME / 29.97, true)
	var cam: Camera3D = null
	for n in rn.find_children("*", "Camera3D", true, false):
		cam = n
		break
	var eye: Vector3 = cam.global_transform.origin
	var body: MeshInstance3D = null
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		if String(n.get_parent().name) == "obm1a00":
			body = n
	if body == null:
		print("F no body")
		quit()
		return
	var mesh: Mesh = body.mesh
	var xf: Transform3D = body.global_transform
	for si in mesh.get_surface_count():
		if si < 26:
			continue
		var arrays: Array = mesh.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var nrms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		if verts.size() == 0 or nrms.size() == 0:
			continue
		var away := 0
		for i in verts.size():
			var p: Vector3 = xf * verts[i]
			var nrm: Vector3 = (xf.basis * nrms[i]).normalized()
			if nrm.dot((p - eye).normalized()) > 0.0:
				away += 1
		var m: Material = body.get_surface_override_material(si)
		if m == null:
			m = mesh.surface_get_material(si)
		var cull := -1
		var tex := Vector2i.ZERO
		if m is BaseMaterial3D:
			cull = int((m as BaseMaterial3D).cull_mode)
			var t: Texture2D = (m as BaseMaterial3D).albedo_texture
			if t != null:
				tex = t.get_size()
		print("F s%d tex=%dx%d cull=%d away=%d/%d" % [si, tex.x, tex.y, cull, away, verts.size()])
	quit()
