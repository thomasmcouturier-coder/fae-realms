class_name LightWeb
extends Node2D
## Links mature flowers of one kind with threads of light and recognises closed loops.
## This node must stay at the origin of the clearing: it draws in ground coordinates.

signal thread_formed(flower: SacredPlant)
signal sigil_formed(flower: SacredPlant, center: Vector2)
signal pond_encircled

class LightThread:
	var a: SacredPlant
	var b: SacredPlant
	var in_loop: bool = false

class LightLoop:
	var flowers: Array[SacredPlant] = []
	var is_sigil: bool = false
	var age: float = 0.0


@export var min_distance: float = 40.0
## How "open" a triangle must be. Prevents three flowers in a line from counting.
@export var min_triangle_height: float = 25.0
@export var light_speed: float = 60.0

@onready var _hint: Polygon2D = $Hint

var pond: Area2D
var threads: Array[LightThread] = []
var loops: Array[LightLoop] = []
var pond_is_encircled: bool = false
var _flowers: Array[SacredPlant] = []
var _growing: Array[SacredPlant] = []
var _time: float = 0.0
var _hint_thread: LightThread


func _ready() -> void:
	_hint.modulate.a = 0.0


func expect_flower(flower: SacredPlant) -> void:
	_growing.append(flower)
	_watch_removal(flower)
	_update_hint()


func add_flower(flower: SacredPlant) -> void:
	_growing.erase(flower)
	if flower in _flowers:
		return
	_watch_removal(flower)

	var candidates: Array[SacredPlant] = []
	for other in _flowers:
		if _can_link(flower, other):
			candidates.append(other)
	candidates.sort_custom(func(x: SacredPlant, y: SacredPlant) -> bool:
		return flower.global_position.distance_squared_to(x.global_position) < flower.global_position.distance_squared_to(y.global_position))
	_flowers.append(flower)
	for other in candidates:
		var thread := LightThread.new()
		thread.a = other
		thread.b = flower
		threads.append(thread)

	if not candidates.is_empty():
		thread_formed.emit(flower)
	_look_for_sigil(flower, candidates)
	_look_for_pond_ring(flower)
	_update_hint()


func remove_flower(flower: SacredPlant) -> void:
	_growing.erase(flower)
	_flowers.erase(flower)
	threads = threads.filter(func(thread: LightThread) -> bool: return thread.a != flower and thread.b != flower)
	loops = loops.filter(func(loop: LightLoop) -> bool: return not flower in loop.flowers)
	for thread in threads:
		thread.in_loop = false
	for loop in loops:
		_mark_loop_threads(loop)
	_update_hint()


func completes_triangle(a: Vector2, b: Vector2, c: Vector2, reach: float) -> bool:
	for distance in [a.distance_to(c), b.distance_to(c)]:
		if distance < min_distance or distance > reach:
			return false
	return _triangle_height(a, b, c) >= min_triangle_height


func is_in_sigil(flower: SacredPlant) -> bool:
	for loop in loops:
		if loop.is_sigil and flower in loop.flowers:
			return true
	return false


func hint_is_active() -> bool:
	return _hint_thread != null


func _watch_removal(flower: SacredPlant) -> void:
	if not flower.tree_exiting.is_connected(remove_flower):
		flower.tree_exiting.connect(remove_flower.bind(flower))


func _can_link(flower: SacredPlant, other: SacredPlant) -> bool:
	if other.seed_type != flower.seed_type:
		return false
	var from := flower.global_position
	var to := other.global_position
	var distance := from.distance_to(to)
	if distance < min_distance or distance > flower.connection_reach:
		return false
	if _crosses_water(from, to):
		return false
	for third in _flowers:
		if third != other and third.seed_type == flower.seed_type:
			var nearest := Geometry2D.get_closest_point_to_segment(third.global_position, from, to)
			if nearest.distance_to(third.global_position) < 10.0:
				return false
	for thread in threads:
		if thread.a == other or thread.b == other or thread.a.seed_type != flower.seed_type:
			continue
		if Geometry2D.segment_intersects_segment(from, to, thread.a.global_position, thread.b.global_position) != null:
			return false
	return true


