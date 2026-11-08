extends SceneTree
const Parser := preload("res://re4/RE4BinaryParser.gd")
const MB := preload("res://re4/MeshBuilder.gd")

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	var m: Dictionary = MB.parse(bins["event/model/ev0000/ev0001.bin"])
	print("shift=%d" % int(m["shift"]))
	var am: ArrayMesh = MB.to_array_mesh(m, {"bones": true})
	for s in mini(am.get_surface_count(), 1):
		var base: PackedVector3Array = am.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		var bs: Array = am.surface_get_blend_shape_arrays(s)
		for k in mini(bs.size(), 6):
			var bv: PackedVector3Array = (bs[k] as Array)[Mesh.ARRAY_VERTEX]
			var mx := 0.0
			var at := -1
			for i in base.size():
				var dlt: float = (bv[i] - base[i]).length()
				if dlt > mx:
					mx = dlt
					at = i
			print("shape %d: max delta %.4f m at %d" % [k, mx, at])
	quit(0)
