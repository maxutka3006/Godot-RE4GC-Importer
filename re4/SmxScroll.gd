extends MeshInstance3D
## Texture movement of a scroll record (cSmxWork Id 0): the palette slides across the surface by
## TexU/TexV per second (include/scroll.h 0x88/0x8C). Godot has no per-surface animation track that
## survives a shared mesh, so the offset is advanced here, on duplicated materials the node owns.
## uv1_offset is a Vector3 in Godot 4: only x and y carry the UV shift.

var speed := Vector3.ZERO


func _ready() -> void:
	set_process(speed != Vector3.ZERO)


func _process(delta: float) -> void:
	if mesh == null:
		return
	for si in mesh.get_surface_count():
		var m := get_surface_override_material(si) as BaseMaterial3D
		if m == null:
			continue
		m.uv1_offset = Vector3(fposmod(m.uv1_offset.x + speed.x * delta, 1.0),
				fposmod(m.uv1_offset.y + speed.y * delta, 1.0), 0.0)
