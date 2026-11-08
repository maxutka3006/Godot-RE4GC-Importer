extends SceneTree
const Parser := preload("res://re4/RE4BinaryParser.gd")
const MB := preload("res://re4/MeshBuilder.gd")

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	var b: PackedByteArray = bins.get("event/model/ev0000/ev0001.bin", PackedByteArray())
	print("bin ", b.size())
	var m: Dictionary = MB.parse(b)
	print("ok=%s err=%s parts=%d shapes=%d" % [str(m.get("ok")), str(m.get("error")), (m.get("parts", []) as Array).size(), (m.get("shapes", []) as Array).size()])
	if not m.get("ok", false):
		return
	var sh: Array = m["shapes"]
	for i in mini(sh.size(), 8):
		print("  shape %d: %d deltas" % [i, (sh[i] as Array).size()])
	var am: ArrayMesh = MB.to_array_mesh(m, {"bones": true})
	print("surfaces=%d" % am.get_surface_count())
	if am.get_surface_count() > 0:
		var bs: Array = am.surface_get_blend_shape_arrays(0)
		print("blend arrays=%d" % bs.size())
		print("names: ", am.get_blend_shape_count())
