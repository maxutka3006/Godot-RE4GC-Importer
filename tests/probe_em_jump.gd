extends SceneTree
## Per-frame root bone of every event character, to find where one of them jumps.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	_go()

func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true})
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	for i in 4:
		await process_frame
	var holder: Node = rn.find_child("Characters", true, false)
	var names := ["pl0000", "em1000"]
	var prev := {}
	for f in range(0, 46):
		ap.seek(float(f) / 30.0, true)
		await process_frame
		await process_frame
		for nm in names:
			var n: Node3D = holder.get_node_or_null(nm)
			if n == null:
				continue
			var sk: Node = n.find_child("Skeleton3D", true, false)
			if sk == null:
				continue
			var b: Vector3 = sk.global_transform * sk.get_bone_pose_position(0)
			var step := 0.0
			if prev.has(nm):
				step = (b - (prev[nm] as Vector3)).length()
			prev[nm] = b
			print("J f=%d %s bone0=%s step=%.3f node=%s" % [f, nm, str(b), step, str(n.global_position)])
	quit()
