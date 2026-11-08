extends SceneTree
## Prints the real shape of a parsed bin: the type of `parts`, the keys of one part, and what
## MeshBuilder.surface_arrays actually returns, so the ground probe measures instead of guessing.
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const MB = preload("res://re4/MeshBuilder.gd")

const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var c: Dictionary = P.open_container(PATH)
	var d: PackedByteArray
	for e in c["entries"]:
		if String(e.get("tag", "")) == "SMD":
			d = e["data"]
			break
	var smd: Dictionary = SL.parse_csmd(d)
	var offs: Array = []
	for i in int(smd.get("n_bin", 0)):
		offs.append(SL.bin_offset(d, smd, i))
	var got := 0
	for i in int(smd.get("n_bin", 0)):
		var o: int = int(offs[i])
		var end: int = int(offs[i + 1]) if i + 1 < offs.size() else d.size()
		if end <= o:
			continue
		var m: Dictionary = MB.parse(d.slice(o, end))
		if not m.get("ok", false) or int(m.get("n_vtx", 0)) == 0:
			continue
		print("D bin=", i, " n_vtx=", m["n_vtx"], " parts_type=", typeof(m.get("parts")),
			" parts_size=", m.get("parts", []).size())
		var parts: Variant = m.get("parts")
		if parts is Array:
			print("D part0 keys=", (parts[0] as Dictionary).keys() if parts.size() > 0 else "empty")
		elif parts is Dictionary:
			var ks: Array = (parts as Dictionary).keys()
			print("D part keys=", ks.slice(0, mini(8, ks.size())))
			if ks.size() > 0:
				print("D part0 keys=", (parts[ks[0]] as Dictionary).keys())
		var sa: Variant = MB.surface_arrays(m, 0)
		print("D surface_arrays type=", typeof(sa))
		if sa is Dictionary:
			print("D sa keys=", (sa as Dictionary).keys())
			if (sa as Dictionary).has(Mesh.ARRAY_VERTEX):
				var v: PackedVector3Array = sa[Mesh.ARRAY_VERTEX]
				print("D verts=", v.size(), " first=", v[0] if v.size() > 0 else "none")
		got += 1
		if got >= 2:
			break
	quit(0)
