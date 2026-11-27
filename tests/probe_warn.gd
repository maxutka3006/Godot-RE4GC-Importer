extends SceneTree
## Is there a way to read GDScript warnings from the runtime: what GDScript exposes, and whether a
## plain load() of a script with a warning reports anything.

const OUT := "res://tests/tmp/warnprobe"


func _initialize() -> void:
	print("== GDScript: методы и свойства со словом warn")
	for m in ClassDB.class_get_method_list("GDScript", true):
		var n := str(m.get("name", ""))
		if n.findn("warn") >= 0:
			print("M ", n)
	for p in ClassDB.class_get_property_list("GDScript", true):
		var n2 := str(p.get("name", ""))
		if n2.findn("warn") >= 0:
			print("P ", n2)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var fa := FileAccess.open(OUT + "/warnme.gd", FileAccess.WRITE)
	fa.store_string("extends Node\n\n## Integer division and a shadowed name on purpose.\nfunc f(floor: int) -> int:\n\tvar s := floor / 2\n\tvar t := 7\n\tt = t / 2\n\treturn s + t\n")
	fa.close()
	var t0 := Time.get_ticks_msec()
	var g = load(OUT + "/warnme.gd")
	print("load=", g != null, " ms=", Time.get_ticks_msec() - t0)
	if g != null:
		for name in ["get_warning_count", "get_warnings", "get_warning"]:
			print("has ", name, "=", g.has_method(name))
		if g.has_method("get_warning_count"):
			var c: int = int(g.get_warning_count())
			print("warnings=", c)
			for i in c:
				print("  ", str(g.get_warning(i)))
	print("== список кодов в настройках проекта")
	var props := ProjectSettings.get_property_list()
	var cnt := 0
	for p in props:
		var pn := str(p.get("name", ""))
		if pn.begins_with("debug/gdscript/warnings/"):
			cnt += 1
			if cnt <= 8:
				print("S ", pn)
	print("S total=", cnt)
	quit()
