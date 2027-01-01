class_name WalkerSteering
extends RefCounted
## Evaluate all walkers against the same circuit frame. Never mutate its sites or edges.

const STEP_DISTANCE := 6.0
const DEPARTURE_RISE := 0.125
const CONTINUATION_RISE := 0.0625

const ROOT_PULSE := 48
var _tick: int
var _graph: CircuitGraph
var _patches: Botany.GroundIndex
var _sites: Array[CircuitGraph.Site]
var _potential: PackedFloat64Array
var _navigation: WalkerNavigation
var _index: Dictionary[String, int] = {}
var _shaded: Dictionary[String, bool] = {}
var _neighbours: Dictionary[String, Array] = {}


func _init(graph: CircuitGraph, potential: PackedFloat64Array, navigation: WalkerNavigation,
		patches: Botany.GroundIndex = null, tick := 0) -> void:
	_tick = tick
	_graph = graph
	_patches = patches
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
		if a.relay != b.relay:
			_shaded[b.id if a.relay else a.id] = true
		elif not a.relay:
			_neighbours[a.id].append(edge.y)
			_neighbours[b.id].append(edge.x)


## Only consulted after a reachable rise has failed. A donor with enough
## potential can wake its own visitor. The tree never supplies free charge.
func draws_visitor(site: String) -> bool:
	if not _index.has(site):
		return false
	var i := _index[site]
	var root := _sites[i].position
	# A full flower responds immediately. Give a weaker donor time
	# to replenish between root pulses, particularly at a draining shore.
	var ready := _potential[i] == CircuitSolver.CAPACITY or (_tick % ROOT_PULSE == 0 and _potential[i] >= 0.375)
	if ready and _navigation.pull_towards(_graph, root).is_finite():
		return true
	# Saturated flowers on the advancing edge can sustain the next wave.
	if _patches != null and _potential[i] == CircuitSolver.CAPACITY:
		var nearby := 0
		for patch in _patches.near(root, WalkerSettling.FRINGE):
			if not Botany.is_pad(patch.kind) and _navigation.is_clear(root, patch.position):
				nearby += 1
				if nearby >= WalkerSettling.OPEN_LIMIT:
					return true
	return false


## A detached proposal. A stranded walker retries from its actual position.
func propose(current: WalkerState) -> WalkerState:
	var next := evaluate(current)
	if next.activity == WalkerState.Activity.WALKING:
		next.advance(STEP_DISTANCE)
	return next


## Keep even a corner less than one step away for the route overlay.
func evaluate(current: WalkerState) -> WalkerState:
	var next := current.copy()
	if next.activity == WalkerState.Activity.AT_SITE:
		var i: int = _index.get(next.site_id, -1)
		if i >= 0 and _navigation.at_root(next.position, _sites[i].position):
			next.departure_potential = _potential[i]
		else:
			next.strand()
	if next.activity == WalkerState.Activity.WALKING and not _can_continue(next):
		next.strand()
	if next.activity == WalkerState.Activity.STRANDED and next.site_id.is_empty():
		_recover_site(next)
	elif next.activity != WalkerState.Activity.WALKING:
		_choose_destination(next)
	return next


## Explain an attached seed that found no reachable rise in evaluate().
func waiting_reason(state: WalkerState) -> String:
	var neighbours: Array = _neighbours.get(state.site_id, [])
	if neighbours.is_empty():
		return "No nearby flower is linked. Click to plant."
	var equal := true
	for i: int in neighbours:
		var rise := _potential[i] - state.departure_potential
		if rise >= DEPARTURE_RISE:
			return "The way to brighter flowers is blocked."
		if not is_zero_approx(rise):
			equal = false
	return "The nearby flowers hold equal light." if equal else "No nearby flower is bright enough."


# A moved or composted root has no neighbours and its former voltage no
# longer describes this spot. Seek the nearest reachable rise from bare soil.
# Graph order breaks distance ties. A replacement at our feet needs no trip.
func _recover_site(state: WalkerState) -> void:
	var nearest := INF
	var target := ""
	var path := PackedVector2Array()
	for i in _sites.size():
		var site := _sites[i]
		if site.relay:
			continue
		var distance := state.position.distance_squared_to(site.position)
		if distance >= nearest or distance > CircuitGraph.THREAD_MAX * CircuitGraph.THREAD_MAX:
			continue
		if distance > 0 and _potential[i] < DEPARTURE_RISE:
			continue
		var route := _navigation.route(state.position, site.position)
		if route.is_empty():
			continue
		nearest = distance
		target = site.id
		path = route
	if not path.is_empty():
		state.departure_potential = 0.0
		state.follow(target, path)


func _choose_destination(state: WalkerState) -> void:
	var best := -1
	var best_score := -INF
	var best_route := PackedVector2Array()
	for i: int in _neighbours.get(state.site_id, []):
		if _potential[i] - state.departure_potential < DEPARTURE_RISE:
			continue
		# Prefer a dry root link by one departure threshold, only among real rises.
		var score := _potential[i] + (DEPARTURE_RISE if _shaded.has(_sites[i].id) else 0.0)
		if score < best_score or (score == best_score and i > best):
			continue
		var route := _navigation.route(state.position, _sites[i].position)
		if not route.is_empty():
			best = i
			best_score = score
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
	return state.replan(_navigation, target)


func _route_clear(state: WalkerState) -> bool:
	var start := state.position
	for point in state.route:
		if not _navigation.is_clear(start, point):
			return false
		start = point
	return true
