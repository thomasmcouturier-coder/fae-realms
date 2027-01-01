class_name WalkerState
extends RefCounted
## Motion only. The owner's physical seed remains the sole record of charge and traits.

enum Activity { AT_SITE, WALKING, STRANDED }

const CAPACITY := 0.25

var position: Vector2
var activity := Activity.AT_SITE
var site_id: String  # Last site reached, retained while away.
var destination_id := ""
var departure_potential := 0.0
var route := PackedVector2Array()  # Remaining corners, including the destination.
var _segment_start: Vector2
var _travelled := 0.0


func _init(site: String, spot: Vector2) -> void:
	site_id = site
	position = spot


func copy() -> WalkerState:
	var state := WalkerState.new(site_id, position)
	state.activity = activity
	state.destination_id = destination_id
	state.departure_potential = departure_potential
	state.route = route.duplicate()
	state._segment_start = _segment_start
	state._travelled = _travelled
	return state


func follow(target: String, corners: PackedVector2Array) -> void:
	destination_id = target
	route = corners.duplicate()
	activity = Activity.WALKING
	_segment_start = position
	_travelled = 0.0


func strand() -> void:
	destination_id = ""
	route.clear()
	activity = Activity.STRANDED


## Measure from a fixed corner. Adding rounded Vector2 displacements each
## step can turn an exact 60 px diagonal into an eleven-step trip.
func advance(distance: float) -> void:
	if activity != Activity.WALKING or distance <= 0.0 or not is_finite(distance):
		return
	_travelled += distance
	while not route.is_empty():
		var length := _segment_start.distance_to(route[0])
		if _travelled < length:
			position = _segment_start.move_toward(route[0], _travelled)
			return
		_travelled -= length
		position = route[0]
		_segment_start = position
		route.remove_at(0)
	site_id = destination_id
	destination_id = ""
	activity = Activity.AT_SITE
	_travelled = 0.0
