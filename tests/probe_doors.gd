extends SceneTree
## Door sounds: the block layout of `doorse.dat` and the coefficient set the samples share.

const DR = preload("res://re4/Re4Door.gd")
const ADPCM = preload("res://re4/Re4Adpcm.gd")
const FOLDER := "/home/user/workspace/sndin"
const OUT := "/home/user/workspace/frames/doors/"

func _initialize() -> void:
	var hed := FileAccess.get_file_as_bytes(FOLDER.path_join("doorse.hed"))
	var dat := FileAccess.get_file_as_bytes(FOLDER.path_join("doorse.dat"))
	var t1 := ADPCM.be32(hed, 0)
	var t2 := ADPCM.be32(hed, 4)
	var count := ADPCM.be16(hed, t2)
	var ids: Array = []
	for i in count:
		ids.append(ADPCM.be16(hed, t2 + 2 + i * 2))
	print("P blocks=%d ids=%s" % [count, str(ids)])
	var total := 0
	for bi in count:
		var at := ADPCM.be32(hed, t1 + bi * 4)
		var blk: Dictionary = DR.block_entries(dat, at)
		if not bool(blk.get("ok", false)):
			print("P block %d FAILED %s" % [bi, String(blk.get("error", ""))])
			continue
		var line := "P b%02d id=%02d n=%d" % [bi, int(ids[bi]), int(blk["count"])]
		for si in int(blk["count"]):
			var e: Dictionary = blk["entries"][si]
			var pcm: Array = ADPCM.decode(dat, int(e["start"]), int(e["samples"]), blk["coefs"])
			var peak := 0
			var sq := 0.0
			var clip := 0
			for v in pcm:
				var a: int = absi(int(v))
				peak = maxi(peak, a)
				sq += float(v) * float(v)
				if a >= 32767:
					clip += 1
			var secs := float(pcm.size()) / float(e["rate"])
			total += pcm.size()
			line += " | s%d %.2fs rms %d clip %.2f%%" % [si, secs,
				int(sqrt(sq / maxf(1.0, float(pcm.size())))), 100.0 * float(clip) / maxf(1.0, float(pcm.size()))]
		print(line)
	var res: Dictionary = DR.import_folder(FOLDER, OUT)
	print("P import ok=%s streams=%d seconds=%.2f rate=%d err=%s" % [
		str(res["ok"]), int(res["streams"]), float(res["seconds"]), int(res["rate"]), String(res["error"])])
	print("P files=%s" % str(res["files"].slice(0, 4)))
	quit()
