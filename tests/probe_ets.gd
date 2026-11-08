extends SceneTree
## Decodes the r101 ETS list: records of 0x28 bytes from 0x14,
## each scale(12) + ang(12) + pos(12) + id(u16 BE) + no(u16 BE).
const SL = preload("res://re4/StageLoader.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"

const NAMES := ["WINDOW00", "WOODBOX_SML", "WOODBOX_MDL", "DOOR00", "TANA00", "TANA01",
	"HASIGO00", "WINDOW07", "HASIGO01", "DOOR_SP00", "TAIMATU02", "LANTERN_A",
	"DENKYUU", "IRON_DOOR00", "SWITCH", "BARRED00", "LANTERN_B", "WOODBOX_BARREL",
	"DRAM", "DOOR01", "TAIMATU01", "TANA_BOX", "IRON_DOOR01", "IRON_DOOR02", "DOOR02",
	"TAIMATU03", "MEDAL00", "BARRED01"]


func _f(d: PackedByteArray, p: int) -> float:
	var b := PackedByteArray([d[p + 3], d[p + 2], d[p + 1], d[p]])
	return b.decode_float(0)


func _u16(d: PackedByteArray, p: int) -> int:
	return (int(d[p]) << 8) | int(d[p + 1])


func _initialize() -> void:
	var stage: Dictionary = SL.load_stage(PATH)
	for it in stage.get("entries", []):
		var tag := String(it.get("tag", ""))
		var d: PackedByteArray = it.get("data", PackedByteArray())
		if tag == "ETM":
			var r: Dictionary = P.parse_etm(d)
			print("D etm ok=", r.get("ok"), " files=", r.get("count"), " err=", r.get("error", ""))
		elif tag == "ETS":
			print("D ets num=%d size=%d" % [_u16(d, 0), d.size()])
			var p: int = 0x14
			var recs := 0
			var bad := 0
			var ids := {}
			var xmin := 1e9
			var xmax := -1e9
			var zmin := 1e9
			var zmax := -1e9
			while p + 0x28 <= d.size():
				var id: int = _u16(d, p + 0x24)
				var no: int = _u16(d, p + 0x26)
				var px: float = _f(d, p + 0x18)
				var py: float = _f(d, p + 0x1C)
				var pz: float = _f(d, p + 0x20)
				if id >= 0x68:
					bad += 1
				else:
					ids[id] = int(ids.get(id, 0)) + 1
					xmin = minf(xmin, px)
					xmax = maxf(xmax, px)
					zmin = minf(zmin, pz)
					zmax = maxf(zmax, pz)
					if recs < 10:
						print("D  id=0x%02x %-14s no=0x%02x pos=(%.0f, %.0f, %.0f)" %
								[id, NAMES[id] if id < NAMES.size() else "?", no, px, py, pz])
				recs += 1
				p += 0x28
			print("D ets recs=%d bad_ids=%d kinds=%d x=[%.0f..%.0f] z=[%.0f..%.0f]" %
					[recs, bad, ids.size(), xmin, xmax, zmin, zmax])
			print("D ets ids=", ids)
	quit()
