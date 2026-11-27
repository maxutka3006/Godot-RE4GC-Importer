extends SceneTree

const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")

func dump(tag: String, data: PackedByteArray) -> void:
	var m: Dictionary = MB.parse(data)
	if not m.get("ok", false):
		print("%s: %s" % [tag, m.get("error")])
		return
	var heads: Array = m.get("heads", [])
	var _maxb := -1
	for bone in m.get("bones_all", []):
		pass
	var maxw := -1
	for w in m.get("weights", []):
		for id in w.ids:
			maxw = maxi(maxw, int(id))
	print("%s: parts=%d heads=%d verts=%d tris=%d tex=%d maxWeightPart=%d" % [tag, m.get("n_parts", 0), heads.size(),
			m.get("n_vtx", 0), MB.triangle_count(m), int(m.get("n_tex", 0)), maxw])
	var par := []
	for i in mini(6, heads.size()):
		par.append("%d:p%d" % [i, int(heads[i].get("parent", -1))])
	print("    head of tree: ", str(par))

func _init() -> void:
	for f in ["/home/user/workspace/re4data/em/pl00.drs", "/home/user/workspace/re4data/em/em10.drs"]:
		var c: Dictionary = P.open_container(f)
		print(f.get_file(), " ok=", c.get("ok"), " entries=", (c.get("entries", []) as Array).size())
		var want := ["pl000a.bin", "pl000d.bin", "pl000l.bin", "pl000a.tpl", "em10rh00.bin", "em10lh03.bin", "wep0200.bin"]
		for it in c.get("entries", []):
			var lab := String(it.get("label", ""))
			for w in want:
				if lab.ends_with(w):
					print("   ", lab, " ", (it.get("data", PackedByteArray()) as PackedByteArray).size())
	quit()
