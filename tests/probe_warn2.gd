extends SceneTree
## Does the analyzer read the warning intensity at load time, so a runtime scanner can escalate a
## code to an error and catch it? And are all warnings of a script reported or only the first?

const OUT := "res://tests/tmp/warnprobe"


func _initialize() -> void:
	var path := OUT + "/warnme.gd"
	print("A enable=", ProjectSettings.get_setting("debug/gdscript/warnings/enable", true))
	print("A integer_division=", ProjectSettings.get_setting("debug/gdscript/warnings/integer_division", 0))
	print("A shadowed=", ProjectSettings.get_setting("debug/gdscript/warnings/shadowed_global_identifier", 0))
	ProjectSettings.set_setting("debug/gdscript/warnings/integer_division", 2)
	ProjectSettings.set_setting("debug/gdscript/warnings/shadowed_global_identifier", 2)
	ProjectSettings.set_setting("debug/gdscript/warnings/standalone_expression", 2)
	var got := ResourceLoader.load(path, "GDScript", ResourceLoader.CACHE_MODE_IGNORE)
	print("B load_after_error_intensity=", got != null)
	if got is GDScript:
		print("B can_instantiate=", (got as GDScript).can_instantiate())
	# what the script looks like when the analyzer refuses it
	var fa := FileAccess.open(OUT + "/errs.gd", FileAccess.WRITE)
	fa.store_string("extends Node\n\nfunc f(floor: int) -> int:\n\tvar s := floor / 2\n\t7\n\treturn s\n")
	fa.close()
	var got2 := ResourceLoader.load(OUT + "/errs.gd", "GDScript", ResourceLoader.CACHE_MODE_IGNORE)
	print("C several_warnings_in_one_script=", got2 != null)
	quit()
