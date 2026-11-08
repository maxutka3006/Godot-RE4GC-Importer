extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	print("start ", Time.get_ticks_msec())
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	print("bytes ", d.size(), " first ", d.slice(0, 5).get_string_from_ascii(), " ", Time.get_ticks_msec())
	var imp = EI.new()
	var st: Dictionary = imp.read_packets(d)
	print("packets ", (st.get("packets", []) as Array).size(), " ", Time.get_ticks_msec())
	quit()
