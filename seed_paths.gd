extends RefCounted
## Finds ways for walking seeds around water, trunks and plants.

const CELL_SIZE: float = 24.0

var clearing: Node2D
var _grid: AStarGrid2D
var _grid_left: float = 0.0


## The grid is rebuilt now and then, so new plants and trunks are noticed.
func age(delta: float) -> void:
	_grid_left -= delta


func route(from: Vector2, to: Vector2) -> PackedVector2Array:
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


func is_clear(spot: Vector2) -> bool:
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, spot)
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = clearing.focus.excluded_bodies()
	var space := clearing.get_world_2d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return false
	query.collision_mask = 2
	query.collide_with_bodies = false
	query.collide_with_areas = true
	return space.intersect_shape(query, 1).is_empty()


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
			if not is_clear(_grid.get_point_position(id)):
				_grid.set_point_solid(id)
	_grid_left = 2.0


func _nearest_open_id(spot: Vector2, bounds: Rect2) -> Vector2i:
	if not is_clear(spot):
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
				if not is_clear(spot.lerp(point, step * 6.0 / candidate)):
					clear = false
					break
			if clear:
				nearest = id
				distance = candidate
	return nearest
