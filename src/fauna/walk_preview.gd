class_name WalkPreview
extends RefCounted
## Detached intent for the next light step. Like WalkerState, the remaining
## corners exclude the committed origin and include the destination.

enum Destination { NONE, FLOWER, PATCH, CANOPY, POND }

var origin: Vector2:
	get: return _origin
var route: PackedVector2Array:
	get: return _route.duplicate()
var target_position: Vector2:
	get: return _route[-1] if not _route.is_empty() else Vector2.INF
var target_id: String:
	get: return _target_id
var destination: Destination:
	get: return _destination
var reason: String:
	get: return _reason

var _origin: Vector2
var _route: PackedVector2Array
var _target_id: String
var _destination: Destination
var _reason: String


func _init(start: Vector2, status: String, kind := Destination.NONE,
		corners := PackedVector2Array(), flower := "") -> void:
	_origin = start
	_reason = status
	_destination = kind
	_route = corners.duplicate()
	_target_id = flower
