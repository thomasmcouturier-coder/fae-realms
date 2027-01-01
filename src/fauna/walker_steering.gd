class_name WalkerSteering
extends RefCounted
## Evaluate all walkers against the same circuit frame. Never mutate its sites or edges.

const STEP_DISTANCE := 6.0
const DEPARTURE_RISE := 0.125
const CONTINUATION_RISE := 0.0625

var _sites: Array[CircuitGraph.Site]
var _potential: PackedFloat64Array
var _navigation: WalkerNavigation
var _index: Dictionary[String, int] = {}
var _neighbours: Dictionary[String, Array] = {}


func _init(graph: CircuitGraph, potential: PackedFloat64Array, navigation: WalkerNavigation) -> void:
	_sites = graph.sites
	_potential = potential
	_navigation = navigation
	for i in _sites.size():
		var site := _sites[i]
		if not site.relay:
			_index[site.id] = i
			_neighbours[site.id] = []
	for edge in graph.links:
		var a := _sites[edge.x]
		var b := _sites[edge.y]
		if not a.relay and not b.relay:
			_neighbours[a.id].append(edge.y)
			_neighbours[b.id].append(edge.x)


## A detached proposal. A stranded walker retries from its actual position.
func propose(current: WalkerState) -> WalkerState:
	var next := current.copy()
	if next.activity == WalkerState.Activity.AT_SITE:
		if not _index.has(next.site_id) or _sites[_index[next.site_id]].position != next.position:
			next.strand()
		else:
			next.departure_potential = _potential[_index[next.site_id]]
	if next.activity == WalkerState.Activity.WALKING and not _can_continue(next):
		next.strand()
	if next.activity != WalkerState.Activity.WALKING:
		_choose_destination(next)
	if next.activity == WalkerState.Activity.WALKING:
		next.advance(STEP_DISTANCE)
	return next


func _choose_destination(state: WalkerState) -> void:
	var best := -1
	var best_route := PackedVector2Array()
	for i: int in _neighbours.get(state.site_id, []):
		if _potential[i] - state.departure_potential < DEPARTURE_RISE:
			continue
		# Highest reachable potential, then earliest planting order (graph index).
		if best >= 0 and (_potential[i] < _potential[best] or (_potential[i] == _potential[best] and i > best)):
			continue
		var route := _navigation.route(state.position, _sites[i].position)
		if not route.is_empty():
			best = i
			best_route = route
	if best >= 0:
		state.follow(_sites[best].id, best_route)


# A rising origin cannot recall a seed already in flight. Replan a blocked
# route or a moved destination without resetting the original reference.
func _can_continue(state: WalkerState) -> bool:
	if not _index.has(state.destination_id):
		return false
	var i := _index[state.destination_id]
	if _potential[i] - state.departure_potential < CONTINUATION_RISE:
		return false
	var target := _sites[i].position
	if not state.route.is_empty() and state.route[-1] == target and _route_clear(state):
		return true
	var route := _navigation.route(state.position, target)
	if route.is_empty():
		return false
	state.follow(state.destination_id, route)
	return true


func _route_clear(state: WalkerState) -> bool:
	var start := state.position
	for point in state.route:
		if not _navigation.is_clear(start, point):
			return false
		start = point
	return true
