extends SceneTree
## Checks that the new dialog options reach the importer: builds the same event twice, once with
## hair and the weapon on, once with both off, and prints what ended up in the scene.

const EI = preload("res://re4/EvdImporter.gd")
const SRC := "res://../re4data/Evd/r100s03.evd"


func _build(label: String, opts: Dictionary) -> void:
	var imp = EI.new()
	if opts.has("fps"):
		imp.fps = float(opts["fps"])
	var r: Dictionary = imp.build_event_scene(SRC, opts)
	if not r.get("ok", false):
		print("%s FAIL %s" % [label, r.get("error", "")])
		return
	var root: Node3D = null
	for k in r:
		if r[k] is Node3D:
			root = r[k]
			break
	var info: Dictionary = r.get("info", {})
	var wep := root.get_node_or_null("Characters/wep0200")
	var pl := root.get_node_or_null("Characters/pl0000")
	var names: Array = []
	if pl != null:
		for c in pl.get_children():
			names.append(String(c.name))
	print("%s cuts=%d anims=%d fps=%.2f wep=%s vis=%s parts=%s" % [label,
			int(info.get("cuts", 0)), int(info.get("animations", 0)),
			float(info.get("fps", 0.0)), str(wep != null),
			str(wep.visible) if wep != null else "-", str(names)])
	root.free()


func _initialize() -> void:
	_build("ON ", {"characters": true, "face_morphs": true, "hair": true, "weapon": true})
	_build("OFF", {"characters": true, "face_morphs": true, "hair": false, "weapon": false})
	_build("FPS", {"characters": true, "hair": true, "weapon": true, "fps": 60.0})
	quit()
