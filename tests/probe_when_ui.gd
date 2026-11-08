extends SceneTree
## Walks the same path the dialog does: the option dict the plugin builds for a room goes into
## Re4Stage.build, and the ScriptModels node should hold only what the chosen room state keeps.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")

const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _init() -> void:
	var stage: Dictionary = SL.load_stage(PATH)
	if not stage.get("ok", false):
		print("U stage error ", stage.get("error", ""))
		quit()
		return
	var cases := [
		{"name": "fresh room", "room_flag_10": false, "eff_country": false},
		{"name": "officers dead", "room_flag_10": true, "eff_country": false},
		{"name": "country", "room_flag_10": false, "eff_country": true},
	]
	for c in cases:
		var o := {"build_meshes": false, "textures": false, "script_models": true,
				"room_flag_10": bool(c["room_flag_10"]), "eff_country": bool(c["eff_country"]),
				"block": -1}
		var res: Dictionary = RS.build(stage, o)
		if not res.get("ok", false):
			print("U %s error %s" % [c["name"], res.get("error", "")])
			continue
		var root: Node3D = res["root"]
		var names: Array = []
		for n in root.get_node("ScriptModels").get_children():
			names.append(String(n.name))
		names.sort()
		print("U %-14s nodes=%d %s" % [c["name"], names.size(), str(names)])
		root.free()
	quit()
