extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	if not st.get("ok", false):
		print("ETC load fail ", st.get("error", ""))
		quit()
		return
	for mode in [false, true]:
		var res: Dictionary = RS.build(st, {"collision": mode, "script_models": false})
		var r: Node3D = res.root
		var cnt := 0
		var sat := 0
		var tris := 0
		var stack: Array = [r]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for c in n.get_children():
				stack.append(c)
			if n is MeshInstance3D:
				cnt += 1
				if str(n.name) == "SAT":
					sat += 1
					var mm: ArrayMesh = n.mesh
					for si in mm.get_surface_count():
						@warning_ignore("integer_division")
						tris += mm.surface_get_array_len(si) / 3
		print("SAT mode=", mode, " ok=", res.ok, " polys=", int(res.stats.get("sat_polys", -1)),
			" files=", int(res.stats.get("sat_files", -1)), " satnodes=", sat,
			" sat_tris=", tris, " room_tris=", int(res.stats.triangles),
			" errs=", (res.stats.errors as Array).size())
		r.free()
	quit()
