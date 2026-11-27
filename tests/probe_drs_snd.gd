extends SceneTree
## Does a model archive hold a CAPDSP stream? The same scan the sound importer runs, pointed at
## each entry of pl00.drs and em10.drs.
const P = preload("res://re4/RE4BinaryParser.gd")
const SND = preload("res://re4/Re4Sound.gd")


func _initialize() -> void:
	for p in ["/home/user/workspace/re4data/em/pl00.drs", "/home/user/workspace/re4data/em/em10.drs"]:
		var c: Dictionary = P.open_container(p)
		var hits := 0
		var per := {}
		for e in c.get("entries", []):
			var d: PackedByteArray = e.get("data", PackedByteArray())
			var sc: Dictionary = SND.scan(d)
			if bool(sc.get("ok", false)):
				hits += 1
				per[String(e.get("tag", "?"))] = int(per.get(String(e.get("tag", "?")), 0)) + 1
		print("S %s entries=%d streams_found=%d per_tag=%s" % [p.get_file(),
			c.get("entries", []).size(), hits, str(per)])
	quit()
