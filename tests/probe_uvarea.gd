extends SceneTree
## How much of its own texture each surface of the car spans. A proper atlas island fills a small
## part of the sheet in every triangle; a triangle whose three corners land in different corners of
## the sheet is the smeared facet the render shows.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "sound": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var body: MeshInstance3D = null
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		if String(n.get_parent().name) == "obm1a00":
			body = n
	if body == null:
		print("A no body")
		quit()
		return
	var mc: Mesh = body.mesh
	for si in mc.get_surface_count():
		var arr: Array = mc.surface_get_arrays(si)
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var big := 0
		var tot := 0
		var worst := 0.0
		var t := 0
		while t + 2 < idx.size():
			var a: Vector2 = uvs[idx[t]]
			var b: Vector2 = uvs[idx[t + 1]]
			var c: Vector2 = uvs[idx[t + 2]]
			var ar: float = absf((b - a).cross(c - a)) * 0.5
			worst = maxf(worst, ar)
			if ar > 0.02:
				big += 1
			tot += 1
			t += 3
		if big > 0:
			print("A s%d tris=%d big=%d (%.0f%%) worst=%.3f" %
					[si, tot, big, 100.0 * float(big) / float(maxi(tot, 1)), worst])
	quit()
