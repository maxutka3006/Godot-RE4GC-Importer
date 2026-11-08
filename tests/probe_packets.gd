extends SceneTree
## Packets of r100s03 around the start: which one fires when, in which cut.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes(EVD)
	var sp: Dictionary = EI.read_packets(d)
	if not sp.get("ok", false):
		print("P FAIL %s" % str(sp.get("error", "")))
		quit()
		return
	var pks: Array = sp.get("packets", [])
	print("P packets=%d" % pks.size())
	var n := 0
	for pk in pks:
		var cut: int = int(pk.get("cut", -1))
		if cut > 1:
			continue
		print("P id=%02d flag=%08x cut=%d frame=%d size=%d name=%s" % [
				int(pk.get("id", -1)), int(pk.get("flag", 0)), cut, int(pk.get("frame", 0)),
				int(pk.get("size", 0)), String(pk.get("name", ""))])
		n += 1
		if n >= 40:
			break
	quit()
