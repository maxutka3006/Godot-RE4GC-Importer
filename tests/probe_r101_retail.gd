extends SceneTree
## Retail r101.das against the debug one: entry tags, SMD palettes, and a slot by slot
## comparison of the decoded textures (signature + mean brightness).

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")

const FILES := {
	"debug": "/home/user/workspace/re4data/St1/r101.das",
	"retail": "/home/user/workspace/retail_r101/r101.das",
}


func _pal_of(data: PackedByteArray, smd: Dictionary) -> Array:
	var tbl: int = int(smd.get("tpl_table", 0))
	if tbl <= 0 or tbl + 4 > data.size():
		return []
	var begin: int = tbl + P.be_u32(data, tbl)
	if begin < 0 or begin + 12 > data.size():
		return []
	return TP.palette_textures(data.slice(begin, data.size()))


func _stat(t) -> Dictionary:
	if t == null:
		return {"null": true}
	var img: Image = (t as Texture2D).get_image()
	var w: int = img.get_width()
	var h: int = img.get_height()
	var acc := 0.0
	var n := 0
	@warning_ignore("integer_division")
	for y in range(0, h, maxi(1, h / 8)):
		@warning_ignore("integer_division")
		for x in range(0, w, maxi(1, w / 8)):
			var c: Color = img.get_pixel(x, y)
			acc += (c.r + c.g + c.b) / 3.0
			n += 1
	return {"null": false, "w": w, "h": h, "mean": acc / maxf(1.0, float(n)), "sig": hash(img.get_data())}


func _initialize() -> void:
	var tables := {}
	for label in FILES:
		var path: String = FILES[label]
		var fa := FileAccess.open(path, FileAccess.READ)
		var size := 0
		if fa != null:
			size = fa.get_length()
			fa.close()
		var c: Dictionary = P.open_container(path)
		if not c.get("ok", false):
			print("R %s open failed %s" % [label, str(c.get("error", ""))])
			continue
		var tags := {}
		var texs := []
		for e in c.get("entries", []):
			var tg := str(e.tag)
			tags[tg] = int(tags.get(tg, 0)) + 1
			if tg == "TEX":
				texs.append("%d:%d" % [int(e.index), (e.data as PackedByteArray).size()])
		print("R %s size=%d entries=%d tags=%s tex=%s" % [label, size,
				(c.get("entries", []) as Array).size(), str(tags), ",".join(texs)])
		var best: Array = []
		var best_i := -1
		for e in c.get("entries", []):
			if str(e.tag) != "SMD":
				continue
			var data: PackedByteArray = e.data
			var smd: Dictionary = SL.parse_csmd(data)
			if not smd.get("ok", false):
				print("R %s smd=%d unparsed %s" % [label, int(e.index), str(smd.get("error", ""))])
				continue
			var pal := _pal_of(data, smd)
			var works: Array = smd.get("works", [])
			print("R %s smd=%d works=%d tpl_table=%d pal=%d" % [label, int(e.index),
					works.size(), int(smd.get("tpl_table", 0)), pal.size()])
			if pal.size() > best.size():
				best = pal
				best_i = int(e.index)
		var nonnull := 0
		var black := 0
		var means := []
		for i in best.size():
			var st := _stat(best[i])
			if bool(st.get("null", false)):
				means.append("%d:null" % i)
				continue
			nonnull += 1
			if float(st["mean"]) < 0.02:
				black += 1
			means.append("%d:%dx%d:%.3f" % [i, int(st["w"]), int(st["h"]), float(st["mean"])])
		print("R %s best smd=%d pal=%d nonnull=%d black=%d" % [label, best_i, best.size(), nonnull, black])
		print("R %s slots %s" % [label, " ".join(means)])
		tables[label] = best

	var dbg: Array = tables.get("debug", [])
	var ret: Array = tables.get("retail", [])
	var n: int = mini(dbg.size(), ret.size())
	var same := 0
	var diff := 0
	var flip := 0
	var rows := []
	for i in n:
		var a := _stat(dbg[i])
		var b := _stat(ret[i])
		if bool(a.get("null", false)) != bool(b.get("null", false)):
			flip += 1
			rows.append("%d:flip" % i)
			continue
		if bool(a.get("null", false)):
			continue
		if int(a["sig"]) == int(b["sig"]):
			same += 1
		else:
			diff += 1
			rows.append("%d:%.3f->%.3f" % [i, float(a["mean"]), float(b["mean"])])
	print("R compare slots=%d same=%d differ=%d nullflip=%d" % [n, same, diff, flip])
	print("R changed %s" % " ".join(rows))
	quit()
