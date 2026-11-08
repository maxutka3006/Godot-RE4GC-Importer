extends SceneTree
## The import dialog at 200% interface scale, which is what an Android editor in landscape runs at:
## 2400x1080 of screen leaves a 1200x540 logical viewport. The rows used to sit in one VBox, so the
## event form (13 checkboxes plus two number fields) was 521 units tall and the Import button fell
## below the screen. Renders both layouts through the same path the plugin takes and prints the
## sizes and whether either one ends up scrolling.
const PL := preload("res://addons/re4_importer/plugin.gd")
const OUT := "/home/user/workspace/frames/opts/"

const LABELS := [
	"Camera and cuts",
	"Characters and motions",
	"Face morphs (CPU)",
	"Hair simulation (CPU)",
	"Jacket tails simulation (CPU)",
	"Holster strap simulation (CPU)",
	"Weapon in hand",
	"Room from the event name (r100s03 → r100)",
	"Room lights (from LIT)",
	"Shadows from room lights (LIT)",
	"Depth of field (from the cut's LIT)",
	"Room LIT when the event's .lit is missing",
	"Event sound (wav into the timeline)",
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	get_root().content_scale_factor = 2.0
	await process_frame
	var vp := get_root().get_visible_rect().size
	print("H viewport=%.0fx%.0f factor=%.1f" % [vp.x, vp.y, get_root().content_scale_factor])

	var one_body := VBoxContainer.new()
	one_body.add_theme_constant_override("separation", 6)
	for r in _rows():
		one_body.add_child(r)
	for r in _spins():
		one_body.add_child(r)
	await _shot(one_body, OUT + "one_column.png", vp, "one")

	var two_body := PL.compose_options(_rows(), _spins())
	await _shot(two_body, OUT + "two_columns.png", vp, "two")
	print("H saved")
	quit()


## The dialog as the plugin builds it: heading above, the form below, a ScrollContainer only when
## the form is bigger than the viewport allows, and the frame measured by the dialog itself.
func _shot(body: Control, path: String, vp: Vector2, tag: String) -> void:
	var d := AcceptDialog.new()
	d.title = "Import r100s03.evd"
	d.ok_button_text = "Import"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var head := Label.new()
	head.text = "What goes into the scene:"
	v.add_child(head)
	d.add_child(v)
	get_root().add_child(d)
	v.add_child(body)
	var want := body.get_combined_minimum_size()
	var body_size := PL.options_size(want, vp)
	var scrolled := body_size.y < want.y - 0.5 or body_size.x < want.x - 0.5
	if scrolled:
		v.remove_child(body)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(body_size)
		scroll.add_child(body)
		v.add_child(scroll)
	d.reset_size()
	var size := d.size
	size.x = mini(size.x, maxi(int(vp.x) - 24, 320))
	size.y = mini(size.y, maxi(int(vp.y) - 24, 240))
	d.popup_centered(size)
	await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(path)
	print("H %s want=%.0fx%.0f body=%s dialog=%s scrolled=%s" % [tag, want.x, want.y, body_size, d.size, scrolled])
	d.queue_free()
	await process_frame


func _rows() -> Array:
	var out: Array = []
	for t in LABELS:
		var cb := CheckBox.new()
		cb.text = t
		cb.button_pressed = true
		out.append(cb)
	return out


func _spins() -> Array:
	var out: Array = []
	for spec in [["Frame rate", 29.97], ["Unit scale (mm to m)", 0.001]]:
		var row := HBoxContainer.new()
		var lb := Label.new()
		lb.text = spec[0]
		lb.custom_minimum_size = Vector2(230, 0)
		row.add_child(lb)
		var sb := SpinBox.new()
		sb.value = spec[1]
		sb.custom_minimum_size = Vector2(150, 0)
		row.add_child(sb)
		out.append(row)
	return out
