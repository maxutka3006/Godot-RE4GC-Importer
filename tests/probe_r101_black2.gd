extends SceneTree
## Which r101 records actually draw with one of the black palette slots, and how much geometry
## that is. The parts live in the BIN models, so the work -> bin -> part -> tex_id chain is walked.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")
const MB = preload("res://re4/MeshBuilder.gd")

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
	var tbl: int = int(smd["tpl_table"])
	var chunk: PackedByteArray = data.slice(tbl + P.be_u32(data, tbl), data.size())
	var texs: Array = TP.palette_textures(chunk)
	var black := {}
	for i in texs.size():
		if _mean(texs[i]) < 0.02:
			black[i] = true
	print("K black=%d of %d" % [black.size(), texs.size()])
	var bins := {}
	for b in SL._scan_bins(data, smd):
		if b.get("ok", false):
			bins[int(b["id"])] = b
	print("K bins=%d works=%d" % [bins.size(), (smd.get("works", []) as Array).size()])
	var per_tex := {}
	var tris_black := 0
	var tris_all := 0
	var works_black := 0
	var works := 0
	var rows := []
	for w in smd.get("works", []):
		if int(w["work_no"]) == SL.WORK_NO_UNUSED:
			continue
		works += 1
		var hit: Dictionary = bins.get(int(w["bin"]), {})
		if hit.is_empty():
			continue
		var off: int = int(hit["offset"])
		var size: int = int(hit["size"])
		var m: Dictionary = MB.parse(data.slice(off, off + size))
		if not m.get("ok", false):
			continue
		var touches := false
		for pp in m.get("parts", []):
			var t: int = int(pp.get("tex_id", -1))
			per_tex[t] = int(per_tex.get(t, 0)) + 1
			var tri: int = int(pp.get("triangles", 0))
			tris_all += tri
			if black.has(t):
				tris_black += tri
				touches = true
		if touches:
			works_black += 1
			rows.append("%d:bin%d" % [int(w["index"]), int(w["bin"])])
	var top := []
	var keys: Array = per_tex.keys()
	keys.sort()
	for t in keys:
		top.append("%d:%d%s" % [t, int(per_tex[t]), "*" if black.has(t) else ""])
	print("K tex_ids %s" % " ".join(top))
	print("K works=%d works_on_black=%d tris=%d tris_black=%d" % [works, works_black, tris_all, tris_black])
	print("K first %s" % " ".join(rows.slice(0, 24)))
	quit()
