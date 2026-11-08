extends SceneTree
## The SAT header carries up to sixteen sub-file offsets, and the loader breaks at the first zero.
## Print them: if r100 holds several SAT sub-files and we read only one, the floor is only half read.

const SL = preload("res://re4/StageLoader.gd")
const ROOMS := ["r101", "r100"]


func _be32(d: PackedByteArray, p: int) -> int:
	return (int(d[p]) << 24) | (int(d[p + 1]) << 16) | (int(d[p + 2]) << 8) | int(d[p + 3])


func _initialize() -> void:
	for room in ROOMS:
		var path := "/home/user/workspace/re4data/St1/%s.das" % room
		var st: Dictionary = SL.load_stage(path, {})
		var data := PackedByteArray()
		for it in st.get("entries", []):
			if str(it.get("tag", "")) == "SAT":
				data = it.get("data", PackedByteArray())
		print("S %s sat_bytes=%d" % [room, data.size()])
		if data.size() < 0x14:
			print("S %s no sat data in entries" % room)
			continue
		print("S %s first=0x%02x bit7=%s" % [room, int(data[0]), str((int(data[0]) & 0x80) != 0)])
		var offs: Array = []
		for k in 16:
			if 4 + (k + 1) * 4 > data.size():
				break
			offs.append(_be32(data, 4 + k * 4))
		print("S %s offs=%s" % [room, str(offs)])
		var good := 0
		for o in offs:
			if int(o) != 0 and int(o) + 0x14 <= data.size():
				good += 1
		print("S %s usable_offsets=%d" % [room, good])
	print("S done")
	quit()
