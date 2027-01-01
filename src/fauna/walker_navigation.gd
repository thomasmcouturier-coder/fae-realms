class_name WalkerNavigation
extends RefCounted
## One clearing's fixed terrain and current trunk positions. No scene or physics queries.

const RADIUS := 8.0
# The legacy resting place keeps the entire disc inside the flower footprint.
const ROOT_OFFSET := Vector2.UP * (GardenGround.FLOWER_RADIUS - RADIUS)
const CELL := 24.0
const START := 0
const GOAL := 1

var _ground: GardenGround
var _trunks: PackedVector2Array
var _grid: AStar2D
var _size: Vector2i
# Terrain and trunks are immutable over this navigator's lifetime.
var _enclosed: Dictionary[Vector2, bool] = {}


func _init(ground: GardenGround, trunks := PackedVector2Array()) -> void:
	_ground = ground
	_trunks = trunks.duplicate()


func is_clear(a: Vector2, b: Vector2) -> bool:
	if not _ground.clears_segment(a, b, RADIUS):
		return false
	var clearance := GardenGround.radius("broadleaf") + RADIUS
	for trunk in _trunks:
		var nearest := a if a == b else Geometry2D.get_closest_point_to_segment(trunk, a, b)
		if nearest.distance_squared_to(trunk) <= clearance * clearance:
			return false
	return true


## Only awake broadleaves are relay sites. Graph order breaks equal distances.
func pull_towards(graph: CircuitGraph, origin: Vector2) -> Vector2:
	var target := Vector2.INF
	var nearest := INF
	for site in graph.sites:
		if site.relay and CircuitGraph.root_can_link(_ground, origin, site.position):
			var distance := origin.distance_squared_to(site.position)
			if distance < nearest:
				target = site.position
				nearest = distance
	# As in habitat selection, awake shade takes precedence over needle beds.
	return target if target.is_finite() else graph.nearest_pine(_ground, origin)


func root_position(root: Vector2) -> Vector2:
	var offset := root + ROOT_OFFSET
	return offset if is_clear(offset, offset) else root


func at_root(spot: Vector2, root: Vector2) -> bool:
	return spot == root or spot == root_position(root)


# Keep the final footprint on the dry side of the ripple. Try the exact
# nearest point first. Only search the rest of the shore if it is blocked.
func shore_route(from: Vector2) -> PackedVector2Array:
	if _enclosed.has(from):
		return PackedVector2Array()
	var nearest := _ground.nearest_water(from)
	if not nearest.is_finite():
		return PackedVector2Array()
	var path := route(from, nearest.move_toward(from, RADIUS + 0.25))
	if not path.is_empty():
		return path
	var closest := INF
	for landing in _ground.shore_landings(RADIUS + 0.25):
		var distance := from.distance_squared_to(_ground.nearest_water(landing))
		if distance >= closest:
			continue
		var alternative := route(from, landing)
		if not alternative.is_empty():
			path = alternative
			closest = distance
	if path.is_empty():
		_enclosed[from] = true
	return path


## Omit the starting point. Never snap an endpoint across a bank or trunk.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	if is_clear(from, to):
		return PackedVector2Array([to])
	if not is_clear(from, from) or not is_clear(to, to):
		return PackedVector2Array()
	if _grid == null:
		_build_grid()
	_connect_endpoint(START, from)
	_connect_endpoint(GOAL, to)
	var path := _grid.get_point_path(START, GOAL)
	_grid.remove_point(START)
	_grid.remove_point(GOAL)
	return _shorten(path)


func _cell_id(cell: Vector2i) -> int:
	return 2 + cell.y * _size.x + cell.x


# Row-major insertion and fixed edge order make equal-cost paths repeatable.
# Connect only previously visited cells. Even a diagonal must clear the full disc.
func _build_grid() -> void:
	_grid = AStar2D.new()
	var bounds := _ground.bounds()
	_size = Vector2i((bounds.size / CELL).ceil())
	for y in _size.y:
		for x in _size.x:
			var cell := Vector2i(x, y)
			var point := bounds.position + (Vector2(cell) + Vector2.ONE * 0.5) * CELL
			if not is_clear(point, point):
				continue
			var id := _cell_id(cell)
			_grid.add_point(id, point)
			for offset: Vector2i in [Vector2i.LEFT, Vector2i(-1, -1), Vector2i.UP, Vector2i(1, -1)]:
				_connect(id, point, cell + offset)


func _connect_endpoint(id: int, point: Vector2) -> void:
	_grid.add_point(id, point)
	var cell := Vector2i((point - _ground.bounds().position) / CELL)
	for y in range(cell.y - 2, cell.y + 3):
		for x in range(cell.x - 2, cell.x + 3):
			_connect(id, point, Vector2i(x, y))


func _connect(id: int, point: Vector2, cell: Vector2i) -> void:
	if not Rect2i(Vector2i.ZERO, _size).has_point(cell):
		return
	var other := _cell_id(cell)
	if _grid.has_point(other) and is_clear(point, _grid.get_point_position(other)):
		_grid.connect_points(id, other)


func _shorten(path: PackedVector2Array) -> PackedVector2Array:
	var corners := PackedVector2Array()
	var i := 0
	while i < path.size() - 1:
		var next := path.size() - 1
		while next > i + 1 and not is_clear(path[i], path[next]):
			next -= 1
		corners.append(path[next])
		i = next
	return corners