func _crosses_water(from: Vector2, to: Vector2) -> bool:
	if not is_instance_valid(pond):
		return false
	var segment := SegmentShape2D.new()
	segment.a = from
	segment.b = to
	for owner_id in pond.get_shape_owners():
		if pond.is_shape_owner_disabled(owner_id):
			continue
		var water_transform := pond.global_transform * pond.shape_owner_get_transform(owner_id)
		for index in range(pond.shape_owner_get_shape_count(owner_id)):
			if segment.collide(Transform2D.IDENTITY, pond.shape_owner_get_shape(owner_id, index), water_transform):
				return true
	return false


func _triangle_height(a: Vector2, b: Vector2, c: Vector2) -> float:
	var longest := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
	return absf((b - a).cross(c - a)) / longest if longest > 0.0 else 0.0


func _neighbours(flower: SacredPlant) -> Array[SacredPlant]:
	var result: Array[SacredPlant] = []
	for thread in threads:
		if thread.a == flower:
			result.append(thread.b)
		elif thread.b == flower:
			result.append(thread.a)
	return result


func _look_for_sigil(flower: SacredPlant, linked: Array[SacredPlant]) -> void:
	# Each flower belongs to one sigil at most, so dense patches do not multiply rewards.
	for i in range(linked.size()):
		if is_in_sigil(linked[i]):
			continue
		for j in range(i + 1, linked.size()):
			if is_in_sigil(linked[j]) or not linked[j] in _neighbours(linked[i]):
				continue
			var a := linked[i].global_position
			var b := linked[j].global_position
			var c := flower.global_position
			if _triangle_height(a, b, c) < min_triangle_height:
				continue
			_add_loop([linked[i], linked[j], flower], true)
			sigil_formed.emit(flower, (a + b + c) / 3.0)
			return


func _look_for_pond_ring(flower: SacredPlant) -> void:
	if pond_is_encircled or not is_instance_valid(pond):
		return
	# Walk the threads while adding up the turn around the pond. Reaching one flower
	# with two different totals means that the walk has gone all the way round.
	var center := pond.global_position
	var turn := {flower: 0.0}
	var parent := {flower: null}
	var queue: Array[SacredPlant] = [flower]
	while not queue.is_empty():
		var current: SacredPlant = queue.pop_front()
		for next in _neighbours(current):
			var step := (current.global_position - center).angle_to(next.global_position - center)
			var total: float = turn[current] + step
			if not turn.has(next):
				turn[next] = total
				parent[next] = current
				queue.append(next)
			elif absf(turn[next] - total) > PI:
				_add_loop(_ring_between(current, next, parent), false)
				pond_is_encircled = true
				pond_encircled.emit()
				return


func _ring_between(first: SacredPlant, second: SacredPlant, parent: Dictionary) -> Array[SacredPlant]:
	var first_path := _path_to_root(first, parent)
	var second_path := _path_to_root(second, parent)
	while first_path.size() > 1 and second_path.size() > 1 and first_path[-2] == second_path[-2]:
		first_path.pop_back()
		second_path.pop_back()
	second_path.pop_back()
	second_path.reverse()
	first_path.append_array(second_path)
	return first_path


func _path_to_root(flower: SacredPlant, parent: Dictionary) -> Array[SacredPlant]:
	var path: Array[SacredPlant] = []
	while flower != null:
		path.append(flower)
		flower = parent[flower]
	return path


func _add_loop(flowers: Array[SacredPlant], is_sigil: bool) -> void:
	var loop := LightLoop.new()
	loop.flowers = flowers
	loop.is_sigil = is_sigil
	loops.append(loop)
	_mark_loop_threads(loop)


func _mark_loop_threads(loop: LightLoop) -> void:
	for index in range(loop.flowers.size()):
		var a := loop.flowers[index]
		var b := loop.flowers[(index + 1) % loop.flowers.size()]
		for thread in threads:
			if (thread.a == a and thread.b == b) or (thread.a == b and thread.b == a):
				thread.in_loop = true


func _update_hint() -> void:
	_hint_thread = null
	for index in range(threads.size() - 1, -1, -1):
		var thread := threads[index]
		if not thread.a.gives_moon_seed or is_in_sigil(thread.a) or is_in_sigil(thread.b):
			continue
		if _growing_flower_completes(thread):
			continue
		_hint_thread = thread
		break
	if _hint_thread == null:
		return

	var a := _hint_thread.a.global_position
	var b := _hint_thread.b.global_position
	var reach := _hint_thread.a.connection_reach
	var area := Rect2(a, Vector2.ZERO).expand(b).grow(reach)
	_hint.polygon = PackedVector2Array([
		area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y),
	])
	var shader := _hint.material as ShaderMaterial
	shader.set_shader_parameter("first_flower", a)
	shader.set_shader_parameter("second_flower", b)
	shader.set_shader_parameter("min_distance", min_distance)
	shader.set_shader_parameter("max_distance", reach)
	shader.set_shader_parameter("min_height", min_triangle_height)
	shader.set_shader_parameter("glow", _hint_thread.a.light_color)


