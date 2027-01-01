## The only writer of the clearing's status line.
## say(text) shows a message. advance(delta), called every frame, fades it out
## once it has stayed unchanged for SHOW_TIME seconds; keep_visible() restarts that time.
class_name GardenMessages
extends RefCounted

const SHOW_TIME: float = 8.0

var _world: LegacyGardenClearing
var _shown: String = ""
var _left: float = 0.0


func _init(clearing: LegacyGardenClearing) -> void:
	_world = clearing


func say(text: String) -> void:
	_world._message.text = text


func keep_visible() -> void:
	_left = SHOW_TIME


func advance(delta: float) -> void:
	var label: Label = _world._message
	if label.text != _shown:
		_shown = label.text
		_left = SHOW_TIME
	_left -= delta
	label.modulate.a = clampf(_left, 0.0, 1.0)
