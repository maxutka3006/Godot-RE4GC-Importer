extends SceneTree

const MB := preload("res://re4/MeshBuilder.gd")
const EI := preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var ei = EI.new()
	var rc: Dictionary = ei.read_cuts("res://../re4data/Evd/r100s03.evd")
	var bins: Dictionary = rc.get("bins", {})
	var d: PackedByteArray = bins["event/model/ev0000/ev0001.bin"]
	var m: Dictionary = MB.parse(d)
	print("P shapes=", (m.get("shapes", []) as Array).size(), " vtx=", m.get("n_vtx", -1),
			" parts=", (m.get("parts", []) as Array).size())
	for i in (m.get("parts", []) as Array).size():
		var s: Dictionary = MB.surface_arrays(m, i, true)
		print("  part ", i, " verts=", (s["vertices"] as PackedVector3Array).size(),
				" vids=", (s["vids"] as PackedInt32Array).size(),
				" idx=", (s["indices"] as PackedInt32Array).size())
	var am: ArrayMesh = MB.to_array_mesh(m, {"bones": true, "cpu_morphs": true})
	var mm: Array = am.get_meta("morph", [])
	print("S surf=", am.get_surface_count(), " meta=", mm.size())
	for e in mm:
		var dd: Array = (e as Dictionary).get("deltas", [])
		var nz := 0
		for a in dd:
			var v: PackedVector3Array = a
			for x in v:
				if x != Vector3.ZERO:
					nz += 1
		print("  deltas=", dd.size(), " nonzero=", nz)
	quit()
