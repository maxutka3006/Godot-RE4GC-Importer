extends SceneTree
## Formats of the texture slots the car's parts address: colour 2 with mask 3 (the 16 mottled
## surfaces) and colour 0 with masks 1/2 (the 10 panes). A flat alpha of 153/255 is 9*17, i.e. an
## IA4 nibble of 9, so the sheet may be an intensity+alpha tile rather than an RGBA picture.

const EI = preload("res://re4/EvdImporter.gd")
const Parser = preload("res://re4/RE4BinaryParser.gd")
const TP = preload("res://re4/TplTexture.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var rm: Dictionary = imp.read_models(EVD)
	var tpl_name := ""
	for e in rm.get("models", []):
		var ed: Dictionary = e
		if String(ed.get("name", "")) == "obm1a00":
			tpl_name = String(ed.get("tpl", ""))
			break
	print("T tpl=%s" % tpl_name)
	var d := FileAccess.get_file_as_bytes(EVD)
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.get("items", []):
		bins[String(it.label)] = it.data
	var tpl: PackedByteArray = bins.get(tpl_name, PackedByteArray())
	print("T tpl bytes=%d" % tpl.size())
	var r: Dictionary = TP.parse(tpl)
	print("T parse ok=%s err=%s" % [str(r.get("ok", false)), String(r.get("error", ""))])
	var texs: Array = r.get("textures", [])
	print("T slots=%d" % texs.size())
	for i in texs.size():
		var t: Dictionary = texs[i]
		var img: Image = TP.to_image(t)
		var lo := 1.0
		var hi := 0.0
		var rl := 1.0
		var rh := 0.0
		if img != null:
			@warning_ignore("integer_division")
			for y in range(0, img.get_height(), maxi(1, img.get_height() / 16)):
				@warning_ignore("integer_division")
				for x in range(0, img.get_width(), maxi(1, img.get_width() / 16)):
					var c: Color = img.get_pixel(x, y)
					lo = minf(lo, c.a)
					hi = maxf(hi, c.a)
					rl = minf(rl, c.r)
					rh = maxf(rh, c.r)
		print("T slot %d %dx%d %s alpha=%.2f..%.2f r=%.2f..%.2f" % [i, int(t.get("width", 0)),
				int(t.get("height", 0)), String(t.get("fmt_name", "?")), lo, hi, rl, rh])
	quit()
