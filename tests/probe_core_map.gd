extends SceneTree
## Every entry of core.das with its index, so the CORE_* constants of include/arc/core.h can be
## fitted to the file: CORE_COCKPIT_TEXTURE is 0x1D, CORE_CINESCO_ID 0x22, CORE_MESSAGE_WINDOW_ID 0x25.
const P = preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var c: Dictionary = P.open_container("/home/user/workspace/re4data/etc/core.das")
	if not c.get("ok", false):
		print("C fail %s" % c.get("error", ""))
		return
	var n: int = 0
	for e in c.entries:
		print("C %2d %s %d" % [int(e.index), str(e.tag), e.data.size()])
		n += 1
	print("C entries=%d" % n)
	print("C 0x1D=%s 0x22=%s 0x25=%s" % [_t(c, 0x1D), _t(c, 0x22), _t(c, 0x25)])
	quit()

func _t(c: Dictionary, i: int) -> String:
	for e in c.entries:
		if int(e.index) == i:
			return "%s/%d" % [str(e.tag), e.data.size()]
	return "out of range"
