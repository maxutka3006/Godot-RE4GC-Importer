extends SceneTree
## Which layer is in front of the pick point: the dark glass (slot 0, 16x8) or the dirt sheet
## (slot 2, 128x128). Vertex colours of every car surface are white, so the milky look cannot come
## from the game's own tint; if the dark pane sits behind the dirt, the dirt is what we see, and the
## tint never reaches the eye.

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
	var player: AnimationPlayer = null
	var pls = ev.get("players", [])
	if pls != null and pls.size() > 0:
		player = pls[0]
	if player != null:
		player.speed_scale = 0.0
		player.seek(FRAME / 29.97, true)
	var cam: Camera3D = null
	for n in rn.find_children("*", "Camera3D", true, false):
		cam = n
		break
	if cam == null:
		print("L no camera")
		quit()
		return
	var inv: Transform3D = cam.global_transform.affine_inverse()
	var body: MeshInstance3D = null
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		if String(n.get_parent().name) == "obm1a00":
			body = n
	if body == null:
		print("L no body")
		quit()
		return
	var mesh: Mesh = body.mesh
	var xf: Transform3D = body.global_transform
	for si in mesh.get_surface_count():
		if si < 26:
			continue
		var arrays: Array = mesh.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if verts.size() == 0:
			continue
		var lo := 1e9
		var hi := -1e9
		for v in verts:
			var p: Vector3 = inv * (xf * v)
			lo = minf(lo, -p.z)
			hi = maxf(hi, -p.z)
		var m: Material = body.get_surface_override_material(si)
		if m == null:
			m = mesh.surface_get_material(si)
		var tex := Vector2i.ZERO
		var mode := -1
		if m is BaseMaterial3D:
			mode = int((m as BaseMaterial3D).transparency)
			var t: Texture2D = (m as BaseMaterial3D).albedo_texture
			if t != null:
				tex = t.get_size()
		print("L s%d depth=%.2f..%.2f tex=%dx%d mode=%d" % [si, lo, hi, tex.x, tex.y, mode])
	quit()
