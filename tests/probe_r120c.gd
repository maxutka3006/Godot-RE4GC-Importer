extends SceneTree
## What r120.das actually contains: blocks, SMD, ETC, SAT — the room built 0 meshes.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

func _initialize() -> void:
	var st: Dictionary = SL.load_stage("/home/user/workspace/re4data/St1/r120.das")
	var keys: Array = st.keys()
	keys.sort()
	print("S ok=", st.get("ok", false), " err=", st.get("error", ""))
	print("S keys=", keys)
	for k in keys:
		var v = st[k]
		if v is Array:
			print("S   ", k, " n=", v.size())
		elif v is Dictionary:
			print("S   ", k, " n=", v.size(), " ", v.keys().slice(0, 8))
		elif v is PackedByteArray:
			print("S   ", k, " bytes=", v.size())
		else:
			print("S   ", k, "=", v)
	var rr: Dictionary = RS.build(st, {"build_meshes": true, "textures": false,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	print("S build meshes=", rr.get("meshes", 0), " tris=", rr.get("tris", 0), " err=", rr.get("error", ""))
	quit()
