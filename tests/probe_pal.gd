extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")

func _initialize() -> void:
	for path in ["res://../re4data/St1/r100.das", "res://../uploads/r120.das"]:
		var c = P.open_container(path)
		for e in c.entries:
			if e.tag != "SMD":
				continue
			var smd = SL.parse_csmd(e.data)
			if not smd.get("ok", false):
				continue
			var tbl = int(smd["tpl_table"])
			var begin = tbl + P.be_u32(e.data, tbl)
			var res = TP.palette_images(e.data.slice(begin, e.data.size()))
			var arr = res.get("textures", [])
			var with_alpha := 0
			for t in arr:
				if t.fmt_name == "I4" or t.fmt_name == "I8" or t.fmt_name == "IA4" or t.fmt_name == "IA8" or t.fmt_name == "CMPR":
					with_alpha += 1
			print("%s smd#%d pal@%x ok=%s n=%d alpha_capable=%d err=%s" % [
				path.get_file(), e.index, begin, res.ok, arr.size(), with_alpha, res.get("error", "")])
			for i in mini(6, arr.size()):
				print("   #%d %dx%d %s" % [arr[i].index, arr[i].width, arr[i].height, arr[i].fmt_name])
	quit()
