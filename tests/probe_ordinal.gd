extends SceneTree
## The records around index 89 of block 1 all carry WorkNo 0xFE ("not registered", scroll.cpp
## setObj), so the Scroll Tool cannot be numbering raw work indices: its NO has to walk the
## objects that actually reach the manager. This prints, for every block, the ordinal of each
## registered work (WorkNo not 0xFE / 0xFF) together with the world box of the mesh it builds, and
## then the same ordinal counted across all blocks in file order. The ground the user points at
## (NO 089) is the piece to look for: a wide, low box.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

func _initialize() -> void:
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
	var res: Dictionary = RS.build(st, {"textures": false})
	var root: Node3D = res["root"]
	# world box by "BlockNN/wIII"
	var boxes := {}
	for blk_node in root.get_children():
		for child in blk_node.get_children():
			if child is MeshInstance3D:
				var mi := child as MeshInstance3D
				boxes["%s/%s" % [blk_node.name, mi.name]] = mi.transform * mi.mesh.get_aabb()

	var global_ord := 0
	var reg_total := 0
	for bi in (st.get("blocks", []) as Array).size():
		var blk: Dictionary = st["blocks"][bi]
		var block_no := int(blk["block"])
		var node_name := "Block%02d" % block_no
		var ord := 0
		for w in blk["smd"]["works"]:
			var no := int(w["work_no"])
			if no == SL.WORK_NO_UNUSED:
				continue
			var idx := int(w["index"])
			var key := "%s/w%03d" % [node_name, idx]
			var box: AABB = boxes.get(key, AABB())
			var s: Vector3 = box.size
			if no != 254:
				reg_total += 1
				if ord >= 85 and ord <= 95:
					print("ORD b%d ord=%d i%d no=%d size=(%.1f,%.1f,%.1f) y=%.1f" % [
							block_no, ord, idx, no, s.x, s.y, s.z, box.position.y + s.y * 0.5])
				if global_ord >= 85 and global_ord <= 95:
					print("REG g=%d b%d i%d no=%d size=(%.1f,%.1f,%.1f)" % [
							global_ord, block_no, idx, no, s.x, s.y, s.z])
				ord += 1
				global_ord += 1
			if idx == 89 and block_no == 1:
				print("W089 b1 i89 no=%d size=(%.1f,%.1f,%.1f) at=(%.1f,%.1f,%.1f)" % [
						no, s.x, s.y, s.z, box.position.x, box.position.y, box.position.z])
	print("REG total=%d" % reg_total)
	root.free()
	quit()
