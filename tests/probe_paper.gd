extends SceneTree
## What is that white sheet hanging in the air at the left of the last frame of the second cut?
## Builds the same scene as the render, seeks to 4.838 s and lists every mesh whose projected box
## covers the sheet's pixel, smallest screen box first (a small prop, not a wall).

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const T := 4.838
const PX := Vector2(150, 570)


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	ap.seek(T, true)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	print("P cam=%s fov=%.2f" % [str(cam.global_position), cam.fov])
	var hits: Array = []
	for mi in rn.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		var box: AABB = m.global_transform * m.get_aabb()
		var pts: Array = []
		for k in 8:
			var c := Vector3(
					box.position.x + (box.size.x if (k & 1) else 0.0),
					box.position.y + (box.size.y if (k & 2) else 0.0),
					box.position.z + (box.size.z if (k & 4) else 0.0))
			if cam.is_position_behind(c):
				pts = []
				break
			pts.append(cam.unproject_position(c))
		if pts.is_empty():
			continue
		var mn := Vector2(1e9, 1e9)
		var mx := Vector2(-1e9, -1e9)
		for p in pts:
			mn = mn.min(p)
			mx = mx.max(p)
		if PX.x < mn.x or PX.x > mx.x or PX.y < mn.y or PX.y > mx.y:
			continue
		var area: float = (mx.x - mn.x) * (mx.y - mn.y)
		var chain: Array = []
		var p2 := m.get_parent()
		while p2 != null and p2 != rn:
			chain.append(String(p2.name))
			p2 = p2.get_parent()
		hits.append({"name": m.name, "area": area, "box": box, "chain": chain,
				"surfs": m.mesh.get_surface_count()})
	hits.sort_custom(func(a, b): return a["area"] < b["area"])
	print("P hits=%d" % hits.size())
	for h in hits:
		var b: AABB = h["box"]
		print("P %-22s area=%8.0f surfs=%2d y=%.3f..%.3f x=%.2f z=%.2f  %s" % [String(h["name"]),
				h["area"], h["surfs"], b.position.y, b.position.y + b.size.y,
				b.position.x, b.position.z, str(h["chain"])])
	quit()
