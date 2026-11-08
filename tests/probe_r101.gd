extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"

func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	var ents: Array = c.get("entries", [])
	print("OPEN ok=%s entries=%d err=%s" % [c.get("ok", false), ents.size(), str(c.get("error", ""))])
	var tags := {}
	for e in ents:
		var t := str(e.get("tag", "?"))
		tags[t] = int(tags.get(t, 0)) + 1
	print("TAGS ", tags)
	var st: Dictionary = SL.load_stage(DAS, {})
	print("STAGE ok=%s room=%s blocks=%d common=%s" % [st.get("ok", false), str(st.get("room", "")),
			(st.get("blocks", []) as Array).size(), str((st.get("common_smd", {}) as Dictionary).get("ok", false))])
	for b in (st.get("blocks", []) as Array):
		print("BLK n=%d works=%d" % [int((b as Dictionary).get("block", -1)),
				int(((b as Dictionary).get("smd", {}) as Dictionary).get("works", []).size())])
	var res: Dictionary = RS.build(st, {"textures": true})
	print("BUILD ok=%s err=%s" % [res.get("ok", false), str(res.get("error", ""))])
	var s: Dictionary = res.get("stats", {})
	print("STATS records=%d placed=%d meshes=%d tris=%d no_bin=%d script=%d empty_tex=%d errs=%d" % [
			int(s.get("records", -1)), int(s.get("placed", -1)), int(s.get("meshes", -1)),
			int(s.get("triangles", -1)), int(s.get("no_bin", -1)), int(s.get("script_models", -1)),
			int(s.get("empty_tex", -1)), (s.get("errors", []) as Array).size()])
	for e in (s.get("errors", []) as Array):
		print("ERR ", str(e))
	quit()
