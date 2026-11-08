extends SceneTree
## The event's bin table (not the asset table): these are the motions and sequences the packets name.
const P = preload("res://re4/RE4BinaryParser.gd")


func _initialize() -> void:
	var f := FileAccess.open("/home/user/workspace/re4data/Evd/r100s03.evd", FileAccess.READ)
	var d: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	var ev: Dictionary = P.parse_event(d)
	print("B ok=%s" % ev.get("ok", false))
	var items: Array = ev.get("items", [])
	print("B bins=%d" % items.size())
	for it in items.slice(0, 20):
		print("B %s %d" % [String(it.get("label", "?")), (it.get("data", PackedByteArray()) as PackedByteArray).size()])
	quit()
