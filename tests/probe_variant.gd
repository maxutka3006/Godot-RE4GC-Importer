extends SceneTree
## How many deck placements stay visible for each bridge variant. r100Init plus the room flag pick
## 37/38 or 23/44, and the .das holds both sets at once: if the 38 decks split into two halves, the
## pile is the two variants and not stacked copies.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	for v in [-1, 0, 1]:
		var r: Dictionary = RS.build(stage, {"block_area": -1, "room_works": false,
			"bridge_variant": v, "dedupe_near": 0.0})
		if not bool(r.get("ok", false)):
			print("B v=%d build failed: %s" % [v, str(r.get("error", ""))])
			continue
		var st: Dictionary = r["stats"]
		get_root().add_child(r["root"])
		await process_frame
		await process_frame
		var all := 0
		var vis := 0
		var vw: Array = []
		for mi in r["root"].find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			var s: Vector3 = m.get_aabb().size * (m as Node3D).global_transform.basis.get_scale()
			if absf(s.z - 17.0) > 2.5 or absf(s.x - 35.8) > 3.0:
				continue
			all += 1
			if m.visible:
				vis += 1
				vw.append(str(m.name))
		print("B v=%d placed=%d hidden=%d decks=%d visible=%d tris=%d" % [v,
			int(st.get("placed", 0)), int(st.get("hidden_works", 0)), all, vis,
			int(st.get("triangles", 0))])
		print("B v=%d vis=%s" % [v, ",".join(vw.slice(0, 40))])
		r["root"].free()
		await process_frame
	quit()
