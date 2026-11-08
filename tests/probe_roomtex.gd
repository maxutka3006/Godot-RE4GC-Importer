extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

func be32(b: PackedByteArray, o: int) -> int:
	return (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3]

func be16(b: PackedByteArray, o: int) -> int:
	return (b[o] << 8) | b[o + 1]

func _initialize() -> void:
	var path := "/home/user/workspace/re4data/St1/r101.das"
	if not FileAccess.file_exists(path):
		path = "/home/user/workspace/uploads/r101.das"
	var c: Dictionary = P.open_container(path)
	var tex: PackedByteArray = PackedByteArray()
	for e in c.get("entries", []):
		if str(e.get("tag", "")) == "TEX":
			tex = e.get("data", PackedByteArray())
	if tex.is_empty():
		print("RT no TEX chunk")
		quit()
		return
	print("RT size=%d ver=%d ofsId=%d ofsTpl=%d ofsAnm=%d" % [tex.size(), be32(tex, 0), be32(tex, 4), be32(tex, 8), be32(tex, 12)])
	var oid := be32(tex, 4)
	var otpl := be32(tex, 8)
	var nid := be32(tex, oid)
	var ntpl := be32(tex, otpl)
	print("RT ids=%d tpls=%d" % [nid, ntpl])
	for i in range(mini(nid, 40)):
		var e0 := oid + 4 + i * 8
		var id := be16(tex, e0)
		var x2 := be16(tex, e0 + 2)
		var x4 := be32(tex, e0 + 4)
		var tofs := be32(tex, otpl + 4 + i * 4)
		var tb := otpl + tofs
		var ver := be32(tex, tb)
		var nd := be32(tex, tb + 4)
		var da := be32(tex, tb + 8)
		var w := -1
		var h := -1
		var fmt := -1
		if nd > 0 and da > 0 and tb + da + 8 <= tex.size():
			var d0 := tb + da
			var th := be32(tex, d0)
			var hp := tb + th
			if hp + 8 <= tex.size():
				h = be16(tex, hp)
				w = be16(tex, hp + 2)
				fmt = be32(tex, hp + 4)
		print("RT id=%d x2=%d x4=%d tplver=%d nd=%d w=%d h=%d fmt=%d" % [id, x2, x4, ver, nd, w, h, fmt])
	var st: Dictionary = SL.load_stage(path)
	print("RT stage keys=%s" % str(st.keys()))
	if st.has("textures"):
		var tx: Array = st["textures"]
		print("RT smd_texs=%d" % tx.size())
	quit()
