extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	print("const TABLE_SIZE=", P.TABLE_SIZE, " align_up(17)=", P.align_up(17))
	print("is_yz2(empty)=", P.is_yz2(PackedByteArray()))
	print("be_u32=", P.be_u32(PackedByteArray([0x12, 0x34, 0x56, 0x78]), 0))
	print("fmt=", "%x / %02x" % [48879, 10])
	quit(0)
