extends SceneTree
## How many blocks and deck pieces survive per streaming area. block_area already maps to the
## BLK connect entry, so each area should leave the game's MRAM set: the block plus neighbours.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _decks(root: Node) -> String:
	var n := 0
	var names: Array = []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var a: AABB = m.get_aabb()
		if absf(a.size.x - 35.83) < 0.6 and absf(a.size.z - 16.97) < 0.6:
			n += 1
			if names.size() < 6:
				names.append((mi as Node).name)
	return "%d [%s]" % [n, ",".join(names)]


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var a: Dictionary = RS.blk_areas(stage)
	var map: Dictionary = a.get("map", {})
	print("A areas=%d blocks=%d map=%s" % [int(a.get("areas", 0)), int(a.get("blocks", 0)), str(map)])
	var keys: Array = map.keys()
	keys.sort()
	for area in keys:
		var r: Dictionary = RS.build(stage, {"block_area": int(area)})
		if not bool(r.get("ok", false)):
			print("A area=%s failed: %s" % [str(area), str(r.get("error", ""))])
			continue
		var st: Dictionary = r["stats"]
		var line := "A area=%s set=%s placed=%d meshes=%d tris=%d" % [
				str(area), str(map[area]), int(st.get("placed", 0)),
				int(st.get("meshes", 0)), int(st.get("triangles", 0))]
		var root: Node = r.get("root", null)
		if root != null:
			line += " decks=" + _decks(root)
			root.queue_free()
		print(line)
	var r2: Dictionary = RS.build(stage, {"block_area": -1})
	if bool(r2.get("ok", false)):
		var st2: Dictionary = r2["stats"]
		var line2 := "A all placed=%d meshes=%d tris=%d" % [
				int(st2.get("placed", 0)), int(st2.get("meshes", 0)), int(st2.get("triangles", 0))]
		if r2.get("root") != null:
			line2 += " decks=" + _decks(r2["root"])
			(r2["root"] as Node).queue_free()
		print(line2)
	print("A done")
