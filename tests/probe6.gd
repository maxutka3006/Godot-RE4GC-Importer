extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")
func _initialize() -> void:
	var c = P.open_container("/home/user/workspace/uploads/pl06.drs")
	var recs: Array = c.get("entries", [])
	print("container ok=", c.get("ok"), " err=", c.get("error"), " entries=", recs.size())
	var n := 0
	for rec in recs:
		if String(rec.get("tag", "")) != "BIN":
			continue
		n += 1
		var r: Dictionary = MB.parse(rec["data"])
		print("BIN idx ", rec.get("index"), " len ", (rec["data"] as PackedByteArray).size(),
			" ok=", r.get("ok"), " err=", r.get("error"),
			" parts=", (r.get("parts", []) as Array).size(), " tris=", MB.triangle_count(r) if r.get("ok") else -1)
	print("BIN всего: ", n)
	quit(0)
