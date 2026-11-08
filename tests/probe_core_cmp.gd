extends SceneTree
## Compares the debug and the retail core.das entry by entry: tag, size and the first bytes of
## every entry that differs, so the cockpit/HUD block can be found and decoded from the retail file.
const P = preload("res://re4/RE4BinaryParser.gd")
const A := "/home/user/workspace/re4data/etc/core.das"
const B := "/home/user/workspace/re4data/etc/core_retail.das"


func _initialize() -> void:
	var ca: Dictionary = P.open_container(A)
	var cb: Dictionary = P.open_container(B)
	if not ca.get("ok", false) or not cb.get("ok", false):
		print("C fail %s | %s" % [ca.get("error", ""), cb.get("error", "")])
		return
	var ea: Array = ca["entries"]
	var eb: Array = cb["entries"]
	print("C debug entries=%d size=%d" % [ea.size(), FileAccess.get_file_as_bytes(A).size()])
	print("C retail entries=%d size=%d" % [eb.size(), FileAccess.get_file_as_bytes(B).size()])
	var n: int = maxi(ea.size(), eb.size())
	var diff := 0
	for i in n:
		var ta: String = String(ea[i].tag) if i < ea.size() else "-"
		var tb: String = String(eb[i].tag) if i < eb.size() else "-"
		var sa: int = (ea[i].data as PackedByteArray).size() if i < ea.size() else -1
		var sb: int = (eb[i].data as PackedByteArray).size() if i < eb.size() else -1
		var slot: int = i + 4
		if ta != tb or sa != sb:
			diff += 1
			print("D i=%d slot=0x%02X debug=%s/%d retail=%s/%d" % [i, slot, ta, sa, tb, sb])
			if i < eb.size():
				print("  retail head %s" % String((eb[i].data as PackedByteArray).slice(0, 40).hex_encode()))
			if i < ea.size():
				print("  debug  head %s" % String((ea[i].data as PackedByteArray).slice(0, 40).hex_encode()))
		else:
			print("S i=%d slot=0x%02X %s/%d" % [i, slot, ta, sa])
	print("C diffs=%d" % diff)
	print("C done")
