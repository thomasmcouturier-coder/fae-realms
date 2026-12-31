class_name CircuitGraph
extends RefCounted
## Derived geometry in stable planting order. An edge indexes two sites, never live plants.

const THREAD_MIN := 40.0
const THREAD_MAX := 140.0
const FLOWER_CLEARANCE := 10.0
const ROOT_REACH := 160.0
const SHORE_MAX := 36.0

class Site:
	var id: String
	var position: Vector2
	var relay: bool
	var contact := Vector2.INF

	func _init(plant_id: String, spot: Vector2, is_relay: bool) -> void:
		id = plant_id
		position = spot
		relay = is_relay


var sites: Array[Site] = []
var links: Array[Vector2i] = []


static func contact_at(ground: GardenGround, spot: Vector2) -> Vector2:
	var nearest := ground.nearest_water(spot)
	var distance_sq := spot.distance_squared_to(nearest)
	var radius := GardenGround.radius("red")
	if distance_sq > radius * radius and distance_sq <= SHORE_MAX * SHORE_MAX:
		return nearest
	return Vector2.INF


## Supply all mature flowers and awake relays before testing flower obstruction.
func rebuild(ground: GardenGround) -> void:
	links.clear()
	for i in sites.size():
		var site := sites[i]
		site.contact = Vector2.INF if site.relay else contact_at(ground, site.position)
		for j in i:
			if _can_link(sites[j], site, ground):
				links.append(Vector2i(j, i))


func _can_link(a: Site, b: Site, ground: GardenGround) -> bool:
	var distance := a.position.distance_to(b.position)
	if a.relay or b.relay:
		return distance <= ROOT_REACH and not ground.crosses_water(a.position, b.position)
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
