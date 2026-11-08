extends SceneTree
## World extent of every room of a stage, from the placement records alone: cheap, no mesh is built.
## A room whose works sit around the far capture's centre is the one that owns the distant geometry.

const SL = preload("res://re4/StageLoader.gd")
const P = preload("res://re4/RE4BinaryParser.gd")

const DIR := "/home/user/workspace/re4data/St1"

func _initialize() -> void:
	var names: PackedStringArray = DirAccess.get_files_at(DIR)
	var list: Array = []
	for n in names:
		if n.to_lower().ends_with(".das"):
			list.append(n)
	list.sort()
	print("L rooms=%d" % list.size())
	var shown := false
	for n in list:
		var path: String = DIR + "/" + str(n)
		var g: Dictionary = P.open_container(path)
		if not g.get("ok", false):
			print("R %s open_fail" % n)
			continue
		var data := PackedByteArray()
		for it in g.get("entries", []):
			if str(it.get("tag", "")) == "SMD":
				data = it["data"]
				break
		if data.is_empty():
			print("R %s no_smd" % n)
			continue
		var smd: Dictionary = SL.parse_csmd(data)
		var ws: Array = smd.get("works", [])
		if ws.is_empty():
			print("R %s works=0" % n)
			continue
		if not shown:
			print("K keys=", ws[0].keys())
			shown = true
		var lo := Vector3(1e9, 1e9, 1e9)
		var hi := Vector3(-1e9, -1e9, -1e9)
		var near := 0
		for w in ws:
			var p: Vector3 = Vector3.ZERO
			if w.has("pos"):
				p = w["pos"]
			elif w.has("Pos"):
				p = w["Pos"]
			lo = lo.min(p)
			hi = hi.max(p)
			if absf(p.x + 5.5) < 60.0 and absf(p.z - 97.3) < 60.0:
				near += 1
		print("R %-12s works=%3d lo=(%.1f, %.1f, %.1f) hi=(%.1f, %.1f, %.1f) near=%d" % [n, ws.size(), lo.x, lo.y, lo.z, hi.x, hi.y, hi.z, near])
	quit()
