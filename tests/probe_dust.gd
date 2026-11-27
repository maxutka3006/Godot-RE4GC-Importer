extends SceneTree
## What the 16 dust-sheet surfaces (obm1a00 s32..s47, 128x128 / 570929) actually are after import:
## transparency mode, albedo, texture alpha spread. Flattening all of them removed the mottling, so
## they carry it; this says whether the importer drew them opaque, scissored or blended.

const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false})
	var root: Node3D = ev["root"]
	print("M ok=", ev.get("ok", false))
	var body: MeshInstance3D = null
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var p := n.get_parent()
		if p != null and str(p.name).begins_with("obm1a00"):
			body = n
			break
	if body == null:
		print("M body not found")
		return
	var mesh: Mesh = body.mesh
	var names := ["opaque", "scissor", "alpha", "depth_pre", "add", "sub", "mul"]
	for si in mesh.get_surface_count():
		var m: Material = mesh.surface_get_material(si)
		if not (m is BaseMaterial3D):
			continue
		if si < 26 or si > 57:
			continue
		var b: BaseMaterial3D = m
		var t: Texture2D = b.albedo_texture
		var dim := Vector2i.ZERO
		var lo := 1.0
		var hi := 0.0
		var below := 0
		var total := 0
		if t != null:
			dim = t.get_size()
			var img: Image = t.get_image()
			if img != null:
				img.convert(Image.FORMAT_RGBA8)
				@warning_ignore("integer_division")
				for y in range(0, img.get_height(), maxi(1, img.get_height() / 32)):
					@warning_ignore("integer_division")
					for x in range(0, img.get_width(), maxi(1, img.get_width() / 32)):
						var a: float = img.get_pixel(x, y).a
						lo = minf(lo, a)
						hi = maxf(hi, a)
						total += 1
						if a < 0.5:
							below += 1
		var mode := int(b.transparency)
		var label: String = names[mode] if mode < names.size() else str(mode)
		print("M s%d %s alb=(%.2f,%.2f,%.2f,%.2f) tex=%dx%d a=%.2f..%.2f below=%.0f%% scissor=%.2f"
				% [si, label, b.albedo_color.r, b.albedo_color.g, b.albedo_color.b, b.albedo_color.a,
				dim.x, dim.y, lo, hi, 100.0 * float(below) / maxi(1, total), b.alpha_scissor_threshold])
	quit()
