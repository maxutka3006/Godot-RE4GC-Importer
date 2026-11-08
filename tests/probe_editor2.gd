@tool
extends SceneTree

func _initialize() -> void:
	print("E hint=", Engine.is_editor_hint())
	var EXT := preload("res://re4/ExternalBins.gd")
	var MB := preload("res://re4/MeshBuilder.gd")
	var RC := preload("res://re4/Re4Character.gd")
	print("E cpu=", RC.use_cpu_morphs, " shapes=", RC.use_blend_shapes)
	var ext = EXT.new("res://../re4data/Evd")
	var data: PackedByteArray = ext.read_entry("em/pl00.drs", 0)
	print("E data=", data.size())
	var m = MB.parse(data)
	print("E parse=", m.get("ok"), " parts=", (m.get("parts", []) as Array).size())
	var am: ArrayMesh = MB.to_array_mesh(m, {"bones": true, "materials": []})
	print("E surf=", -1 if am == null else am.get_surface_count())
	var r: Dictionary = RC.build(m, null, "pl0000")
	print("E build ok=", r.get("ok"), " err=", r.get("error"), " surf=", r.get("surfaces"))
	quit()
