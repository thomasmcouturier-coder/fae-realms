class_name WalkingSeeds
extends Node
## Routes optional seed deliveries without consuming the pickup until it arrives.

signal delivered(pickup: ResourcePickup)

const CELL_SIZE: float = 24.0
const SPEED: float = 35.0
const RETRY_DELAY: float = 4.0
const ATTRACTION_DISTANCE: float = 110.0

var clearing: Node2D
var store: Node2D
var _walkers := {}
var _grid: AStarGrid2D
var _grid_left: float = 0.0


func start(pickup: ResourcePickup) -> void:
	if _walkers.has(pickup):
		return
	pickup.walking = true
	_walkers[pickup] = {"path": PackedVector2Array(), "target": null, "visited": [], "wait": 0.0, "look": 0.0}


func _physics_process(delta: float) -> void:
	_grid_left -= delta
	for key in _walkers.keys():
		if not is_instance_valid(key) or key.is_queued_for_deletion():
			_walkers.erase(key)
			continue
		var pickup: ResourcePickup = key
		var state: Dictionary = _walkers[pickup]
		if state["wait"] > 0.0:
			state["wait"] -= delta
			continue
		state["look"] -= delta
		if state["look"] <= 0.0:
			state["look"] = 0.5
			if state["target"] == null:
				_choose_attraction(pickup, state)
				if state["target"] != null:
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
					state["visited"].append(state["target"])
					state["target"] = null
					state["wait"] = 1.5
				else:
					_walkers.erase(pickup)
					delivered.emit(pickup)


func _choose_attraction(pickup: ResourcePickup, state: Dictionary) -> void:
	if state["target"] != null:
		return
	var nearest: SacredPlant
	var distance := ATTRACTION_DISTANCE
	for flower in clearing._web.grown_flowers():
		if flower.charge <= 0.05 or flower in state["visited"]:
			continue
		var candidate: float = pickup.global_position.distance_to(flower.global_position)
		if candidate < distance:
			nearest = flower
			distance = candidate
	if nearest != null:
		state["target"] = nearest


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
