extends SceneTree
## wep0200 is the pistol — so what is the flat white card that its surface 2 covers at the bottom
## left of the frame? Per-surface vertex bounds in local space plus the node transform land it in
## the world, and the visibility of the later-cut props (obm*) is read straight off the timeline.

const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const T := 4.838


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	ap.seek(T, true)
	for i in 4:
		await process_frame

	var wr: Node3D = rn.find_child("wep0200", true, false)
	if wr == null:
		print("Q no wep0200")
	else:
		print("Q wep_root vis=%s gt=%s" % [str(wr.visible), str(wr.global_transform.origin)])
		for c in wr.find_children("*", "MeshInstance3D", true, false):
			var wep: MeshInstance3D = c
			print("Q wep_mesh=%s vis=%s gt=%s" % [String(wep.name), str(wep.visible),
					str(wep.global_transform.origin)])
			var m: Mesh = wep.mesh
			for si in m.get_surface_count():
				var arr: Array = m.surface_get_arrays(si)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var lo := Vector3(1e9, 1e9, 1e9)
				var hi := Vector3(-1e9, -1e9, -1e9)
				for v in vs:
					lo = lo.min(v)
					hi = hi.max(v)
				var w0: Vector3 = wep.global_transform * lo
				var w1: Vector3 = wep.global_transform * hi
				print("Q s=%d verts=%d local=%s..%s world=%s..%s" % [si, vs.size(), str(lo), str(hi),
						str(w0), str(w1)])
	for nm in ["pl0000", "em1000", "obm0500", "obm1000", "obm0300"]:
		var n: Node3D = rn.find_child(nm, true, false)
		if n == null:
			print("Q %s missing" % nm)
			continue
		print("Q %s vis=%s o=%s" % [nm, str(n.visible), str(n.global_transform.origin)])
		for c in n.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = c
			if mi.visible:
				var b: AABB = mi.global_transform * mi.get_aabb()
				print("Q   %s c=%s size=%s" % [String(mi.name), str(b.get_center()), str(b.size)])
	quit()
