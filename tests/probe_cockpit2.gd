extends SceneTree
## Hex windows inside slot 0x1D, so the table layout after the id table (0x40..0x244) can be
## read: what sits at 0x260, 0x280, 0x2A0, 0x2C0, 0x2E0 and at 0x79660.
const P = preload("res://re4/RE4BinaryParser.gd")
const A := "/home/user/workspace/re4data/etc/core.das"


func _win(d: PackedByteArray, from: int, to: int) -> void:
	var p: int = from
	while p < to and p + 16 <= d.size():
		print("R %06X %s" % [p, String(d.slice(p, p + 16).hex_encode())])
		p += 16


func _initialize() -> void:
	var c: Dictionary = P.open_container(A)
	var d: PackedByteArray = (c["entries"][25] as Dictionary).data
	_win(d, 0x230, 0x2A0)
	print("R ---")
	_win(d, 0x2A0, 0x310)
	print("R --- end region")
	_win(d, 0x79640, 0x796C0)
	print("R --- last bytes")
	_win(d, d.size() - 64, d.size())
	print("R done")
