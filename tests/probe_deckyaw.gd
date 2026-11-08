extends SceneTree
## Deck spans against the room bed: for every 35.8x4.4x17.0 instance print its group, node,
## world position and yaw, and print the same for the room works (BlockDAS*) that form the road.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"block_area": 1, "sat_ground": false, "textures": false})
	if not res.get("ok", false):
		print("Y fail %s" % str(res.get("error")))
		quit()
		return
	var root: Node3D = res["root"]
	get_root().add_child(root)
	await process_frame
	await process_frame
	await process_frame
	var deck := Vector3(35.83, 4.38, 16.97)
	var nd: int = 0
	var nr: int = 0
	for grp in root.get_children():
		var gn: String = str(grp.name)
		for mi in grp.get_children():
			if not (mi is MeshInstance3D):
				continue
			var mm: Mesh = (mi as MeshInstance3D).mesh
			if mm == null:
				continue
			var sz: Vector3 = mm.get_aabb().size
			var gt: Transform3D = (mi as Node3D).global_transform
			var yaw: float = rad_to_deg(gt.basis.get_euler().y)
			if sz.distance_to(deck) < 0.3:
				nd += 1
				print("Y deck n=%d grp=%s node=%s pos=(%.2f,%.2f,%.2f) yaw=%.1f" % [nd, gn, str(mi.name), gt.origin.x, gt.origin.y, gt.origin.z, yaw])
			if gn.begins_with("BlockDAS"):
				nr += 1
				print("Y bed n=%d node=%s pos=(%.2f,%.2f,%.2f) yaw=%.1f size=(%.1f,%.1f,%.1f)" % [nr, str(mi.name), gt.origin.x, gt.origin.y, gt.origin.z, yaw, sz.x, sz.y, sz.z])
	print("Y done decks=%d beds=%d" % [nd, nr])
	quit()
