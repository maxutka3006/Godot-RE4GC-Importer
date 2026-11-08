extends SceneTree
## Counts the SMD work records of r101 before the WORK_NO_UNUSED filter, and shows where the
## placed works sit relative to the point the game stands Leon on.
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	print("C blocks type=", typeof(st.get("blocks")), " value=", st.get("blocks"))
	var blk = st.get("blk", {})
	print("C blk type=", typeof(blk), " size=", (blk.size() if blk is Dictionary or blk is Array else -1))
	var blocks: Array = []
	if blk is Dictionary:
		for k in blk.keys():
			blocks.append(blk[k])
	elif blk is Array:
		blocks = blk
	var total := 0
	var unused := 0
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	var near := 0
	for b in blocks:
		if not (b is Dictionary):
			continue
		var smd: Dictionary = b.get("smd", {})
		for w in smd.get("works", []):
			total += 1
			if int(w.get("work_no", -1)) == SL.WORK_NO_UNUSED:
				unused += 1
			var p: Vector3 = w.get("pos", Vector3.ZERO)
			lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
			hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
			var d := Vector2(p.x + 9.7, p.z - 1.963).length()
			if d < 6.0:
				near += 1
				print("C near d=%.2f work=%d pos=(%.2f, %.2f, %.2f)" % [d, int(w.get("work_no", -1)), p.x, p.y, p.z])
	print("C works=", total, " unused=", unused)
	print("C pos box x=", snappedf(lo.x, 0.1), "..", snappedf(hi.x, 0.1),
		" z=", snappedf(lo.z, 0.1), "..", snappedf(hi.z, 0.1))
	print("C works within 6 m of the player point=", near)
	quit()
