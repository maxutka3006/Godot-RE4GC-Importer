extends SceneTree
func _initialize() -> void:
	var names := []
	for p in ProjectSettings.get_property_list():
		var n := String(p["name"])
		if n.find("skin") >= 0 or n.find("blend") >= 0 or n.find("mesh_lod") >= 0:
			names.append(n)
	print("PS_SKIN_BLEND=", names)
	var rs := []
	for m in RenderingServer.get_method_list():
		var n := String(m["name"])
		if n.find("skin") >= 0 or n.find("blend") >= 0:
			rs.append(n)
	print("RS_METHODS=", rs)
	var mi := []
	for m in MeshInstance3D.new().get_property_list():
		var n := String(m["name"])
		if n.find("skin") >= 0 or n.find("blend") >= 0:
			mi.append(n)
	print("MI_PROPS=", mi)
	quit()
