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
func rebuild(ground: GardenGround) -> void:
	links.clear()
	for i in sites.size():
		var site := sites[i]
		site.contact = Vector2.INF if site.relay else contact_at(ground, site.position, site.footprint)
		for j in i:
			if _can_link(sites[j], site, ground):
				links.append(Vector2i(j, i))
	rebuild_conductivity()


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
