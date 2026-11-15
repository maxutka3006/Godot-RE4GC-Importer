extends SceneTree
## Bone 0 pose and the world AABB of every model of r120s00 at cut 1 frame 5. The cut-1 packets
## carry rotation as a plain 2/N channel on bone N and have no 0x40 joint at all, so the facing of
## the car has to be measured on the skeleton, not on the character node.

const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const CUT1_START := 19.0
const FPS := 29.97
const FRAME := 4
const PANELS := ["obm3000a", "obm3000b", "obm3000c", "obm3000d", "obm3000e", "obm3000f"]


func _initialize() -> void:
	_go()


func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out


func _world_aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for mi in _meshes(n):
		var a: AABB = (mi as MeshInstance3D).global_transform * ((mi as MeshInstance3D).mesh as Mesh).get_aabb()
		if first:
			box = a
			first = false
		else:
			box = box.merge(a)
	return box


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)

	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false})
	print("B ok=", ev.get("ok", false))
	for e in imp.errors:
		print("B err ", e)
	var rn: Node3D = ev["root"]
	world.add_child(rn)

	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var t: float = CUT1_START + float(FRAME) / FPS
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(t, true)
	ap.speed_scale = 0.0
	await process_frame

	print("B cam pos=%s rot=%s" % [cam.global_position, cam.global_rotation_degrees])
	var chars: Node3D = rn.find_child("Characters", true, false)
	for c in chars.get_children():
		if not (c is Node3D):
			continue
		var skel := (c as Node3D).get_node_or_null("Skeleton3D") as Skeleton3D
		var brot := Vector3.ZERO
		var bpos := Vector3.ZERO
		if skel != null and skel.get_bone_count() > 0:
			brot = Basis(skel.get_bone_pose_rotation(0)).get_euler() * (180.0 / PI)
			bpos = skel.get_bone_global_pose(0).origin
		var box := _world_aabb(c)
		print("B %-12s node=%s bone0=%s b0pos=%s c=%s s=%s" % [c.name,
				(c as Node3D).global_rotation_degrees.snapped(Vector3(0.1, 0.1, 0.1)),
				brot.snapped(Vector3(0.1, 0.1, 0.1)),
				bpos.snapped(Vector3(0.01, 0.01, 0.01)),
				box.get_center().snapped(Vector3(0.01, 0.01, 0.01)),
				box.size.snapped(Vector3(0.01, 0.01, 0.01))])
	for p in PANELS:
		var node := rn.find_child(p, true, false) as Node3D
		if node == null:
			print("B %-10s missing" % p)
			continue
		var box := _world_aabb(node)
		print("B %-10s d=%.2f c=%s s=%s" % [p, cam.global_position.distance_to(box.get_center()),
				box.get_center().snapped(Vector3(0.01, 0.01, 0.01)),
				box.size.snapped(Vector3(0.01, 0.01, 0.01))])
	quit()
