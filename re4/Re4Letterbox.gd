@tool
extends CanvasLayer
## The console draws every shot into a 4:3 frame (`camera.cpp:98`, aspect fixed at 1.3333334) and the
## 16:9 output pads it with black on the sides: the whole 4:3 picture, nothing cropped. The camera
## here keeps its height, so the extra width would show room the game never showed — these two bars
## leave exactly the 4:3 window the original has.
const GAME_ASPECT := 4.0 / 3.0

var _left := ColorRect.new()
var _right := ColorRect.new()


func _ready() -> void:
	layer = 128
	for c in [_left, _right]:
		c.color = Color.BLACK
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	var bar: float = ceilf(maxf(0.0, (vs.x - vs.y * GAME_ASPECT) * 0.5))
	var top: float = ceilf(maxf(0.0, (vs.y - vs.x / GAME_ASPECT) * 0.5))
	_left.position = Vector2(0.0, 0.0)
	_left.size = Vector2(bar, vs.y)
	_right.position = Vector2(vs.x - bar, 0.0)
	_right.size = Vector2(bar, vs.y)
	# a window taller than 4:3 (a vertical phone) gets bars above and below instead
	_left.position.y = 0.0
	_left.size.y = vs.y - top
	_right.position.y = 0.0
	_right.size.y = vs.y - top
