extends SceneTree
## Why the dust and glass surfaces read scissor although their texture alpha is one flat 0.60:
## ask the very predicate the material builder uses, on the very texture the material carries.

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
		print("N body not found")
		return
	var mesh: Mesh = body.mesh
	for si in [26, 32, 40, 57]:
		var m: Material = mesh.surface_get_material(si)
		if not (m is BaseMaterial3D):
			print("N s%d no base material" % si)
			continue
		var b: BaseMaterial3D = m
		var t: Texture2D = b.albedo_texture
		var det := "none"
		var fmt := -1
		if t != null:
			var img: Image = t.get_image()
			if img != null:
				fmt = int(img.get_format())
			var probe_img: Image = t.get_image()
			if probe_img != null:
				if probe_img.is_compressed():
					probe_img = probe_img.duplicate()
					probe_img.decompress()
				probe_img.convert(Image.FORMAT_RGBA8)
				match int(probe_img.detect_alpha()):
					0: det = "none"
					1: det = "bit"
					2: det = "blend"
					_: det = str(probe_img.detect_alpha())
		print("N s%d mode=%d veil=%s det=%s fmt=%d thr=%.2f tex=%s"
				% [si, int(b.transparency), str(MB._alpha_tint(t)), det, fmt,
				b.alpha_scissor_threshold, str(t.get_size()) if t != null else "null"])
	quit()
