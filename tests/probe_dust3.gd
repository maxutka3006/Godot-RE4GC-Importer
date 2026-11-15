extends SceneTree
## The scene material of the dust surfaces reads scissor while the veil predicate says true. Build a
## fresh material from the same texture through the same function: if that one blends, the surface
## material was replaced after the build and the culprit is upstream of MeshBuilder.

const EI = preload("res://re4/EvdImporter.gd")
const MB = preload("res://re4/MeshBuilder.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false})
	var root: Node3D = ev["root"]
	var body: MeshInstance3D = null
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var p := n.get_parent()
		if p != null and str(p.name).begins_with("obm1a00"):
			body = n
			break
	if body == null:
		print("X body not found")
		return
	var ov: Material = body.get_surface_override_material(32)
	print("X override s32=", "null" if ov == null else str(ov))
	var mesh: Mesh = body.mesh
	var m: Material = mesh.surface_get_material(32)
	if m is BaseMaterial3D:
		var t: Texture2D = (m as BaseMaterial3D).albedo_texture
		var fresh: StandardMaterial3D = MB.material_for(t, 0, MB.CULL_BACK_MODE, null)
		print("X scene mode=%d  fresh mode=%d" % [int((m as BaseMaterial3D).transparency),
				int(fresh.transparency)])
		var t2: Texture2D = fresh.albedo_texture
		print("X same texture=%s veil(t)=%s veil(fresh)=%s"
				% [str(t2 == t), str(MB._alpha_tint(t)), str(MB._alpha_tint(t2))])
	quit()
