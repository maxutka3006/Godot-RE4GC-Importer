extends SceneTree
## What geometry do the black patches of the low view actually hit? Casts the camera ray through
## chosen screen points and lists the nearest meshes along it with their material.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const PTS := [Vector2(450, 350), Vector2(820, 280), Vector2(150, 470), Vector2(600, 430)]


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"block_area": 1, "textures": true,
		"sat_ground": true, "sat_ground_slopes": true, "sat_ground_tile": 8,
		"room_works": true, "dedupe_overlap": 0.6})
	if not res.get("ok", false):
		print("D build failed: %s" % str(res.get("error")))
		return
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame
	await process_frame
	var gbox := AABB()
	var gn: Node = root.find_child("SATGround", true, false)
	if gn != null:
		var gf := true
		for c in gn.find_children("*", "MeshInstance3D", true, false):
			var mi2 := c as MeshInstance3D
			if mi2.mesh == null:
				continue
			var bb2: AABB = mi2.global_transform * mi2.mesh.get_aabb()
			gbox = bb2 if gf else gbox.merge(bb2)
			gf = false
	var c3: Vector3 = gbox.get_center()
	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.far = 4000.0
	get_root().add_child(cam)
	cam.global_position = Vector3(c3.x + 22.0, 4.0, c3.z - 22.0)
	cam.look_at(Vector3(c3.x - 18.0, 0.4, c3.z + 8.0), Vector3.UP)
	await process_frame
	var all: Array = root.find_children("*", "MeshInstance3D", true, false)
	for p in PTS:
		var o: Vector3 = cam.project_ray_origin(p)
		var d: Vector3 = cam.project_ray_normal(p)
		var hits: Array = []
		for c in all:
			var mi := c as MeshInstance3D
			if mi.mesh == null or not mi.visible:
				continue
			var inv: Transform3D = mi.global_transform.affine_inverse()
			var lo: Vector3 = inv * o
			var ld: Vector3 = inv.basis * d
			var seg = mi.mesh.get_aabb().intersects_segment(lo, lo + ld * 600.0)
			if seg == null:
				continue
			var dist: float = (mi.global_transform * (seg as Vector3)).distance_to(o)
			hits.append({"d": dist, "mi": mi})
		hits.sort_custom(func(a, b): return float(a["d"]) < float(b["d"]))
		print("D point %s hits=%d" % [str(p), hits.size()])
		var shown := 0
		for h in hits:
			if shown >= 4:
				break
			var mi3: MeshInstance3D = h["mi"]
			var m: Material = mi3.material_override
			if m == null and mi3.mesh.get_surface_count() > 0:
				m = mi3.mesh.surface_get_material(0)
			var sm := m as StandardMaterial3D
			var info := "none"
			if sm != null:
				var tn := "-"
				if sm.albedo_texture != null:
					var im: Image = sm.albedo_texture.get_image()
					tn = "%dx%d" % [im.get_width(), im.get_height()] if im != null else "?"
				info = "alb=(%.2f,%.2f,%.2f,%.2f) tr=%d shade=%d tex=%s" % [
						sm.albedo_color.r, sm.albedo_color.g, sm.albedo_color.b, sm.albedo_color.a,
						sm.transparency, sm.shading_mode, tn]
			print("D   %.1fm %s %s %s" % [float(h["d"]), mi3.get_parent().name,
					mi3.name, info])
			shown += 1
	print("D done")
	quit()
