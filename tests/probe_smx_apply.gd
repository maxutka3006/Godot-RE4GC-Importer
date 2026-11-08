extends SceneTree
## Checks that the three SMX parameters reach the scene: ot_type as material render_priority, the
## light mask as layer bits, and the alpha flag as a scissor.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")

const ROOMS := [["r101", "/home/user/workspace/re4data/St1/r101.das"],
		["r100", "/home/user/workspace/re4data/St1/r100.das"]]


func _initialize() -> void:
	for r in ROOMS:
		var st: Dictionary = SL.load_stage(str(r[1]))
		var res: Dictionary = RS.build(st, {"textures": false, "lights": true, "etc_models": false})
		var stats: Dictionary = res.stats
		var root: Node3D = res.root
		var prio := {}
		var layers := {}
		var scissor := 0
		for n in _all(root):
			if n is MeshInstance3D:
				var mi: MeshInstance3D = n
				layers[mi.layers] = int(layers.get(mi.layers, 0)) + 1
				for si in mi.get_surface_override_material_count():
					var m: Material = mi.get_surface_override_material(si)
					if m is BaseMaterial3D:
						var b: BaseMaterial3D = m
						if b.render_priority != 0:
							prio[b.render_priority] = int(prio.get(b.render_priority, 0)) + 1
						if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
							scissor += 1
		print("A %s placed=%d smx=%d meshes=%d" % [r[0], int(stats.placed), int(stats.get("smx", 0)),
				int(stats.meshes)])
		print("A   render_priority %s" % str(prio))
		print("A   layers %s" % str(layers))
		print("A   alpha scissor surfaces %d" % scissor)
		var lights := 0
		for n in _all(root):
			if n is Light3D:
				lights += 1
		print("A   lights %d" % lights)
	quit()


func _all(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
