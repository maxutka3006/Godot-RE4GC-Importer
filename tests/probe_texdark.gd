extends SceneTree
## Which textures actually come out black? Walks the big meshes, takes the albedo texture of every
## surface and measures the mean brightness of its image. The black hills are drawn by ordinary
## materials (white albedo, shading on), so the darkness has to sit in the texture itself.

const RS = preload("res://re4/Re4Stage.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _mean(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var step: int = maxi(1, int(float(maxi(w, h)) / 32.0))
	var total := 0.0
	var n := 0
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			total += maxf(c.r, maxf(c.g, c.b))
			n += 1
	return total / float(maxi(n, 1))


func _run() -> void:
	var stage: Dictionary = RS.SL.load_stage(PATH, {})
	if not stage.get("ok", false):
		print("X load failed ", stage.get("error", ""))
		quit()
		return
	var r: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
		"room_works": false, "max_blocks": 0})
	var root: Node = r["root"]
	var rows: Array = []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var aabb: AABB = m.get_aabb()
		var span: float = maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
		if span < 30.0:
			continue
		for si in m.get_surface_count():
			var mat := (mi as MeshInstance3D).get_surface_override_material(si)
			if mat == null or not (mat is BaseMaterial3D):
				continue
			var b := mat as BaseMaterial3D
			var t := b.albedo_texture
			if t == null:
				rows.append({"name": str(mi.name), "span": span, "tex": -1, "mean": -1.0})
				continue
			var img: Image = t.get_image()
			if img == null:
				continue
			rows.append({"name": str(mi.name), "span": span, "tex": img.get_width(),
				"mean": _mean(img)})
	rows.sort_custom(func(a, c): return float(a["mean"]) < float(c["mean"]))
	var k := 0
	for row in rows:
		print("X %s span=%.1f tex=%d mean=%.3f" % [str(row["name"]), float(row["span"]),
			int(row["tex"]), float(row["mean"])])
		k += 1
		if k >= 14:
			break
	print("X done rows=%d" % rows.size())
	quit()
