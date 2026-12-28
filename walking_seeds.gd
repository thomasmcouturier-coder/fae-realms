class_name WalkingSeeds
extends Node
## Routes optional seed deliveries without consuming the pickup until it arrives.

signal delivered(pickup: ResourcePickup)

const CELL_SIZE: float = 24.0
const SPEED: float = 35.0
const RETRY_DELAY: float = 4.0
const ATTRACTION_DISTANCE: float = 110.0
const MEETING_WAIT: float = 6.0
const GATHERING_DURATION: float = 12.0
const GATHERING_EXTENSION: float = 4.0
const CIRCLE_RADIUS: float = 19.0
const STARTLE_RADIUS: float = 220.0
const ESCAPE_DISTANCE: float = 72.0

var clearing: Node2D
var store: Node2D
var _walkers := {}
var _gatherings := {}
var _grid: AStarGrid2D
var _grid_left: float = 0.0


func start(pickup: ResourcePickup) -> void:
	if _walkers.has(pickup):
		return
	pickup.walking = true
	_walkers[pickup] = {"path": PackedVector2Array(), "target": null, "visited": [], "wait": 0.0, "look": 0.0, "meeting": null, "circle": null, "fleeing": false}


func startle(strike: Vector2) -> void:
	for pickup in _walkers:
		if not is_instance_valid(pickup) or pickup.is_queued_for_deletion() or pickup.global_position.distance_to(strike) > STARTLE_RADIUS:
			continue
		var direction: Vector2 = pickup.global_position - strike
		if direction.is_zero_approx():
			direction = Vector2.RIGHT
		var state: Dictionary = _walkers[pickup]
		for offset in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0]:
			var destination: Vector2 = pickup.global_position + direction.normalized().rotated(offset) * ESCAPE_DISTANCE
			var path := _route(pickup.global_position, destination)
			if not path.is_empty():
				state["target"] = null
				state["meeting"] = null
				state["circle"] = null
				state["wait"] = 0.0
				state["fleeing"] = true
				state["path"] = path
				break


func _physics_process(delta: float) -> void:
	_grid_left -= delta
	for flower in _gatherings.keys():
		if not is_instance_valid(flower) or flower.is_queued_for_deletion() or flower.charge <= 0.05:
			_end_gathering(flower)
			continue
		var has_members := false
		for member in _walkers:
			if is_instance_valid(member) and not member.is_queued_for_deletion() and _walkers[member]["circle"] == flower:
				has_members = true
				break
		if not has_members:
			_end_gathering(flower)
			continue
		_gatherings[flower] -= delta
		if _gatherings[flower] <= 0.0:
			_end_gathering(flower)
	for key in _walkers.keys():
		if not is_instance_valid(key) or key.is_queued_for_deletion():
			_walkers.erase(key)
			continue
		var pickup: ResourcePickup = key
		var state: Dictionary = _walkers[pickup]
		if state["fleeing"]:
			var escape: PackedVector2Array = state["path"]
			var next := pickup.global_position.move_toward(escape[0], SPEED * 1.8 * delta)
			if not _clear(next):
				state["fleeing"] = false
				state["path"] = PackedVector2Array()
				state["wait"] = RETRY_DELAY
				continue
			pickup.global_position = next
			if next.distance_to(escape[0]) < 0.1:
				escape.remove_at(0)
				if escape.is_empty():
					state["fleeing"] = false
				state["path"] = escape
			continue
		if state["circle"] != null:
			_circle(pickup, state, delta)
			continue
		if state["wait"] > 0.0:
			if state["meeting"] != null:
				_choose_attraction(pickup, state)
				if not _gatherings.has(state["target"]):
					state["target"] = null
			if state["target"] != null:
				state["wait"] = 0.0
				state["meeting"] = null
				state["path"] = PackedVector2Array()
			else:
				state["wait"] -= delta
				if state["wait"] <= 0.0:
					state["meeting"] = null
				continue
		state["look"] -= delta
		if state["look"] <= 0.0:
			state["look"] = 0.5
			var previous = state["target"]
			_choose_attraction(pickup, state)
			if state["target"] != previous:
				state["path"] = PackedVector2Array()
		var target = state["target"]
		if target != null and (not is_instance_valid(target) or target.is_queued_for_deletion() or target.charge <= 0.05):
			state["target"] = null
			state["path"] = PackedVector2Array()
		if state["path"].is_empty():
			_choose_attraction(pickup, state)
			var destination: Vector2 = store.global_position
			if state["target"] != null:
				destination = state["target"].global_position
			state["path"] = _route(pickup.global_position, destination)
			if state["path"].is_empty():
				# A blocked destination never consumes the seed; the fairy can collect it.
				if state["target"] != null:
					state["visited"].append(state["target"])
				state["target"] = null
				state["wait"] = RETRY_DELAY
				continue
		var path: PackedVector2Array = state["path"]
		var next := pickup.global_position.move_toward(path[0], SPEED * delta)
		if not _clear(next):
			state["path"] = PackedVector2Array()
			state["wait"] = RETRY_DELAY
			continue
		pickup.global_position = next
		if next.distance_to(path[0]) < 0.1:
			path.remove_at(0)
			state["path"] = path
			if path.is_empty():
				if state["target"] != null:
					var flower: SacredPlant = state["target"]
					state["visited"].append(flower)
					state["target"] = null
					_arrive_at_flower(pickup, state, flower)
				else:
					_walkers.erase(pickup)
					delivered.emit(pickup)


