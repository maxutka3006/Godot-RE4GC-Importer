extends SceneTree
## Raw root-joint values of the player's first cut against the camera position.

const EI = preload("res://re4/EvdImporter.gd")
const EXT = preload("res://re4/ExternalBins.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var mdl: Dictionary = imp.read_models(EVD)
	var ext = EXT.new(EVD.get_base_dir())
	var mc := {}
	for m in mdl.models:
		if String(m["name"]) != "pl0000":
			continue
		for e in m["mots"]:
			if int(e["cut"]) != 0:
				continue
			var fm = imp._motion(ext.path if ext.has_method("path") else EVD.get_base_dir(),
					ext, String(e["bin"]), mc)
			if fm == null:
				print("no motion")
				continue
			var j := -1
			for i in fm.joints.size():
				if int(fm.joints[i].kind) == 1:
					j = i
			print("M frames=%d root_joint=%d" % [int(fm.n_frames), j])
			if j >= 0:
				for f in [0, 5, 15, 40]:
					var v: Vector3 = fm.sample_vec(j, float(f))
					print("R f=%d raw=(%.2f,%.2f,%.2f)" % [f, v.x, v.y, v.z])
	quit()
