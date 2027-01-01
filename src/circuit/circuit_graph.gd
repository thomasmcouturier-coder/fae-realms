class_name CircuitGraph
extends RefCounted
## Derived geometry in stable planting order. An edge indexes two sites, never live plants.

const THREAD_MIN := 40.0
const THREAD_MAX := 140.0
const FLOWER_CLEARANCE := 10.0
const ROOT_REACH := 160.0
const SHORE_REACH := 24.0  # Beyond the edge of a dry footprint.
const THREAD_TRANSFER := 1.0 / 8.0
const RELAY_TRANSFER := 3.0 / 16.0
const ROOT_TRANSFER := 1.0 / 4.0
const DISCHARGE := 1.0 / 4.0
# Keep the largest eigenvalue of the grounded Laplacian below the oscillation limit of 2.
const STABILITY_LIMIT := 1.75

class Site:
	var id: String
	var position: Vector2
	var relay: bool
	var footprint: float
	var contact := Vector2.INF

	func _init(plant_id: String, spot: Vector2, is_relay: bool, radius := GardenGround.FLOWER_RADIUS) -> void:
		id = plant_id
		position = spot
		relay = is_relay
		footprint = radius


var sites: Array[Site] = []
var links: Array[Vector2i] = []
var conductivity := PackedFloat64Array()  # One symmetric coefficient per link.
var _neighbours: Array[Array] = []
var _component := PackedInt32Array()
var _loops: Dictionary[int, int] = {}
var _pines := PackedVector2Array()
var _pine_links: Dictionary[Vector2, int] = {}


## Geometry only. The caller decides which species and lifecycle stages can ground.
static func contact_at(ground: GardenGround, spot: Vector2,
		footprint := GardenGround.FLOWER_RADIUS, reach := SHORE_REACH) -> Vector2:
	if not is_finite(footprint) or not is_finite(reach) or footprint <= 0 or reach <= 0:
		return Vector2.INF
	var nearest := ground.nearest_water(spot)
	var distance_sq := spot.distance_squared_to(nearest)
	var outer := footprint + reach
	if distance_sq > footprint * footprint and distance_sq <= outer * outer:
		return nearest
	return Vector2.INF


## Supply all mature flowers and awake relays before testing flower obstruction.
func rebuild(ground: GardenGround, pines := PackedVector2Array()) -> void:
	_pines = ground.conifers() if ground != null else PackedVector2Array()
	_pines.append_array(pines)
	links.clear()
	for i in sites.size():
		var site := sites[i]
		site.contact = Vector2.INF if site.relay else contact_at(ground, site.position, site.footprint)
		for j in i:
			if _can_link(sites[j], site, ground):
				links.append(Vector2i(j, i))
	rebuild_conductivity()
	_index_components(ground)


# Component queries never add a current path. Each mature conifer is a passive
# terminal of the closest connected root within dry reach, with planting-order ties.
func _index_components(ground: GardenGround) -> void:
	_neighbours.clear()
	_loops.clear()
	_pine_links.clear()
	_component.resize(sites.size())
	_component.fill(-1)
	for i in sites.size():
		_neighbours.append([])
	for edge in links:
		_neighbours[edge.x].append(edge.y)
		_neighbours[edge.y].append(edge.x)
	for i in sites.size():
		if _component[i] >= 0:
			continue
		for j: int in _flood(i, {}):
			_component[j] = i
	if ground == null:
		return
	for pine in _pines:
		var best := INF
		for i in sites.size():
			var distance := pine.distance_to(sites[i].position)
			if distance < best and not _neighbours[i].is_empty() and root_can_link(ground, pine, sites[i].position):
				best = distance
				_pine_links[pine] = _component[i]


func _flood(start: int, visited: Dictionary) -> Dictionary:
	var pending := [start]
	visited[start] = true
	while not pending.is_empty():
		var i: int = pending.pop_back()
		for j: int in _neighbours[i]:
			if not visited.has(j):
				visited[j] = true
				pending.append(j)
	return visited


