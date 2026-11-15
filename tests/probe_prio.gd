extends SceneTree
## Did the glass-over-grime priority reach the car's materials? Prints transparency, priority and
## texture size for the window surfaces of obm1a00.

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
	var body: MeshInstance3D = null
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		if String(n.get_parent().name) == "obm1a00":
			body = n
	if body == null:
		print("R no body")
		quit()
		return
	var mesh: Mesh = body.mesh
	for si in mesh.get_surface_count():
		if si < 26 or si > 57:
			continue
		var m: Material = body.get_surface_override_material(si)
		if m == null:
			m = mesh.surface_get_material(si)
		if not (m is BaseMaterial3D):
			print("R s%d no base material" % si)
			continue
		var b := m as BaseMaterial3D
		var t: Texture2D = b.albedo_texture
		print("R s%d trans=%d pri=%d tex=%s" % [si, int(b.transparency), b.render_priority,
				str(t.get_size()) if t != null else "none"])
	quit()
