extends SceneTree
## The stage is five .dat files next to r100.das. This reads each as a container and as a bare
## SMD body, so we learn whether the room's real geometry/palette lives there instead of the .das.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DIR := "res://../re4data/St1/"


func _try(data: PackedByteArray, ofs: int, label: String) -> void:
	if ofs + 0x10 > data.size():
		return
	var smd: Dictionary = SL.parse_csmd(data.slice(ofs, data.size()))
	print("  %s ofs=%x ok=%s nModel=%d tpl=%x bin=%x" % [label, ofs, str(smd.get("ok", false)),
			int(smd.get("n_model", 0)), int(smd.get("tpl_table", 0)), int(smd.get("bin_table", 0))])


func _initialize() -> void:
	for i in 5:
		var path: String = DIR + "r100_%02d.dat" % i
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			print("MISS %s" % path)
			continue
		var data: PackedByteArray = f.get_buffer(f.get_length())
		f.close()
		var head := ""
		for k in 32:
			head += "%02x " % data[k] if k < data.size() else ""
		print("DAT %d size=%d head=%s" % [i, data.size(), head])
		_try(data, 0, "bare")
		_try(data, 0x20, "at20")
		# container maybe
		var c: Dictionary = P.open_container(path)
		if c.get("ok", false):
			var tags: Dictionary = {}
			for e in c.get("entries", []):
				var t := String(e["tag"])
				tags[t] = int(tags.get(t, 0)) + 1
			print("  container ok tags=%s" % str(tags))
		else:
			print("  container no: %s" % String(c.get("error", "")))
	quit()
