extends SceneTree

const MB := preload("res://re4/MeshBuilder.gd")
const EI := preload("res://re4/EvdImporter.gd")
const EV := "res://../re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var ei = EI.new()
	var rc: Dictionary = ei.read_cuts(EV)
	print("cuts ok=", rc.get("ok", false), " bins=", (rc.get("bins", {}) as Dictionary).size())
	var bins: Dictionary = rc.get("bins", {})
	for nm in ["event/model/ev0000/ev0001.bin", "event/model/ev0000/ev0002.bin",
			"event/model/ev0000/ev0003.bin"]:
		if not bins.has(nm):
			print("MISSING ", nm)
			continue
		var d: PackedByteArray = bins[nm]
		var m: Dictionary = MB.parse(d)
		print("=== ", nm, " size=", d.size(), " ok=", m.get("ok", false), " err=", m.get("error", ""))
		if not m.get("ok", false):
			continue
		var shapes: Array = m.get("shapes", [])
		var tot := 0
		for sh in shapes:
			tot += sh.size()
		print("  n_vtx=", m.get("n_vtx", -1), " parts=", (m.get("parts", []) as Array).size(),
				" shapes=", shapes.size(), " entries=", tot)
		if shapes.size() > 0:
			print("  sh0=", shapes[0].size(), " first=", shapes[0][0] if shapes[0].size() > 0 else null)
	quit()