func _choose_attraction(pickup: ResourcePickup, state: Dictionary) -> void:
	var nearest: SacredPlant
	var distance := ATTRACTION_DISTANCE
	for flower in _gatherings:
		if not is_instance_valid(flower) or flower.is_queued_for_deletion() or flower in state["visited"]:
			continue
		var candidate: float = pickup.global_position.distance_to(flower.global_position)
		if candidate < distance:
			nearest = flower
			distance = candidate
	if nearest != null:
		state["target"] = nearest
		return
	if state["target"] != null:
		return
	for flower in clearing._web.grown_flowers():
		if flower.charge <= 0.05 or flower in state["visited"]:
			continue
		var candidate: float = pickup.global_position.distance_to(flower.global_position)
		if candidate < distance:
			nearest = flower
			distance = candidate
	if nearest != null:
		state["target"] = nearest


func _arrive_at_flower(pickup: ResourcePickup, state: Dictionary, flower: SacredPlant) -> void:
	if _gatherings.has(flower):
		_join_gathering(pickup, state, flower)
		_gatherings[flower] = minf(GATHERING_DURATION, _gatherings[flower] + GATHERING_EXTENSION)
		return
	state["meeting"] = flower
	state["wait"] = MEETING_WAIT
	for other in _walkers:
		if other == pickup or not is_instance_valid(other) or other.is_queued_for_deletion():
			continue
		var other_state: Dictionary = _walkers[other]
		if other_state["meeting"] == flower and other_state["wait"] > 0.0:
			_gatherings[flower] = GATHERING_DURATION
			_join_gathering(other, other_state, flower)
			_join_gathering(pickup, state, flower)
			return


func _join_gathering(pickup: ResourcePickup, state: Dictionary, flower: SacredPlant) -> void:
	state["meeting"] = null
	state["wait"] = 0.0
	state["circle"] = flower
	state["angle"] = fposmod(pickup.get_instance_id() * 2.399963, TAU)
	if not flower in state["visited"]:
		state["visited"].append(flower)


func _circle(pickup: ResourcePickup, state: Dictionary, delta: float) -> void:
	var flower: SacredPlant = state["circle"]
	state["angle"] += delta * 0.8
	var destination: Vector2 = flower.global_position + Vector2.from_angle(state["angle"]) * CIRCLE_RADIUS
	var next := pickup.global_position.move_toward(destination, SPEED * delta)
	if _clear(next):
		pickup.global_position = next


func _end_gathering(flower: Variant) -> void:
	_gatherings.erase(flower)
	for state in _walkers.values():
		if state["circle"] == flower:
			state["circle"] = null
			state["path"] = PackedVector2Array()


func _route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var bounds: Rect2 = clearing.planting_bounds
	if _grid == null or _grid_left <= 0.0:
		_rebuild_grid(bounds)
	var start_id := _nearest_open_id(from, bounds)
	var end_id := _nearest_open_id(to, bounds)
	if start_id.x < 0 or end_id.x < 0:
		return PackedVector2Array()
	var points := _grid.get_point_path(start_id, end_id)
	if not points.is_empty():
		points.append(to)
	return points


func _rebuild_grid(bounds: Rect2) -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i(ceili(bounds.size.x / CELL_SIZE), ceili(bounds.size.y / CELL_SIZE)))
	_grid.cell_size = Vector2.ONE * CELL_SIZE
	_grid.offset = bounds.position + Vector2.ONE * CELL_SIZE * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_grid.update()
	for y in range(_grid.region.size.y):
		for x in range(_grid.region.size.x):
			var id := Vector2i(x, y)
			if not _clear(_grid.get_point_position(id)):
				_grid.set_point_solid(id)
	_grid_left = 2.0


func _nearest_open_id(spot: Vector2, bounds: Rect2) -> Vector2i:
	if not _clear(spot):
		return Vector2i(-1, -1)
	var origin := Vector2i((spot - bounds.position) / CELL_SIZE)
	var nearest := Vector2i(-1, -1)
	var distance := INF
	for y in range(-1, 2):
		for x in range(-1, 2):
			var id := origin + Vector2i(x, y)
			if not _grid.is_in_boundsv(id) or _grid.is_point_solid(id):
				continue
			var point := _grid.get_point_position(id)
			var candidate := spot.distance_to(point)
			if candidate >= distance:
				continue
			var clear := true
			for step in range(1, ceili(candidate / 6.0)):
				if not _clear(spot.lerp(point, step * 6.0 / candidate)):
					clear = false
					break
			if clear:
				nearest = id
				distance = candidate
	return nearest


func _clear(spot: Vector2) -> bool:
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, spot)
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [clearing.fairy.get_rid()]
	var space := clearing.get_world_2d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return false
	query.collision_mask = 2
	query.collide_with_bodies = false
	query.collide_with_areas = true
	return space.intersect_shape(query, 1).is_empty()
