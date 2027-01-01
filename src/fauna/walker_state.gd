class_name WalkerState
extends RefCounted
## Motion only. The owner's physical seed remains the sole record of charge and traits.

enum Activity { AT_SITE, WALKING, STRANDED, WEAVING }

const CAPACITY := CircuitSolver.MOBILE_CAPACITY
const REST_STEPS := 8
const MIN_CHARGE := 0.0625
const MATCH_TOLERANCE := 0.01

var position: Vector2
var activity := Activity.AT_SITE
var site_id: String  # Last site reached, retained while away.
var rest_steps := 0  # Once started, rest survives changes in donor voltage.
var weave_target := Vector2.INF
var destination_id := ""
var departure_potential := 0.0
var route := PackedVector2Array()  # Remaining corners, including the destination.
# One origin and scalar distance reproduce progress even around several corners.
var trip_start: Vector2
var trip_distance := 0.0
var _segment_start: Vector2
var _travelled := 0.0


static func matches_flower(charge: float, voltage: float) -> bool:
	return charge >= MIN_CHARGE and charge / CAPACITY >= voltage - MATCH_TOLERANCE


func _init(site: String, spot: Vector2) -> void:
	site_id = site
	position = spot


func copy() -> WalkerState:
	var state := WalkerState.new(site_id, position)
	state.activity = activity
	state.rest_steps = rest_steps
	state.weave_target = weave_target
	state.destination_id = destination_id
	state.departure_potential = departure_potential
	state.route = route.duplicate()
	state.trip_start = trip_start
	state.trip_distance = trip_distance
	state._segment_start = _segment_start
	state._travelled = _travelled
	return state


func follow(target: String, corners: PackedVector2Array) -> void:
	rest_steps = 0
	destination_id = target
	route = corners.duplicate()
	activity = Activity.WALKING
	trip_start = position
	trip_distance = 0.0
	_segment_start = position
	_travelled = 0.0


func replan(navigation: WalkerNavigation, target: Vector2) -> bool:
	var path := navigation.route(position, target)
	if path.is_empty():
		strand()
		return false
	follow(destination_id, path)
	return true


func strand() -> void:
	weave_target = Vector2.INF
	rest_steps = 0
	destination_id = ""
	route.clear()
	activity = Activity.STRANDED
	_clear_progress()


func _clear_progress() -> void:
	trip_start = Vector2.ZERO
	trip_distance = 0.0
	_segment_start = Vector2.ZERO
	_travelled = 0.0


## Measure from a fixed corner. Adding rounded Vector2 displacements each
## step can turn an exact 60 px diagonal into an eleven-step trip.
func advance(distance: float) -> void:
	if activity != Activity.WALKING or distance <= 0.0 or not is_finite(distance):
		return
	trip_distance += distance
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
	_clear_progress()
