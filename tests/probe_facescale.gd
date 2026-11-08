extends SceneTree
## Which cut of r100s03 frames Leon's face as tightly as the game's close-up? For every half-second
## of the event this prints the camera Fovy and the on-screen span of the hair roots (bones 65..84),
## which wrap the skull, so the span stands in for the face scale. Rendering nothing: no window.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	_go()


func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var r: Node = _find(c, cls)
		if r != null:
			return r
	return null


func _all(n: Node, cls: String) -> Array:
	var out: Array = []
	if n.is_class(cls):
		out.append(n)
	for c in n.get_children():
		out.append_array(_all(c, cls))
	return out


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	if not ev.get("ok", true):
		print("S build failed %s" % str(ev.get("error", "")))
		quit()
		return
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
		"script_models": false, "lights": true, "fog": false, "etc": false, "collision": false, "block": -1})
	if rr.get("ok", false) and rr.has("root"):
		world.add_child(rr["root"])
	for i in 4:
		await process_frame
	var cam: Camera3D = _find(rn, "Camera3D") as Camera3D
	var ap: AnimationPlayer = _find(rn, "AnimationPlayer") as AnimationPlayer
	var sk: Skeleton3D = null
	for s in _all(rn, "Skeleton3D"):
		if sk == null or (s as Skeleton3D).get_bone_count() > sk.get_bone_count():
			sk = s as Skeleton3D
	print("S cam=%s ap=%s skel=%s" % [str(cam != null), str(ap != null), str(sk != null)])
	if cam == null or ap == null or sk == null:
		quit()
		return
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	var t := 0.0
	while t < 48.0:
		ap.seek(t, true)
		for i in 3:
			await process_frame
		var x0 := 1e9
		var x1 := -1e9
		var y0 := 1e9
		var y1 := -1e9
		for b in range(65, 85):
			var p: Vector2 = cam.unproject_position(sk.get_bone_global_pose(b).origin)
			x0 = minf(x0, p.x)
			x1 = maxf(x1, p.x)
			y0 = minf(y0, p.y)
			y1 = maxf(y1, p.y)
		var head: Vector2 = cam.unproject_position(sk.get_bone_global_pose(64).origin)
		print("S t=%.1f fov=%.2f span=%.1f x%.0f..%.0f y%.0f..%.0f head=(%.0f; %.0f)" %
			[t, cam.fov, x1 - x0, x0, x1, y0, y1, head.x, head.y])
		t += 0.5
	print("S done")
	quit()