func _growing_flower_completes(thread: LightThread) -> bool:
	for flower in _growing:
		if flower.seed_type == thread.a.seed_type and completes_triangle(thread.a.global_position, thread.b.global_position, flower.global_position, flower.connection_reach):
			return true
	return false


func _process(delta: float) -> void:
	_time += delta
	for loop in loops:
		loop.age += delta
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if _hint_thread != null else 0.0, delta)
	queue_redraw()


func _draw() -> void:
	for loop in loops:
		if loop.is_sigil:
			_draw_sigil(loop)
	for thread in threads:
		_draw_thread(thread)
	for loop in loops:
		_draw_loop_lights(loop)


func _draw_thread(thread: LightThread) -> void:
	var from := thread.a.global_position
	var to := thread.b.global_position
	var color := thread.a.light_color
	var strength := 1.0 if thread.in_loop else 0.55
	draw_line(from, to, Color(color, 0.16 * strength), 9.0, true)
	draw_line(from, to, Color(color, 0.3 * strength), 4.0, true)
	draw_line(from, to, Color(color.lightened(0.5), 0.8 * strength), 1.5, true)
	if not thread.in_loop:
		var progress := pingpong(_time * light_speed / from.distance_to(to), 1.0)
		_draw_light(thread.a, from.lerp(to, progress), 14.0)


func _draw_sigil(loop: LightLoop) -> void:
	var a := loop.flowers[0].global_position
	var b := loop.flowers[1].global_position
	var c := loop.flowers[2].global_position
	var color := loop.flowers[0].light_color
	var appear := smoothstep(0.0, 1.5, loop.age)
	var flash := maxf(0.0, 1.0 - loop.age / 1.5)
	var pulse := 0.5 + 0.5 * sin(_time * 1.6)
	draw_colored_polygon(PackedVector2Array([a, b, c]), Color(color, 0.1 + 0.06 * pulse + 0.4 * flash))

	# This ellipse touches the middle of every side, whatever shape the triangle has.
	var center := (a + b + c) / 3.0
	var axis_one := (c - center) * 0.5
	var axis_two := (a - b) * 0.5 / sqrt(3.0)
	var ring := PackedVector2Array()
	for index in range(49):
		var angle := TAU * index / 48.0
		ring.append(center + (axis_one * cos(angle) + axis_two * sin(angle)) * appear)
	var ink := Color(color.lightened(0.4), 0.45 + 0.25 * pulse)
	draw_polyline(ring, ink, 1.5, true)

	var star := PackedVector2Array()
	for index in range(13):
		var angle := TAU * index / 12.0 + _time * 0.15
		var size := 0.92 if index % 2 == 0 else 0.4
		star.append(center + (axis_one * cos(angle) + axis_two * sin(angle)) * size * appear)
	draw_polyline(star, ink, 1.5, true)


func _draw_loop_lights(loop: LightLoop) -> void:
	var points := PackedVector2Array()
	for flower in loop.flowers:
		points.append(flower.global_position)
	points.append(points[0])
	var length := 0.0
	for index in range(points.size() - 1):
		length += points[index].distance_to(points[index + 1])
	var count := maxi(3, int(length / 130.0))
	for index in range(count):
		var travelled := fposmod(_time * light_speed * 1.4 + length * index / count, length)
		for trail in range(4):
			var spot := _point_along(points, fposmod(travelled - trail * 7.0, length))
			_draw_light(loop.flowers[0], spot, 18.0 - trail * 3.5, 1.0 - trail * 0.25)


func _point_along(points: PackedVector2Array, travelled: float) -> Vector2:
	for index in range(points.size() - 1):
		var step := points[index].distance_to(points[index + 1])
		if travelled <= step:
			return points[index].move_toward(points[index + 1], travelled)
		travelled -= step
	return points[-1]


func _draw_light(flower: SacredPlant, spot: Vector2, size: float, alpha: float = 1.0) -> void:
	if flower.light_texture != null:
		draw_texture_rect(flower.light_texture, Rect2(spot - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, Color(1, 1, 1, alpha))
