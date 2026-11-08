extends SceneTree
## Retail vs debug r100.das: the entry list first (tag and size per index), then every TPL image
## compared by content hash. The r101 pair came out identical in all 112 palette slots, so this
## tells at once whether the retail build adds or changes any art.
const P = preload("res://re4/RE4BinaryParser.gd")
const TP = preload("res://re4/TplTexture.gd")
const DBG := "/home/user/workspace/re4data/St1/r100.das"
const RET := "/home/user/workspace/r100retail/r100.das"


func _tpl_hashes(e: Array) -> Array:
	var out: Array = []
	for it in e:
		if str(it.get("tag", "")) != "TPL":
			continue
		var t: Dictionary = TP.parse(it["data"])
		if not t.get("ok", false):
			out.append("bad-tpl")
			continue
		for tex in t.get("textures", []):
			var img: Image = TP.to_image(tex)
			if img == null:
				out.append("null")
			else:
				out.append("%dx%d:%d" % [img.get_width(), img.get_height(), hash(img.get_data())])
	return out


func _initialize() -> void:
	var a: Dictionary = P.open_container(DBG)
	var b: Dictionary = P.open_container(RET)
	var ea: Array = a.get("entries", [])
	var eb: Array = b.get("entries", [])
	print("C debug ok=%s entries=%d" % [str(a.get("ok", false)), ea.size()])
	print("C retail ok=%s entries=%d" % [str(b.get("ok", false)), eb.size()])
	var n: int = maxi(ea.size(), eb.size())
	var diffs := 0
	for i in n:
		var ta: String = "-"
		var sa: int = 0
		var tb: String = "-"
		var sb: int = 0
		if i < ea.size():
			ta = str(ea[i].get("tag", "?"))
			sa = int(ea[i].get("size", 0))
		if i < eb.size():
			tb = str(eb[i].get("tag", "?"))
			sb = int(eb[i].get("size", 0))
		if ta != tb or sa != sb:
			diffs += 1
			print("C %2d %s %8d -> %s %8d" % [i, ta, sa, tb, sb])
	print("C differing entries=%d" % diffs)
	var ha: Array = _tpl_hashes(ea)
	var hb: Array = _tpl_hashes(eb)
	print("C tpl images debug=%d retail=%d" % [ha.size(), hb.size()])
	var same := 0
	var differ: Array = []
	var m: int = mini(ha.size(), hb.size())
	for i in m:
		if ha[i] == hb[i]:
			same += 1
		else:
			differ.append(i)
	print("C same=%d differ=%d first=%s" % [same, differ.size(), str(differ.slice(0, 12))])
	quit(0)
