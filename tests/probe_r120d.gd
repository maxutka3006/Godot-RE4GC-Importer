extends SceneTree
## r120 has no BLK at all, so its geometry must come from the SMD tables the archive does carry.
## Count them first, then build, and write every line out flushed so a slow build still shows how
## far it got.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r120.das"
const LOG := "/home/user/workspace/r120d2.txt"

var f: FileAccess


func _initialize() -> void:
	_run()


func out(s: String) -> void:
	f.store_line(s)
	f.flush()


func _run() -> void:
	f = FileAccess.open(LOG, FileAccess.WRITE)
	out("start")
	var t0 := Time.get_ticks_msec()
	var stage: Dictionary = SL.load_stage(PATH)
	out("load %d ms ok=%s room=%s" % [Time.get_ticks_msec() - t0, str(stage.get("ok", false)),
			str(stage.get("room", "?"))])
	var com: Dictionary = stage.get("common_smd", {})
	out("common works=%d bins=%d pal=%d n_model=%d" % [
			(com.get("works", []) as Array).size(),
			(com.get("bins", {}) as Dictionary).size(),
			(com.get("palette", []) as Array).size(), int(com.get("n_model", -1))])
	var ent: Array = stage.get("entries", [])
	out("entries=%d blocks=%d" % [ent.size(), (stage.get("blocks", []) as Array).size()])
	for i in mini(ent.size(), 16):
		var e: Dictionary = ent[i]
		out("  e%d tag=%s size=%d" % [i, str(e.get("tag", "?")), int(e.get("size", -1))])
	var smx: Dictionary = stage.get("smx", {})
	out("smx works=%d" % (smx.get("works", {}) as Dictionary).size())
	var t1 := Time.get_ticks_msec()
	var rr: Dictionary = RS.build(stage, {})
	var st: Dictionary = rr.get("stats", {})
	out("build %d ms ok=%s err=%s" % [Time.get_ticks_msec() - t1, str(rr.get("ok", false)),
			str(rr.get("error", ""))])
	for k in ["records", "placed", "no_bin", "meshes", "triangles", "untextured", "script_models",
			"script_tris", "room_texs"]:
		out("  %s=%s" % [k, str(st.get(k, -1))])
	out("errors=" + str((st.get("errors", []) as Array).slice(0, 5)))
	out("done")
	quit()
