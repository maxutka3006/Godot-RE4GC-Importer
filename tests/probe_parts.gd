extends SceneTree
## Part headers of obm1a00, straight from the event's own bin. The frame loses its mottling only
## when every 128x128 surface is flattened, and those surfaces blend with a flat alpha 0.60 - so the
## question is what the header says about them: colour texture, alpha mask (0x0E), cut-out flag.

const EI = preload("res://re4/EvdImporter.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const Parser = preload("res://re4/RE4BinaryParser.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var rm: Dictionary = imp.read_models(EVD)
	var models = rm.get("models", [])
	var bin_name := ""
	for e in models:
		var ed: Dictionary = e
		if String(ed.get("name", "")) == "obm1a00":
			bin_name = String(ed.get("bin", ""))
			break
	print("P bin=%s" % bin_name)
	var d := FileAccess.get_file_as_bytes(EVD)
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.get("items", []):
		bins[String(it.label)] = it.data
	var data: PackedByteArray = bins.get(bin_name, PackedByteArray())
	print("P bytes=%d" % data.size())
	if data.is_empty():
		print("P labels=%s" % str(bins.keys().slice(0, 12)))
		quit()
		return
	var mesh: Dictionary = MB.parse(data)
	print("P parse ok=%s err=%s parts=%d" % [str(mesh.get("ok", false)),
			String(mesh.get("error", "")), (mesh.get("parts", []) as Array).size()])
	var parts: Array = mesh.get("parts", [])
	var refs := {}
	for i in parts.size():
		var p: Dictionary = parts[i]
		var key := "flags=%d ref=%d atex=%d" % [int(p.get("flags", 0)), int(p.get("alpha_ref", 0)),
				int(p.get("alpha_tex", -1))]
		refs[key] = int(refs.get(key, 0)) + 1
		if i >= 26 and i <= 57:
			print("P s%d flags=0x%02x tex=%d bump=%d atex=%d stex=%d ref=%d stype=%d npoly=%d" % [
					i, int(p.get("flags", 0)), int(p.get("tex_id", -1)), int(p.get("bump_tex", -1)),
					int(p.get("alpha_tex", -1)), int(p.get("spec_tex", -1)),
					int(p.get("alpha_ref", 0)), int(p.get("spec_type", -1)),
					int(p.get("n_poly", 0))])
	for k in refs:
		print("P group %s x%d" % [k, refs[k]])
	quit()
