class_name AudioCueEvent
extends RefCounted
## Presentation hook only. Positions are local to the clearing.

var cue: StringName
var position: Vector2


func _init(key: String, at: Vector2) -> void:
	cue = StringName(key.get_slice("/", 0))
	position = at
