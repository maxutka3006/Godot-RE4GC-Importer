extends SceneTree
## The black palette slots of r101: which GX format they are, and which parts ask for them.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")

const DAS := "/home/user/workspace/retail_r101/r101.das"


func _mean(t) -> float:
	if t == null:
		return -1.0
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
	return acc / maxf(1.0, float(n))


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	var data := PackedByteArray()
	var smd := {}
	for e in c.get("entries", []):
		if str(e.tag) == "SMD":
			data = e.data
			smd = SL.parse_csmd(data)
			break
	if smd.is_empty():
		print("K no smd")
		quit()
		return
	var tbl: int = int(smd["tpl_table"])
	var begin: int = tbl + P.be_u32(data, tbl)
	var chunk: PackedByteArray = data.slice(begin, data.size())
	var desc: Dictionary = TP.parse(chunk)
	var texs: Array = TP.palette_textures(chunk)
	var items: Array = desc.get("textures", [])
	print("K slots=%d desc=%d" % [texs.size(), items.size()])
	var black := {}
	var fmt_of_black := {}
	for i in mini(texs.size(), items.size()):
		var m := _mean(texs[i])
		var it: Dictionary = items[i]
		if m < 0.02:
			black[i] = true
			var f := str(it.get("fmt_name", "?"))
			fmt_of_black[f] = int(fmt_of_black.get(f, 0)) + 1
			print("K black i=%d %s %dx%d" % [i, f, int(it["width"]), int(it["height"])])
	print("K black_formats %s" % str(fmt_of_black))
	# which parts ask for a black slot, and how many records that touches
	var want := {}
	var works_hit := 0
	for w in smd.get("works", []):
		var hit := false
		for b in w.get("parts", []):
			var t: int = int(b.get("tex_id", -1))
			if t < 0:
				continue
			hit = true
			want[t] = int(want.get(t, 0)) + 1
		if hit:
			works_hit += 1
	var rows := []
	for t in want:
		rows.append("%d:%d%s" % [t, int(want[t]), "*" if black.has(t) else ""])
	rows.sort()
	print("K works_with_parts=%d tex_ids=%s" % [works_hit, " ".join(rows)])
	quit()
