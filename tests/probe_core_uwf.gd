extends SceneTree
## Header of the block that sits on CORE_COCKPIT_TEXTURE (slot 0x1D) and of the id texture
## blocks on 0x1E..0x27: version word and the three table offsets of IdTexData.
const P = preload("res://re4/RE4BinaryParser.gd")
const A := "/home/user/workspace/re4data/etc/core.das"


func _u32(d: PackedByteArray, p: int) -> int:
	if p + 4 > d.size():
		return -1
	return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3]


func _initialize() -> void:
	var c: Dictionary = P.open_container(A)
	var e: Array = c["entries"]
	for i in [25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35]:
		var d: PackedByteArray = e[i].data
		var w: Array = []
		for k in 6:
			w.append(_u32(d, k * 4))
		print("U i=%d slot=0x%02X tag=%s size=%d words=%s" % [i, i + 4, String(e[i].tag), d.size(), str(w)])
		print("  head %s" % String(d.slice(0, 32).hex_encode()))
	print("U done")
