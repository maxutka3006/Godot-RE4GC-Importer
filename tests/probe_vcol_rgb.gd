extends SceneTree
## Vertex colour RGB of the car body surfaces. The grime sheet (slot 2, CMPR) is blended through a
## flat I4 mask (slot 3, 0.60). If the game shows that veil dark and we show it milky, the difference
## is the vertex colour: the game multiplies texture x vcol on its TEV chain, we add our own light.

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
		print("C no body")
		quit()
		return
	var mesh: Mesh = body.mesh
	for si in mesh.get_surface_count():
		if si < 26:
			continue
		var arrays: Array = mesh.surface_get_arrays(si)
		var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		if cols.size() == 0:
			print("C s%d no vcol" % si)
			continue
		var lo := 9.0
		var hi := -1.0
		var sum := 0.0
		var alo := 9.0
		for c in cols:
			var l: float = (c.r + c.g + c.b) / 3.0
			lo = minf(lo, l)
			hi = maxf(hi, l)
			sum += l
			alo = minf(alo, c.a)
		print("C s%d n=%d rgb=%.3f..%.3f mean=%.3f a_min=%.2f" % [si, cols.size(), lo, hi,
				sum / cols.size(), alo])
	quit()
