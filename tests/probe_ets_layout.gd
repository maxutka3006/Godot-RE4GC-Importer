extends SceneTree
## Which record base is right for ETS: EtcModel.cpp says the records start at 0x10 with
## id at +0, no at +2, ang at +0x10, pos at +0x1C; the importer reads from 0x14 with id at
## +0x24. Both give the same ang and pos, so only id/no tell them apart. The script is the
## judge: r101.cpp calls getRoomEtcLadder(5, 6, 7), so those three slots must be ladders.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS := "/home/user/workspace/re4data/St1/r101.das"

const LADDER := [0x06, 0x08, 0x0A, 0x0C]


func _initialize() -> void:
	var stage: Dictionary = SL.load_stage(DAS)
	var das: Dictionary = RS.P.open_container(str(stage.get("path", "")))
	var b := PackedByteArray()
	for it in das.get("entries", []):
		if str(it.get("tag", "")) == "ETS":
			b = it["data"]
			break
	if b.is_empty():
		print("L no ETS")
		quit()
		return
	var n: int = (b[0] << 8) | b[1]
	print("L size=%d num=%d" % [b.size(), n])

	var a := _dump(b, n, 0x10)
	var c := _dump(b, n, 0x14)
	print("L A(0x10) ladder slots: ", _ladders(a))
	print("L B(0x14) ladder slots: ", _ladders(c))
	print("L A(0x10) ids: ", _ids(a))
	print("L B(0x14) ids: ", _ids(c))
	quit()


func _u16(b: PackedByteArray, o: int) -> int:
	return (b[o] << 8) | b[o + 1]


func _f(b: PackedByteArray, o: int) -> float:
	return RS._be_f(b, o)


## Reads `n` records from `base`, giving id, no and pos for each.
func _dump(b: PackedByteArray, n: int, base: int) -> Array:
	var out: Array = []
	for k in n:
		var o := base + k * 0x28
		if o + 0x28 > b.size():
			break
		var rid: int = _u16(b, o)
		var rno: int = _u16(b, o + 2)
		var pos := Vector3(_f(b, o + 0x1C), _f(b, o + 0x20), _f(b, o + 0x24)) * 0.001
		out.append({"id": rid, "no": rno, "pos": pos})
	return out


func _ladders(recs: Array) -> String:
	var s := PackedStringArray()
	for r in recs:
		var no: int = int(r["no"])
		if no == 5 or no == 6 or no == 7:
			s.append("no=%d id=0x%02x %s" % [no, int(r["id"]),
				"ladder" if LADDER.has(int(r["id"])) else "NOT a ladder"])
	return ", ".join(s)


func _ids(recs: Array) -> String:
	var s := PackedStringArray()
	for i in mini(recs.size(), 10):
		s.append("0x%02x/%d" % [int(recs[i]["id"]), int(recs[i]["no"])])
	return " ".join(s)