func component_id(index: int) -> int:
	return _component[index]


func connected(a: int, b: int) -> bool:
	return _component[a] == _component[b]


func nearest_pine(ground: GardenGround, spot: Vector2) -> Vector2:
	var target := Vector2.INF
	for pine in _pines:
		if spot.distance_squared_to(pine) < spot.distance_squared_to(target) and root_can_link(ground, spot, pine):
			target = pine
	return target


func has_needles(ground: GardenGround, spot: Vector2) -> bool:
	return nearest_pine(ground, spot).is_finite()


func pine_link(ground: GardenGround, spot: Vector2, index: int) -> bool:
	for pine in _pine_links:
		if _pine_links[pine] == _component[index] and root_can_link(ground, spot, pine):
			return true
	return false


## Independent cycles lost on deleting the host = degree minus the number
## of remaining neighbour groups. A branch or a remote loop contributes zero.
func circuit_count(host: int) -> int:
	if not _loops.has(host):
		var count := _neighbours[host].size()
		var seen := {host: true}
		for neighbour: int in _neighbours[host]:
			if not seen.has(neighbour):
				_flood(neighbour, seen)
				count -= 1
		_loops[host] = count
	return _loops[host]


## Run once after establishing links and contacts, including for synthetic graphs.
func rebuild_conductivity() -> void:
	var degree := PackedInt32Array()
	var neighbour_sum := PackedFloat64Array()
	degree.resize(sites.size())
	neighbour_sum.resize(sites.size())
	for edge in links:
		degree[edge.x] += 1
		degree[edge.y] += 1
	for edge in links:
		neighbour_sum[edge.x] += degree[edge.y]
		neighbour_sum[edge.y] += degree[edge.x]

	# Scaling rows/columns by degree bounds each absolute row sum by
	# discharge + limit * (degree + mean neighbour degree). See ARCHITECTURE.md.
	var limits := PackedFloat64Array()
	limits.resize(sites.size())
	for i in sites.size():
		if degree[i] == 0:
			continue
		var drain := DISCHARGE if sites[i].contact.is_finite() else 0.0
		var load_factor := degree[i] + neighbour_sum[i] / degree[i]
		limits[i] = (STABILITY_LIMIT - drain) / load_factor
	conductivity.resize(links.size())
	for k in links.size():
		var edge := links[k]
		var rate := THREAD_TRANSFER
		if sites[edge.x].relay or sites[edge.y].relay:
			rate = ROOT_TRANSFER if sites[edge.x].relay and sites[edge.y].relay else RELAY_TRANSFER
		conductivity[k] = minf(rate, minf(limits[edge.x], limits[edge.y]))


static func root_can_link(ground: GardenGround, a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) <= ROOT_REACH and not ground.crosses_water(a, b)


## Strongest neighbour a mature flower here could reach in this frame.
## A dry link at zero potential still ranks above no link.
func flower_potential_at(ground: GardenGround, spot: Vector2, charge: PackedFloat64Array) -> float:
	var candidate := Site.new("", spot, false)
	var best := -1.0
	for i in sites.size():
		if charge[i] > best and _can_link(candidate, sites[i], ground):
			best = charge[i]
	return best


func _can_link(a: Site, b: Site, ground: GardenGround) -> bool:
	if a.relay or b.relay:
		return root_can_link(ground, a.position, b.position)
	var distance := a.position.distance_to(b.position)
	if distance < THREAD_MIN or distance > THREAD_MAX or ground.crosses_water(a.position, b.position):
		return false
	# Threads may cross each other. Only a third flower can obstruct a dry thread.
	for other in sites:
		if other == a or other == b or other.relay:
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(other.position, a.position, b.position)
		if nearest.distance_to(other.position) < FLOWER_CLEARANCE:
			return false
	return true
