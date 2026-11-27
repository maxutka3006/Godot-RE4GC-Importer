extends SceneTree
## Which of Leon's parts are actually on screen in r100s03, and how big each one is. The event
## attaches ev0001/ev0002/ev0003/ev000e as separate parts (packet 4, SetParts), so the head that
## draws the face is not necessarily the one called "head".

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_run()


func _run() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	var rn: Node3D = res["root"]
	var keep: Node3D = null
	for c in rn.get_children():
		if String(c.name).begins_with("pl0000"):
			keep = c
	if keep == null:
		print("P no pl0000")
		quit()
		return
	for n in keep.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var b: AABB = mi.get_aabb()
		print("P %-10s vis=%-5s surf=%2d box=%.3f,%.3f,%.3f s=%.3f,%.3f,%.3f" % [
			String(mi.name), str(mi.visible), mi.mesh.get_surface_count(),
			b.position.x, b.position.y, b.position.z, b.size.x, b.size.y, b.size.z])
	quit()
