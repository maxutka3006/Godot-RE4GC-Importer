extends SceneTree
## Does a block's work reference a bin in its own table, or in a namespace that continues from the
## shared SMD the way RoomSelectedObj.cs numbers them (entry.BIN_ID = BinID + binPos)?
const SL = preload("res://re4/StageLoader.gd")

func _initialize() -> void:
	var st: Dictionary = SL.load_stage("/home/user/workspace/re4data/St1/r100.das")
	print("P ok=%s blocks=%d" % [str(st.get("ok")), int(st.get("blocks", []).size())])
	var com: Dictionary = st.get("common_smd", {})
	var cb: Array = com.get("bins", [])
	print("P common bins=%d works=%d" % [cb.size(), int(com.get("smd", {}).get("works", []).size()) if com.has("smd") else -1])
	for block in st.get("blocks", []):
		var bins: Array = block.get("bins", [])
		var works: Array = block.get("smd", {}).get("works", [])
		var hi := -1
		var over := 0
		var common := 0
		var unused := 0
		for w in works:
			if int(w["work_no"]) == 0xFF:
				unused += 1
				continue
			if bool(w.get("common_bin", false)):
				common += 1
				continue
			var bi := int(w["bin"])
			if bi == 0xFF:
				continue
			hi = maxi(hi, bi)
			if bi >= bins.size():
				over += 1
		print("B block=%d bins=%d works=%d max_bin=%d over=%d common=%d unused=%d das=%s"
			% [int(block["block"]), bins.size(), works.size(), hi, over, common, unused, str(block.get("path", "?"))])
	quit()
