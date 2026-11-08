extends SceneTree
## Checks the option plumbing: the model pick list of a .drs and the room toggles.

const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")


func _initialize() -> void:
	# --- the pick list the plugin offers for em10.drs ---
	var c: Dictionary = P.open_container("/home/user/workspace/re4data/em/em10.drs")
	var listed := 0
	var big: Array = []
	for e in c.entries:
		if e.tag != "BIN":
			continue
		var m: Dictionary = MB.parse(e.data)
		if not m.get("ok", false):
			continue
		listed += 1
		var tris := MB.triangle_count(m)
		if m.parts.size() >= 8:
			big.append([int(e.index), m.parts.size(), tris])
		if listed <= 3:
			print("BIN %d: %d parts, %d triangles" % [int(e.index), m.parts.size(), tris])
	print("readable BIN in em10.drs: ", listed)
	for b in big:
		print("  multi-part model: BIN %d, %d parts, %d triangles" % [b[0], b[1], b[2]])

	# --- the room toggles ---
	var st: Dictionary = SL.load_stage("/home/user/workspace/re4data/St1/r100.das")
	for o in [{"build_meshes": true, "textures": true}, {"build_meshes": true, "textures": false},
			{"build_meshes": false, "textures": false}]:
		var t0 := Time.get_ticks_msec()
		var r: Dictionary = RS.build(st, o)
		print("opts %s -> ok %s, meshes %d, placed %d, triangles %d, %d ms" % [
				str(o), str(r.ok), r.stats.meshes, r.stats.placed, r.stats.triangles,
				Time.get_ticks_msec() - t0])
		r.root.free()
	quit(0)
