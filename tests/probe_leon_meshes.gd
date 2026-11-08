extends SceneTree
## Per-mesh state of Leon at 2.00 s: name, visibility in the tree, and where each mesh sits in the
## world. A character node standing in the right place with nothing on screen is either hidden
## part by part or has a piece flung across the level, and the two look the same from outside.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var anchors := {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"anchors": anchors})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "light_shadows": false, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.play("cuts")
	ap.seek(2.0, true)
	for i in 8:
		await process_frame
	var cam_inv := cam.global_transform.affine_inverse()
	print("V cam=(%.2f,%.2f,%.2f) fwd=%s fov=%.1f near=%.2f far=%.1f" % [
			cam.global_position.x, cam.global_position.y, cam.global_position.z,
			str((-cam.global_transform.basis.z).snapped(Vector3(0.01, 0.01, 0.01))),
			cam.fov, cam.near, cam.far])
	for nm in ["pl0000", "em1000"]:
		print("V === %s" % nm)
		var n: Node3D = rn.find_child(nm, true, false)
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var bb: AABB = mi.global_transform * mi.get_aabb()
			var c: Vector3 = bb.get_center()
			var in_cam: Vector3 = cam_inv * c
			print("M %-7s %-16s vis=%-5s c=(%8.2f,%6.2f,%8.2f) size=(%6.2f,%6.2f,%6.2f) camz=%7.2f" % [
					nm, String(mi.name), str(mi.is_visible_in_tree()),
					c.x, c.y, c.z, bb.size.x, bb.size.y, bb.size.z, in_cam.z])
	quit()
