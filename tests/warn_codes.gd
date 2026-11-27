extends SceneTree
## Every GDScript warning code the engine knows, as the project setting that controls it. Written
## so the escalation list is read from the engine instead of typed by hand.


func _initialize() -> void:
	var names: Array = []
	for p in ProjectSettings.get_property_list():
		var n := str(p.get("name", ""))
		if n.begins_with("debug/gdscript/warnings/"):
			names.append(n.trim_prefix("debug/"))
	names.sort()
	for n in names:
		print("S ", n)
	quit()
