extends SceneTree
## Where every character of r100s03 stands, and how many meshes each one keeps visible: a Ganado
## left at the origin would put his head inside Leon's, which is what the closeup shows.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	var rn: Node3D = res.get("root", null)
	if rn == null:
		print("C no root")
		quit()
		return
	# the tree has to hold the node before a frame: outside it global_position is the local one and
	# every body reads as 0,0,0, which is exactly what the first run of this probe printed
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(rn)
	for i in 3:
		await process_frame
	for c in rn.get_children():
		var vis := 0
		for n in c.find_children("*", "MeshInstance3D", true, false):
			if (n as MeshInstance3D).visible:
				vis += 1
		var head_at := ""
		for n in c.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if String(mi.name) == "head" and mi.visible:
				head_at = " head@%.3f,%.3f,%.3f" % [mi.global_position.x, mi.global_position.y,
						mi.global_position.z]
		print("C %-10s at %.3f,%.3f,%.3f visible=%d%s" % [String(c.name),
				c.global_position.x, c.global_position.y, c.global_position.z, vis, head_at])
	quit()
