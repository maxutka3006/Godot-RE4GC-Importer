extends SceneTree
const MB := preload("res://re4/MeshBuilder.gd")
const EXT := preload("res://re4/ExternalBins.gd")

func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd")
	var l: Dictionary = ext.lookup("event/model/ev0000/ev0001.bin")
	print("lookup=", str(l))
	var b: PackedByteArray = ext.read_entry(String(l.get("archive", "")), int(l.get("entry", 0)))
	var m: Dictionary = MB.parse(b)
	print("ok=", str(m.get("ok", false)), " shapes=", int(m.get("shapes", []).size()))
	var sh: Array = m.get("shapes", [])
	var sc: float = 1.0 / float(1 << int(m.get("shift", 0)))
	var v: PackedInt32Array = m.get("vtx", PackedInt32Array())
	for k in sh.size():
		var e: Dictionary = sh[k]
		var idx: PackedInt32Array = e.get("v", e.get("idx", PackedInt32Array()))
		var d: PackedInt32Array = e.get("d", e.get("delta", PackedInt32Array()))
		var mn := Vector3(1e9, 1e9, 1e9)
		var mx := -mn
		var mag := 0.0
		for j in idx.size():
			var vi: int = int(idx[j])
			var p := Vector3(v[vi * 4], v[vi * 4 + 1], v[vi * 4 + 2]) * sc
			mn = mn.min(p)
			mx = mx.max(p)
			mag = maxf(mag, Vector3(d[j * 3], d[j * 3 + 1], d[j * 3 + 2]).length() * sc)
		print("S%d n=%d box=(%.3f,%.3f,%.3f)-(%.3f,%.3f,%.3f) maxd=%.4f" % [k, idx.size(), mn.x, mn.y, mn.z, mx.x, mx.y, mx.z, mag])
