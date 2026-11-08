@tool
extends RefCounted
## A stand-in for the room's lighting.
##
## The game lights a room from its LIT records (the .das carries them; Re4Stage does not read them
## yet), so a freshly imported cutscene has no light at all and renders black. This adds the
## WorldEnvironment (procedural sky) and one DirectionalLight3D the scene needs to be readable.

static func add(root: Node3D) -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.35, 0.45, 0.62)
	sm.sky_horizon_color = Color(0.62, 0.63, 0.60)
	sm.ground_bottom_color = Color(0.18, 0.19, 0.17)
	sm.ground_horizon_color = Color(0.52, 0.52, 0.48)
	var sky := Sky.new()
	sky.sky_material = sm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.1
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	root.add_child(sun)
