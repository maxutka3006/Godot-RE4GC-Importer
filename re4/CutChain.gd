@tool
extends AnimationPlayer
## Plays the cuts of an event one after another.
##
## With "One animation per cut" the whole event is not a single track any more: every cut counts
## from 0 s, so no span lies between the last frame of one cut and the first frame of the next.
## In the single "cuts" animation that span is a normal interpolated segment, and at 60 fps it
## draws 1-2 frames of a pose the game never shows -- the game switches the cut outright.
##
## The importer fills `cut_order` with the cuts in packet order and puts the event's sound on the
## first one, which is where the game starts the wav too.

## The cuts in the order the event plays them, as animation names of this player.
@export var cut_order: PackedStringArray = []

var _at := 0


func _ready() -> void:
	if not animation_finished.is_connected(_on_finished):
		animation_finished.connect(_on_finished)
	_at = 0
	if not cut_order.is_empty() and has_animation(cut_order[0]):
		play(cut_order[0])


## Advance only when the cut that just ended is the one we are on: playing some other animation
## by hand must not skip a cut.
func _on_finished(name: StringName) -> void:
	if cut_order.is_empty() or _at >= cut_order.size():
		return
	if String(name) != String(cut_order[_at]):
		return
	_at += 1
	if _at < cut_order.size() and has_animation(cut_order[_at]):
		play(cut_order[_at])


## Start the event again from its first cut.
func restart() -> void:
	_at = 0
	if not cut_order.is_empty() and has_animation(cut_order[0]):
		play(cut_order[0])
