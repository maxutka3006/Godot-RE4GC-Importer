extends SceneTree
## What the four black surfaces of Block01 really are: the shadow-card mask, its alpha histogram,
## the scissor threshold, and the surface box. A flat quad at floor level is a baked shadow, a tall
## vertical panel is a wall part that only happened to point at a filler palette slot.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const ROOM := "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	_go()

func _aabb_of(mi: Mesh, s: int) -> AABB:
	var arr: Array = mi.surface_get_arrays(s)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bb := AABB()
	for i in vs.size():
		if i == 0:
			bb = AABB(vs[i], Vector3.ZERO)
		else:
			bb = bb.expand(vs[i])
	return bb

func _go() -> void:
	var stage: Dictionary = SL.load_stage(ROOM, {})
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
		"script_models": false, "lights": false, "fog": false, "etc": false, "collision": false,
		"block": -1})
	var root: Node = rr.get("root", rr.get("node", null))
	if root == null:
		print("Z no root, keys=%s" % str(rr.keys()))
		return
	var stack: Array = [root]
	var seen := 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var nm := String(mi.name)
		var pa := String(mi.get_parent().name) if mi.get_parent() != null else ""
		if not (pa.begins_with("Block01") and (nm == "w022" or nm == "w013" or nm == "w059")):
			continue
		seen += 1
		for s in mi.mesh.get_surface_count():
			var mat = mi.mesh.surface_get_material(s)
			var bb := _aabb_of(mi.mesh, s)
			var line := "Z %s/%s s=%d box=(%.2f %.2f %.2f) mat=%s" % [pa, nm, s, bb.size.x, bb.size.y, bb.size.z, mat.get_class() if mat != null else "none"]
			if mat is BaseMaterial3D:
				var bm: BaseMaterial3D = mat
				line += " alb=(%.2f,%.2f,%.2f) alpha=%d thr=%.3f" % [bm.albedo_color.r, bm.albedo_color.g, bm.albedo_color.b, bm.transparency, bm.alpha_scissor_threshold]
				if bm.albedo_texture != null:
					var img: Image = bm.albedo_texture.get_image()
					if img != null:
						if img.is_compressed():
							img = img.duplicate()
							img.decompress()
						img.convert(Image.FORMAT_RGBA8)
						var zero := 0
						var mid := 0
						var full := 0
						var sum := 0.0
						var tot := 0
						for y in img.get_height():
							for x in img.get_width():
								var a: float = img.get_pixel(x, y).a
								sum += a
								tot += 1
								if a < 0.02:
									zero += 1
								elif a < 0.98:
									mid += 1
								else:
									full += 1
						line += " mask=%dx%d a0=%.0f%% amid=%.0f%% a1=%.0f%% mean=%.2f" % [img.get_width(), img.get_height(),
							100.0 * zero / maxi(tot, 1), 100.0 * mid / maxi(tot, 1), 100.0 * full / maxi(tot, 1), sum / maxi(tot, 1)]
			print(line)
	print("Z seen=%d done" % seen)
	quit()
