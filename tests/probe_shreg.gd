extends SceneTree

const MB := preload("res://re4/MeshBuilder.gd")
const EI := preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var ei = EI.new()
	var rc: Dictionary = ei.read_cuts("res://../re4data/Evd/r100s03.evd")
	var bins: Dictionary = rc.get("bins", {})
	var d: PackedByteArray = bins["event/model/ev0000/ev0001.bin"]
	var m: Dictionary = MB.parse(d)
	if not m.get("ok", false):
		print("parse fail")
		quit()
		return
	var shapes: Array = m.get("shapes", [])
	var parts: Array = m.get("parts", [])
	print("S shapes=", shapes.size(), " parts=", parts.size())
	for k in shapes.size():
		var one: Array = shapes[k]
		var ymin := 1e9
		var ymax := -1e9
		var zmin := 1e9
		var zmax := -1e9
		var mx := 0.0
		var n := 0
		for pr in one:
			var vi: int = int(pr[0])
			var dv: Vector3 = pr[1]
			var l := dv.length()
			if l < 0.000001:
				continue
			mx = maxf(mx, l)
			n += 1
			# locate the vertex across the parts (first part holds most of them)
			for pi in parts.size():
				var pos: PackedVector3Array = parts[pi].get("vertices", PackedVector3Array())
				if vi < pos.size():
					var v: Vector3 = pos[vi]
					ymin = minf(ymin, v.y)
					ymax = maxf(ymax, v.y)
					zmin = minf(zmin, v.z)
					zmax = maxf(zmax, v.z)
					break
		print("M s=%2d movers=%4d y=[%.3f..%.3f] z=[%.3f..%.3f] max=%.1fmm" % [k, n, ymin, ymax, zmin, zmax, mx * 1000.0])
	quit()
