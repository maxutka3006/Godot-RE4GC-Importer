@tool
extends SceneTree
## Reproduces what the editor does to a script that is not in tool mode.

func _initialize() -> void:
	print("E hint=", Engine.is_editor_hint())
	var scr = load("res://re4/Re4Morph.gd")
	print("E script=", scr)
	var mi := MeshInstance3D.new()
	mi.set_script(scr)
	print("E has=", mi.has_method("setup"))
	mi.setup([])
	print("E after_setup")
	quit()
