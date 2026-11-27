extends SceneTree
## Where does Leon actually stand, and does his own motion move him? Prints the root-pos joint of
## every Leon packet, then builds the event the way the plugin does and reads the node tracks that
## came out of it.
const EI = preload("res://re4/EvdImporter.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const ANCHORS := {
	"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
	"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)},
}


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var rm: Dictionary = imp.read_models(EVD)
	print("W models_ok=%s n=%d" % [rm.get("ok", false), (rm.get("models", []) as Array).size()])
	for m in rm.get("models", []):
		if String(m.get("name", "")) != "pl0000":
			continue
		print("W pl pos=%s rot=%s start=%d attach=%s" % [str(m.get("pos", Vector3.ZERO)),
				str(m.get("rot", Vector3.ZERO)), int(m.get("start", 0)), str(m.get("attach_part", -1))])
		for e in m.get("mots", []):
			var mo = e.get("motion")
			if mo == null or not mo.get("ok", false):
				continue
			var kinds := {}
			for j in mo.joints.size():
				var k: int = int(mo.joints[j].kind)
				kinds[k] = int(kinds.get(k, 0)) + 1
			print("W mot cut=%d frame=%d n=%d kinds=%s" % [int(e["cut"]), int(e["frame"]),
					int(mo.n_frames), str(kinds)])
			for i in mo.joints.size():
				if int(mo.joints[i].kind) != 1:
					continue
				var s := ""
				for f in [0, 15, 30, 45, 60, 90, 120, 143, 200, 300]:
					if int(f) < int(mo.n_frames):
						var v: Vector3 = mo.sample_vec(i, float(f)) * 0.001
						s += "%d:%s  " % [int(f), str(v.snapped(Vector3.ONE * 0.01))]
				print("W   kind1 cut=%d  %s" % [int(e["cut"]), s])

	var world := Node3D.new()
	root.add_child(world)
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"sound": false, "room": false, "lights": false, "anchors": ANCHORS})
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = null
	for n in rn.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	print("W anims=%s len=%.2f" % [str(ap.get_animation_list()), ap.get_animation("cuts").length])
	var a: Animation = ap.get_animation("cuts")
	for t in a.get_track_count():
		var p: String = String(a.track_get_path(t))
		if p.begins_with("Characters/") and not p.contains("Skeleton3D"):
			var nk: int = a.track_get_key_count(t)
			print("W trk %d type=%d keys=%d path=%s first=%s last=%s" % [t, a.track_get_type(t), nk, p,
					str(a.track_get_key_value(t, 0)), str(a.track_get_key_value(t, nk - 1))])
	var pl: Node3D = rn.get_node_or_null("Characters/pl0000")
	print("W node=%s stored=%s" % [str(pl != null), str(pl.position if pl != null else Vector3.ZERO)])
	var sk: Skeleton3D = null
	if pl != null:
		for n in pl.find_children("*", "Skeleton3D", true, false):
			if (n as Skeleton3D).get_bone_count() > 50:
				sk = n
				break
	ap.play("cuts")
	for i in 6:
		await process_frame
	for t in [0.0, 2.0, 4.8, 8.0]:
		ap.seek(t, true)
		await process_frame
		await process_frame
		var hips: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
		var feet := _feet(sk)
		print("W t=%.2f node=%s hips=%s feet=%s" % [t, str(pl.position.snapped(Vector3.ONE * 0.01)),
				str(hips.snapped(Vector3.ONE * 0.01)), str(feet.snapped(Vector3.ONE * 0.01))])

	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": false,
			"empty_grey": true, "script_models": false, "lights": false, "fog": false,
			"etc": false, "collision": false, "block": -1})
	var room: Node3D = rr["root"]
	print("W room_ok=%s" % str(rr.get("ok", false)))
	if room != null:
		var lo := Vector3(1e9, 1e9, 1e9)
		for n in room.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n
			if mi.mesh == null:
				continue
			var bb: AABB = mi.global_transform * mi.get_aabb()
			lo = lo.min(bb.position)
		print("W room_min_y=%.2f env=%s" % [lo.y, str(root.get_environment())])
	quit()


## The lowest vertex of the posed rig, in world space: where the boots actually are.
func _feet(sk: Skeleton3D) -> Vector3:
	var low := 1e9
	for n in sk.get_parent().find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null or not mi.visible:
			continue
		var arr: Array = mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		@warning_ignore("integer_division")
		var stride: int = bones.size() / maxi(verts.size(), 1)
		for i in verts.size():
			var v := Vector3.ZERO
			var wsum := 0.0
			for k in mini(stride, 4):
				var w: float = weights[i * stride + k]
				if w <= 0.0:
					continue
				var b: int = bones[i * stride + k]
				var x: Transform3D = sk.get_bone_global_pose(b) if b < sk.get_bone_count() else Transform3D()
				v += (sk.global_transform * x) * verts[i] * w
				wsum += w
			if wsum > 0.0:
				v /= wsum
				low = minf(low, v.y)
	return Vector3(0, low, 0) if low < 1e8 else Vector3.ZERO
