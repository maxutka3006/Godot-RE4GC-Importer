extends SceneTree
## Each cloth switch has to change the built scene, not just the dialog: the same event is built
## three times and the child nodes of Leon are compared.

const EI = preload("res://re4/EvdImporter.gd")
const SRC := "res://../re4data/Evd/r100s03.evd"


func _build(opts: Dictionary) -> Array:
	var imp = EI.new()
	var r: Dictionary = imp.build_characters(SRC, opts)
	if not r.get("ok", false):
		print("FAIL %s" % r.get("error", ""))
		return []
	var root: Node3D = r["root"]
	var names: Array = []
	var pl = root.get_node_or_null("pl0000")
	if pl == null:
		for c in root.get_children():
			if String(c.name).begins_with("pl"):
				pl = c
	if pl != null:
		for c in pl.get_children():
			names.append(String(c.name))
	root.free()
	return names


func _initialize() -> void:
	var a: Array = _build({"characters": true, "hair": true, "coat": true, "holster": false})
	print("A coat=on  holster=off  %s" % " ".join(a))
	var b: Array = _build({"characters": true, "hair": true, "coat": false, "holster": false})
	print("B coat=off holster=off  %s" % " ".join(b))
	var c: Array = _build({"characters": true, "hair": true, "coat": true, "holster": true})
	print("C coat=on  holster=on   %s" % " ".join(c))
	print("CHECK coat_on=%s coat_off=%s holster_on=%s holster_off=%s" % [
			a.has("CoatPendulum"), not b.has("CoatPendulum"),
			c.has("HolsterPendulum"), not a.has("HolsterPendulum")])
	quit()
