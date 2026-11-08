extends SceneTree
## Which entries of the two r101.das builds actually differ, byte for byte.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const A := "/home/user/workspace/re4data/St1/r101.das"
const B := "/home/user/workspace/retail_r101/r101.das"


func _initialize() -> void:
	var ca: Dictionary = P.open_container(A)
	var cb: Dictionary = P.open_container(B)
	var ea: Array = ca.get("entries", [])
	var eb: Array = cb.get("entries", [])
	print("E entries debug=%d retail=%d" % [ea.size(), eb.size()])
	var same := 0
	var diff := 0
	for i in mini(ea.size(), eb.size()):
		var x: Dictionary = ea[i]
		var y: Dictionary = eb[i]
		var da: PackedByteArray = x["data"]
		var db: PackedByteArray = y["data"]
		if hash(da) == hash(db):
			same += 1
			continue
		diff += 1
		var n: int = mini(da.size(), db.size())
		var k := 0
		var first := -1
		for j in n:
			if da[j] != db[j]:
				k += 1
				if first < 0:
					first = j
		print("E i=%d tag=%s/%s size=%d/%d diffbytes=%d first=%d" % [i, str(x["tag"]), str(y["tag"]),
				da.size(), db.size(), k, first])
	print("E same=%d diff=%d" % [same, diff])
	# the whole files: where they part ways outside the entry payloads
	var fa := FileAccess.get_file_as_bytes(A)
	var fb := FileAccess.get_file_as_bytes(B)
	var total := 0
	var first_big := -1
	for j in mini(fa.size(), fb.size()):
		if fa[j] != fb[j]:
			total += 1
			if first_big < 0:
				first_big = j
	print("E filebytes diff=%d first=%d" % [total, first_big])
	quit()
