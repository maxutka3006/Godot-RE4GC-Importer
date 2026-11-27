extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var ids: Array = (res.get("stats", {}) as Dictionary).get("stub_ids", [])
	print("STUBS ", ids)
	var _seen := {}
	var pal: Array = st.get("room_pal", [])
	for i in pal.size():
		var t: Variant = pal[i]
		if t == null: continue
		var im: Image = (t as Texture2D).get_image()
		var c: Color = im.get_pixel(0, 0)
		if c.r < 0.02 and c.g < 0.02 and c.b < 0.02:
			print("BLACKSLOT %d %dx%d a=%.2f" % [i, im.get_width(), im.get_height(), c.a])
	print("PAL n=%d" % pal.size())
	quit()
