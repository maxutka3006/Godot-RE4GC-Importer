extends SceneTree
## Reads the light environments of r100s03 out of the .evd's own asset table and prints the focus of
## every cut, to check that no loose etc/*.lit is needed any more.

const EI = preload("res://re4/EvdImporter.gd")
const FLT = preload("res://re4/Re4Filter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.read_cuts(EVD)
	var cuts: Array = ev.get("cuts", [])
	print("E ok=%s cuts=%d" % [str(ev.get("ok", false)), cuts.size()])
	var assets: Dictionary = imp.evd_assets(EVD)
	var lit := 0
	for nm in assets.keys():
		if String(nm).ends_with(".lit"):
			lit += 1
	print("E assets=%d lit=%d" % [assets.size(), lit])
	var i := 0
	for c in cuts:
		var nm := String(c.get("lit", ""))
		var blob: PackedByteArray = assets.get(nm, PackedByteArray())
		if blob.is_empty():
			print("E cut=%02d lit=%s MISSING" % [i, nm])
		else:
			var f: Dictionary = FLT.focus_of_lit(blob)
			print("E cut=%02d bytes=%d envs=%d m=%.2f lvl=%d mode=%d" % [i, blob.size(),
					FLT.envs_of_lit(blob).size(), float(f.get("metres", 0.0)),
					int(f.get("level", 0)), int(f.get("mode", 1))])
		i += 1
	print("E done")
	quit()
