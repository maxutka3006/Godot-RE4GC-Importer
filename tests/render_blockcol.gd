extends SceneTree
## r100 with one colour per streamed block. The layer mask matters: Re4Stage maps the SMX
## LitSelectMask onto VisualInstance3D.layers, which is a *visibility* mask in Godot, so a room
## whose masks do not intersect the camera's cull mask renders as nothing at all.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const OUT := "/home/user/workspace/frames/blockcol/"

const COLOURS := {
	"Block00": Color(0.95, 0.35, 0.25),
	"Block01": Color(0.25, 0.65, 0.95),
	"Block02": Color(0.35, 0.85, 0.35),
	"Block03": Color(0.95, 0.85, 0.25),
	"Block04": Color(0.75, 0.40, 0.95),
	"ScriptModels": Color(0.20, 0.90, 0.85),
	"EtcModels": Color(0.95, 0.50, 0.80),
}

var cam: Camera3D

func _initialize() -> void:
	await _run()

func _all_mesh(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh != null:
			out.append(c)
		out.append_array(_all_mesh(c))
	return out

func _shot(pos: Vector3, look: Vector3, name: String, up: Vector3 = Vector3.UP) -> void:
	cam.global_position = pos
	cam.look_at(look, up)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT + name + ".png")
	print("R shot %s" % name)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.28, 0.10)
	var we := WorldEnvironment.new()
	we.environment = env
	get_root().add_child(we)

	var st: Dictionary = SL.load_stage("/home/user/workspace/re4data/St1/r100.das")
	var res: Dictionary = RS.build(st, {"textures": false, "empty_grey": true})
	var root: Node3D = res.root
	get_root().add_child(root)
	print("C ok=%s tris=%d" % [str(res.get("ok")), int(res.stats.get("triangles", 0))])

	var hidden := 0
	var shown := 0
	for child in root.get_children():
		var c: Color = COLOURS.get(str(child.name), Color(0.55, 0.55, 0.55))
		for mi in _all_mesh(child):
			if int(mi.layers) == 0:
				hidden += 1
			else:
				shown += 1
			mi.layers = 1
			var m := StandardMaterial3D.new()
			m.albedo_color = c
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = m
	print("C layers zero=%d nonzero=%d" % [hidden, shown])

	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	for mi in _all_mesh(root):
		var a: AABB = mi.mesh.get_aabb()
		var t: Transform3D = mi.global_transform
		for i in 8:
			var p: Vector3 = t * a.get_endpoint(i)
			lo = lo.min(p)
			hi = hi.max(p)
	var mid := (lo + hi) * 0.5
	print("C box lo=%s hi=%s" % [str(lo), str(hi)])

	cam = Camera3D.new()
	cam.fov = 55
	cam.far = 2000.0
	cam.near = 0.05
	cam.cull_mask = 0xFFFFFFFF
	get_root().add_child(cam)
	cam.current = true

	var span: float = maxf(hi.x - lo.x, hi.z - lo.z)
	await _shot(mid + Vector3(0.0, span * 1.15, 0.1), mid, "c1_top", Vector3(0.0, 0.0, -1.0))
	await _shot(mid + Vector3(span * 0.85, span * 0.55, span * 0.85), mid, "c2_iso")
	await _shot(Vector3(-20.0, 6.0, 24.0), Vector3(-10.0, 1.0, -6.0), "c3_road")
	print("R done")
	quit()
