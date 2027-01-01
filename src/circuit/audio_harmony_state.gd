class_name AudioHarmonyState
extends RefCounted
## A detached sustained mix, never an onset queue. Frequencies in Hz.

var _chords: Dictionary[StringName, PackedFloat32Array] = {}
var chords: Dictionary[StringName, PackedFloat32Array]:
	get: return _chords


func _init(sanctuary: GardenSanctuary) -> void:
	if sanctuary.resting:
		_chords[sanctuary.resident_id] = PackedFloat32Array([174.61, 220.0, 261.63, 329.63])
	_chords.make_read_only()
