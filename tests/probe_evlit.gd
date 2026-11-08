extends SceneTree
## What the .evd itself carries: the item labels (inline bins) and every SET_LIT packet's name and
## cut field. Decides whether the per-cut light environments are reachable without the game files.

const EI = preload("res://re4/EvdImporter.gd")
const EVD = "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	var imp = EI.new()
	var d := FileAccess.get_file_as_bytes(EVD)
	var st: Dictionary = imp.read_packets(d)
	print("E ok=%s keys=%s" % [str(st.get("ok", false)), str(st.keys())])
	var bins: Dictionary = st.get("bins", {})
	print("E bins=%d" % bins.size())
	var keys: Array = bins.keys()
	keys.sort()
	for k in keys.slice(0, 40):
		print("BIN %s bytes=%d" % [str(k), (bins[k] as PackedByteArray).size()])
	var nl := 0
	for pk in st.get("packets", []):
		if int(pk.id) == 14:
			nl += 1
			print("LITPK cut=%d name=%s frames=%d" % [int(pk.get("cut", -1)), str(pk.get("name", "")), int(pk.get("frames", 0))])
	print("E lit_packets=%d" % nl)
	quit()
