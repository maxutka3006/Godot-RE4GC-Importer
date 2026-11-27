extends SceneTree
const MD = preload("res://re4/Re4Midi.gd")
const ADPCM = preload("res://re4/Re4Adpcm.gd")
const DIR := "/home/user/workspace/sndin"
func _initialize() -> void:
	var hed := FileAccess.get_file_as_bytes(DIR + "/bio4midi.hed")
	var dat := FileAccess.get_file_as_bytes(DIR + "/bio4midi.dat")
	print("D hed=%d dat=%d" % [hed.size(), dat.size()])
	var raw: Array = []
	@warning_ignore("integer_division")
	for i in hed.size() / 4:
		raw.append(ADPCM.be32(hed, i * 4))
	print("D raw_offsets=%s" % str(raw))
	var offs: Array = MD.bank_offsets(hed)
	print("D banks=%d first=%s" % [offs.size(), str(offs.slice(0, 4))])
	for bi in mini(3, offs.size()):
		var at := int(offs[bi])
		print("D b%d at=%#x magic=%#x f24=%#x f2c=%#x f44=%#x f4c=%#x" % [bi, at,
			ADPCM.be32(dat, at), ADPCM.be32(dat, at + 0x24), ADPCM.be32(dat, at + 0x2C),
			ADPCM.be32(dat, at + 0x44), ADPCM.be32(dat, at + 0x4C)])
		var b: Dictionary = MD.block_layout(dat, at)
		print("D  layout=%s" % str(b))
	quit()
