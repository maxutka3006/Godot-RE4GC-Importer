extends SceneTree
## Prints why the r120 events do not parse: the header and the parser's own error.

const EV = preload("res://re4/EvdImporter.gd")
const Parser = preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	for p in ["/home/user/workspace/re4data/Evd/r120s00.evd", "/home/user/workspace/re4data/Evd/r120s01.evd",
			"/home/user/workspace/re4data/Evd/r100s03.evd"]:
		var d := FileAccess.get_file_as_bytes(p)
		print("R ", p.get_file(), " size=", d.size(), " head=", d.slice(0, 5).get_string_from_ascii())
		var ev: Dictionary = Parser.parse_event(d)
		print("R   parse_event ok=", ev.get("ok", false), " err=", ev.get("error", ""),
				" items=", ev.get("items", []).size() if ev.get("items") != null else -1)
		var pk: Dictionary = EV.read_packets(d)
		print("R   packets ok=", pk.get("ok", false), " err=", pk.get("error", ""),
				" n=", pk.get("packets", []).size() if pk.get("packets") != null else -1)
		var cu: Dictionary = EV.new().read_cuts(p)
		print("R   cuts ok=", cu.get("ok", false), " err=", cu.get("error", ""),
				" n=", cu.get("cuts", []).size() if cu.get("cuts") != null else -1)
	quit()
