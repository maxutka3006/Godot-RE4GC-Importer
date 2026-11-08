extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": false})
	var holder: Node3D = res["root"]
	root.add_child(holder)
	var stack: Array = [holder]
	var total := 0
	var black := 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var mesh: Mesh = mi.mesh
			if mesh == null:
				continue
			var nb := 0
			for s in mesh.get_surface_count():
				total += 1
				var mat = mesh.surface_get_material(s)
				var tex: Texture2D = null
				if mat is BaseMaterial3D:
					tex = (mat as BaseMaterial3D).albedo_texture
				if tex == null:
					continue
				var img: Image = tex.get_image()
				if img == null or img.is_empty():
					continue
				var w: int = mini(img.get_width(), 8)
				var h: int = mini(img.get_height(), 8)
				var cnt := 0
				for y in h:
					for x in w:
						var c2: Color = img.get_pixel(x, y)
						if c2.r < 0.02 and c2.g < 0.02 and c2.b < 0.02:
							cnt += 1
				if cnt == w * h:
					black += 1
					nb += 1
			if nb > 0:
				var aabb: AABB = mesh.get_aabb()
				if String(mi.name).begins_with("w08") or String(mi.name).begins_with("w09") or aabb.size.length() > 50.0:
					print("BT %s size=(%.1f,%.1f,%.1f) black=%d" % [mi.name, aabb.size.x, aabb.size.y, aabb.size.z, nb])
	print("BLACKTEX r100 surf=%d of %d" % [black, total])
	quit()
