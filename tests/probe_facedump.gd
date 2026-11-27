extends SceneTree
## Saves the albedo of Leon's head, face and hair surfaces, so the brow can be looked at instead of
## guessed at: if it is painted into the skin the scissor never touches it.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/leon"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": false})
	var root: Node = res.get("root", null)
	if root == null:
		print("H no root")
		quit()
		return
	_walk(root)
	print("H done")
	quit()


func _walk(n: Node) -> void:
	if n is MeshInstance3D:
		var nm := String(n.name)
		if nm == "head" or nm == "face" or nm == "hair":
			var mi := n as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(si)
				if m == null:
					m = mi.mesh.surface_get_material(si)
				if not (m is BaseMaterial3D):
					continue
				var tex: Texture2D = (m as BaseMaterial3D).albedo_texture
				if tex == null:
					continue
				var img: Image = tex.get_image()
				if img == null:
					continue
				var p := "%s/%s_s%d.png" % [OUT, nm, si]
				var e: int = img.save_png(p)
				print("H %s s%d -> %s err=%d has_a=%s" % [nm, si, p.get_file(), e,
						str(img.detect_alpha() != Image.ALPHA_NONE)])
	for c in n.get_children():
		_walk(c)
