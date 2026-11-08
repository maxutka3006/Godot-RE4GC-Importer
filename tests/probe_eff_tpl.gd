extends SceneTree
## Checks that every ETC palette hidden in an .eff really parses: the EFF header says 0xB, the
## effect model table must name the id EtcModel.cpp asks for, and the TPL behind it must carry at
## least one image. Prints one line per pair plus a total.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var stage: Dictionary = SL.load_stage(PATH)
	var das: Dictionary = RS.P.open_container(str(stage.get("path", "")))
	var files: Dictionary = RS._etc_archive_files(das)
	var ok := 0
	var bad := 0
	for eid in RS.ETC_EFF_PAL:
		var pair: Array = RS.ETC_EFF_PAL[eid]
		var name := String(pair[0])
		if not files.has(name):
			print("T %02x %-10s MISSING" % [eid, name])
			continue
		var tpl: PackedByteArray = RS._eff_tpl(files[name], int(pair[1]))
		if tpl.size() <= 4:
			print("T %02x %-10s efm=%02x EMPTY" % [eid, name, int(pair[1])])
			bad += 1
			continue
		var texs: Array = TP.palette_textures(tpl)
		var ver: int = RS._be_u32(tpl, 0)
		print("T %02x %-10s efm=%02x tpl_size=%d ver=%08x images=%d" % [
			eid, name, int(pair[1]), tpl.size(), ver, texs.size()])
		if texs.size() > 0:
			ok += 1
		else:
			bad += 1
	print("T ok=%d bad=%d" % [ok, bad])
	quit()
