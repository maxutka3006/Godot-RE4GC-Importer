extends SceneTree
## A bank packs its streams back to back, so the data of one ends exactly where the next header
## starts — no DVD block padding between them. The scanner used to require a header at the
## padded end, which no packed bank can satisfy, and the decoder refused any stream shorter than
## 0x8000. This builds such a bank and checks that it comes out as two streams.

const SND = preload("res://re4/Re4Sound.gd")


func _be32(h: PackedByteArray, at: int, v: int) -> void:
	h.encode_u8(at, (v >> 24) & 0xFF)
	h.encode_u8(at + 1, (v >> 16) & 0xFF)
	h.encode_u8(at + 2, (v >> 8) & 0xFF)
	h.encode_u8(at + 3, v & 0xFF)


func _header(samples: int, nibbles: int, rate: int, flag: int) -> PackedByteArray:
	var h := PackedByteArray()
	h.resize(0x80)
	_be32(h, 0x00, flag)
	_be32(h, 0x04, samples)
	_be32(h, 0x08, nibbles)
	_be32(h, 0x0C, rate)
	return h


func _initialize() -> void:
	var samples := 11200
	var nibbles := 12800 # 12800 * 0.875 = 11200, mono
	var bank := PackedByteArray()
	for i in 2:
		bank.append_array(_header(samples, nibbles, 32000, 4))
		var data := PackedByteArray()
		@warning_ignore("integer_division")
		data.resize(nibbles / 2)
		bank.append_array(data)
	var p := "/tmp/fake.sbb"
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(bank)
	f.close()
	var shd: Dictionary = SND.read_shd(bank, 0)
	print("B bank=%d header=0x80 exact=%d padded=%d" % [bank.size(), SND.data_exact(shd),
		SND.data_size(shd)])
	var sc: Dictionary = SND.scan(bank)
	var list: Array = sc["streams"]
	print("B scan ok=%s count=%d" % [str(sc["ok"]), list.size()])
	for s in list:
		print("B   at=0x%x size=%d rate=%d samples=%d" % [int(s["offset"]), int(s["size"]),
			int(s["rate"]), int(s["samples"])])
	var r: Dictionary = SND.import_file(p, "/tmp/fake_out")
	print("B import ok=%s kind=%s streams=%d rate=%d seconds=%.3f err=%s" % [str(r["ok"]),
		String(r["kind"]), int(r["streams"]), int(r["rate"]), float(r["seconds"]),
		String(r["error"])])
	quit()
