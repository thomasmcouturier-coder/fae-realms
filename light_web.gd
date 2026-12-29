class_name LightWeb
extends Node2D
## Links mature flowers with threads of light and recognises closed loops.
## This node must stay at the origin of the clearing: it draws in ground coordinates.

signal thread_formed(flower: SacredPlant)
signal sigil_formed(flowers: Array[SacredPlant], center: Vector2)
signal pond_encircled(flowers: Array[SacredPlant])
signal pond_ring_removed
## Emitted when flowers change while a ring surrounds the pond.
signal pond_light_changed(warmth: float)

class LightThread:
	var a: SacredPlant
	var b: SacredPlant
	var in_loop: bool = false
	var path: Curve2D
	var colors: Gradient

class LightLoop:
	var flowers: Array[SacredPlant] = []
	var is_sigil: bool = false
	var age: float = 0.0
	var path: Curve2D
	var colors: Gradient
	var grove_history: Array = []


@export var min_distance: float = 40.0
## How "open" a triangle must be. Prevents three flowers in a line from counting.
@export var min_triangle_height: float = 25.0
## How fast the breeze of light drifts, in pixels per second.
@export var light_speed: float = 22.0
## How far the motes spiral away from their path.
@export var spiral_radius: float = 9.0
## How visible light and sigils in a settled grove stay while no fairy is near.
@export_range(0.0, 1.0, 0.05) var resting_glow: float = 0.1
## Light in a settled grove wakes within this distance of the fairy.
@export var waking_distance: float = 170.0

## How much lightning charge is left after it passes from one flower to the next.
## Kept low so a strike lights its own corner of the garden, not the far side of the pond.
@export_range(0.1, 0.95, 0.05) var charge_carried: float = 0.6
## How much pond water or sky colour is left after it passes from one flower to the next.
@export_range(0.1, 0.95, 0.05) var pond_carried: float = 0.85
## How many flowers in its shade a charged tree feeds directly.
@export var leads_per_tree: int = 3

const CHARGE_UPDATE_TIME: float = 0.25
## Gardens with more pixels of thread than this get sparser motes, to stay smooth.
const FULL_DETAIL_LENGTH: float = 6000.0

@onready var _hint: Polygon2D = $Hint
@onready var _ground: GroveGround = $GroveGround

var pond: Area2D
var fairy: Node2D
var threads: Array[LightThread] = []
var loops: Array[LightLoop] = []
var pond_is_encircled: bool = false
var rain: float = 0.0
var _flowers: Array[SacredPlant] = []
var _growing: Array[SacredPlant] = []
var _time: float = 0.0
var _hint_thread: LightThread
var _mote_texture: GradientTexture2D
var _charge_colors: Gradient
var _charge_layer: Node2D
var _charge_update_left: float = 0.0
var _neighbours: Dictionary = {}
var _detail: float = 1.0
## Each entry holds a path from a tree to a flower and the tree itself.
var _charge_leads: Array[Array] = []
var _formation_echoes: Array[Dictionary] = []


func _ready() -> void:
	_hint.modulate.a = 0.0
	_mote_texture = make_mote_texture()
	# Above the storm's darkness, so that charge glows in the dark.
	_charge_layer = Node2D.new()
	_charge_layer.z_index = 6
	_charge_layer.draw.connect(_draw_charge)
	add_child(_charge_layer)
	_charge_colors = Gradient.new()
	_charge_colors.colors = PackedColorArray([SanctuaryTree.CHARGE_COLOR, SanctuaryTree.CHARGE_COLOR])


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
		_add_thread(other, flower)

	_update_company()
	if not candidates.is_empty():
		thread_formed.emit(flower)
	_look_for_sigil(flower, candidates)
	if pond_is_encircled:
		_include_in_pond_ring(flower)
	else:
		_look_for_pond_ring(flower)
	_update_hint()
	_announce_pond_light()


func remove_flower(flower: SacredPlant) -> void:
	var had_pond_ring := pond_is_encircled
	_growing.erase(flower)
	_flowers.erase(flower)
	threads = threads.filter(func(thread: LightThread) -> bool: return thread.a != flower and thread.b != flower)
	_neighbours.clear()
	for loop in loops:
		if flower in loop.flowers:
			_ground.remove_grove(loop)
	loops = loops.filter(func(loop: LightLoop) -> bool: return not flower in loop.flowers)
	for thread in threads:
		thread.in_loop = false
	for loop in loops:
		_mark_loop_threads(loop)
	pond_is_encircled = loops.any(func(loop: LightLoop) -> bool: return not loop.is_sigil)
	if had_pond_ring and not pond_is_encircled:
		for remaining in _flowers:
			_look_for_pond_ring(remaining)
			if pond_is_encircled:
				break
		if not pond_is_encircled:
			pond_ring_removed.emit()
	_update_company()
	_update_hint()
	_announce_pond_light()


## Keeps a quiet visual trace when a nexus absorbs a flower from a pattern.
func preserve_flower_formation(flower: SacredPlant) -> void:
	for thread in threads:
		if thread.in_loop or (thread.a != flower and thread.b != flower):
			continue
		var linked_flowers: Array[SacredPlant] = [thread.a, thread.b]
		_formation_echoes.append(_make_formation_echo(thread.path, false, linked_flowers))
	for loop in loops:
		if flower not in loop.flowers:
			continue
		var echo := _make_formation_echo(loop.path, true, loop.flowers)
		if loop.is_sigil:
			_add_sigil_echo(echo, loop.flowers)
		_formation_echoes.append(echo)
	queue_redraw()


func _make_formation_echo(path: Curve2D, closed: bool, flowers: Array[SacredPlant]) -> Dictionary:
	var color := Color(0.0, 0.0, 0.0, 0.0)
	for flower in flowers:
		color += flower.light_color / flowers.size()
	return {
		"path": path.get_baked_points(),
		"closed": closed,
		"color": color,
		"star": PackedVector2Array(),
		"pentagram": PackedVector2Array(),
	}


func _add_sigil_echo(echo: Dictionary, flowers: Array[SacredPlant]) -> void:
	var a := flowers[0].global_position
	var b := flowers[1].global_position
	var c := flowers[2].global_position
	var sides := Vector3(b.distance_to(c), c.distance_to(a), a.distance_to(b))
	var perimeter := sides.x + sides.y + sides.z
	var center := (a * sides.x + b * sides.y + c * sides.z) / perimeter
	var radius := absf((b - a).cross(c - a)) / perimeter
	var axes := Vector2(radius, radius * 0.6)
	var star := PackedVector2Array()
	for index in range(13):
		var angle := TAU * index / 12.0 + _time * 0.04
		star.append(center + Vector2.from_angle(angle) * axes * (0.95 if index % 2 == 0 else 0.45))
	var points := PackedVector2Array()
	for index in range(5):
		var angle := TAU * index / 5.0 - PI * 0.5 + _time * 0.04
		points.append(center + Vector2.from_angle(angle) * axes * 0.62)
	var pentagram := PackedVector2Array()
	for index in [0, 2, 4, 1, 3, 0]:
		pentagram.append(points[index])
	echo["star"] = star
	echo["pentagram"] = pentagram


func grown_flowers() -> Array[SacredPlant]:
	return _flowers


## Threads and patterns depend on the order of planting, so they are saved as they are.
func capture(plants: Array[Node2D]) -> Dictionary:
	return {
		"threads": threads.map(func(thread: LightThread) -> Array: return [plants.find(thread.a), plants.find(thread.b)]),
		"loops": loops.map(func(loop: LightLoop) -> Dictionary: return _capture_loop(loop, plants)),
		"echoes": _formation_echoes.map(_capture_formation_echo),
	}


func _capture_formation_echo(echo: Dictionary) -> Dictionary:
	var color: Color = echo["color"]
	return {
		"path": _point_pairs(echo["path"]),
		"closed": echo["closed"],
		"color": [color.r, color.g, color.b, color.a],
		"star": _point_pairs(echo["star"]),
		"pentagram": _point_pairs(echo["pentagram"]),
	}


func _point_pairs(points: PackedVector2Array) -> Array:
	var pairs := []
	for point in points:
		pairs.append([point.x, point.y])
	return pairs


func _capture_loop(loop: LightLoop, plants: Array[Node2D]) -> Dictionary:
	var saved := {
		"flowers": loop.flowers.map(func(flower: SacredPlant) -> int: return plants.find(flower)),
		"is_sigil": loop.is_sigil,
	}
	if loop.grove_history.size() > 1:
		saved["grove_history"] = loop.grove_history.map(func(stage: Array) -> Array:
			return stage.map(func(flower: SacredPlant) -> int: return plants.find(flower)))
	return saved


## Brings back saved links without celebrating them or giving their gifts again.
func restore(plants: Array[Node2D], saved: Dictionary) -> bool:
	_formation_echoes.clear()
	for entry in saved.get("echoes", []):
		var echo := {
			"path": _from_pairs(entry["path"]),
			"closed": entry["closed"],
			"color": Color(entry["color"][0], entry["color"][1], entry["color"][2], entry["color"][3]),
			"star": _from_pairs(entry["star"]),
			"pentagram": _from_pairs(entry["pentagram"]),
		}
		_formation_echoes.append(echo)
	for plant in plants:
		if plant is SacredPlant:
			_watch_removal(plant)
			if plant.is_mature:
				_flowers.append(plant)
			else:
				_growing.append(plant)
	for pair in saved["threads"]:
		_add_thread(plants[int(pair[0])], plants[int(pair[1])])
	for entry in saved["loops"]:
		var flowers: Array[SacredPlant] = []
		for index in entry["flowers"]:
			flowers.append(plants[int(index)])
		if entry.has("grove_history") and (entry["is_sigil"] or not _valid_grove_history(entry["grove_history"], flowers, plants)):
			push_error("The saved pond ring has an invalid growth history.")
			return false
		_add_loop(flowers, entry["is_sigil"])
		if entry.has("grove_history"):
			_restore_grove_history(loops[-1], entry["grove_history"], plants)
		loops[-1].age = 1000.0
		pond_is_encircled = pond_is_encircled or not entry["is_sigil"]
	_update_company()
	_update_hint()
	return true


func _from_pairs(pairs: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for pair in pairs:
		points.append(Vector2(float(pair[0]), float(pair[1])))
	return points


func _valid_grove_history(history: Variant, final_flowers: Array[SacredPlant], plants: Array[Node2D]) -> bool:
	if not history is Array or history.size() < 2:
		return false
	var previous: Array[SacredPlant] = []
	for stage in history:
		if not stage is Array or stage.size() < 3:
			return false
		var flowers: Array[SacredPlant] = []
		for value in stage:
			if not (value is int or value is float) or value != int(value):
				return false
			var index := int(value)
			if index < 0 or index >= plants.size() or not plants[index] is SacredPlant or plants[index] in flowers:
				return false
			flowers.append(plants[index])
		if not previous.is_empty():
			if flowers.size() != previous.size() + 1:
				return false
			var follows_previous := false
			for index in range(flowers.size()):
				var without_new := flowers.duplicate()
				without_new.remove_at(index)
				if without_new == previous:
					follows_previous = true
					break
			if not follows_previous:
				return false
		previous = flowers
	return previous == final_flowers


func _restore_grove_history(loop: LightLoop, history: Array, plants: Array[Node2D]) -> void:
	loop.grove_history.clear()
	for indexes in history:
		var flowers: Array[SacredPlant] = []
		for index in indexes:
			flowers.append(plants[int(index)])
		var previous_path := loop.path
		loop.flowers = flowers
		loop.path = _closed_path(flowers)
		loop.grove_history.append(flowers.duplicate())
		if loop.grove_history.size() == 1:
			_ground.add_grove(loop, _is_water)
		else:
			_ground.reshape_grove(loop, previous_path, _is_water)
	loop.colors = _blend_along(loop.path, loop.flowers, true)


func _add_thread(a: SacredPlant, b: SacredPlant) -> void:
	var thread := LightThread.new()
	thread.a = a
	thread.b = b
	thread.path = _open_path(a.global_position, b.global_position)
	thread.colors = _blend_along(thread.path, [a, b])
	threads.append(thread)
	_neighbours.clear()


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


## Flowers in any completed pattern are settled: they stop scattering seeds.
func is_settled(flower: SacredPlant) -> bool:
	for loop in loops:
		if flower in loop.flowers:
			return true
	return false


func hint_is_active() -> bool:
	return _hint_thread != null


func _watch_removal(flower: SacredPlant) -> void:
	var callback := remove_flower.bind(flower)
	if not flower.tree_exiting.is_connected(callback):
		flower.tree_exiting.connect(callback)


func _can_link(flower: SacredPlant, other: SacredPlant) -> bool:
	var from := flower.global_position
	var to := other.global_position
	var distance := from.distance_to(to)
	if distance < min_distance or distance > minf(flower.connection_reach, other.connection_reach):
		return false
	if _crosses_water(from, to):
		return false
	for third in _flowers:
		if third != other:
			var nearest := Geometry2D.get_closest_point_to_segment(third.global_position, from, to)
			if nearest.distance_to(third.global_position) < 10.0:
				return false
	for thread in threads:
		if thread.a == other or thread.b == other:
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


func _is_water(spot: Vector2) -> bool:
	return _crosses_water(spot - Vector2(2, 0), spot + Vector2(2, 0))


func _triangle_height(a: Vector2, b: Vector2, c: Vector2) -> float:
	var longest := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
	return absf((b - a).cross(c - a)) / longest if longest > 0.0 else 0.0


func neighbours_of(flower: SacredPlant) -> Array[SacredPlant]:
	if _neighbours.is_empty():
		for thread in threads:
			for pair in [[thread.a, thread.b], [thread.b, thread.a]]:
				if not _neighbours.has(pair[0]):
					var linked: Array[SacredPlant] = []
					_neighbours[pair[0]] = linked
				_neighbours[pair[0]].append(pair[1])
	var none: Array[SacredPlant] = []
	return _neighbours.get(flower, none)


func _update_company() -> void:
	for flower in _flowers:
		flower.set_company(neighbours_of(flower))


func _look_for_sigil(flower: SacredPlant, linked: Array[SacredPlant]) -> void:
	# Each flower belongs to one sigil at most, so dense patches do not multiply rewards.
	# Three flowers of one kind go first, so mixed company never steals a moonbell seed.
	var best: Array[SacredPlant] = []
	for i in range(linked.size()):
		if is_in_sigil(linked[i]):
			continue
		for j in range(i + 1, linked.size()):
			if is_in_sigil(linked[j]) or not linked[j] in neighbours_of(linked[i]):
				continue
			var a := linked[i].global_position
			var b := linked[j].global_position
			var c := flower.global_position
			if _triangle_height(a, b, c) < min_triangle_height:
				continue
			var same_kind := linked[i].seed_type == flower.seed_type and linked[j].seed_type == flower.seed_type
			if best.is_empty() or same_kind:
				best = [linked[i], linked[j], flower]
			if same_kind:
				_complete_sigil(best)
				return
	if not best.is_empty():
		_complete_sigil(best)


func _complete_sigil(flowers: Array[SacredPlant]) -> void:
	_add_loop(flowers, true)
	sigil_formed.emit(flowers, (flowers[0].global_position + flowers[1].global_position + flowers[2].global_position) / 3.0)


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
		for next in neighbours_of(current):
			var step := (current.global_position - center).angle_to(next.global_position - center)
			var total: float = turn[current] + step
			if not turn.has(next):
				turn[next] = total
				parent[next] = current
				queue.append(next)
			elif absf(turn[next] - total) > PI:
				var ring := _include_nearby(_ring_between(current, next, parent))
				_add_loop(ring, false)
				pond_is_encircled = true
				pond_encircled.emit(ring)
				return


func _include_in_pond_ring(flower: SacredPlant) -> void:
	var neighbours := neighbours_of(flower)
	for loop in loops:
		if loop.is_sigil or flower in loop.flowers:
			continue
		var best_index := -1
		var best_distance := 70.0
		for index in range(loop.flowers.size()):
			var a := loop.flowers[index]
			var b := loop.flowers[(index + 1) % loop.flowers.size()]
			if not a in neighbours or not b in neighbours:
				continue
			var nearest := Geometry2D.get_closest_point_to_segment(flower.global_position, a.global_position, b.global_position)
			var distance := nearest.distance_to(flower.global_position)
			if distance > best_distance:
				continue
			var proposed := loop.flowers.duplicate()
			proposed.insert(index + 1, flower)
			var points := PackedVector2Array(proposed.map(func(member: SacredPlant) -> Vector2: return member.global_position))
			if not Geometry2D.is_point_in_polygon(pond.global_position, points):
				continue
			best_index = index
			best_distance = distance
		if best_index < 0:
			continue
		var previous_path := loop.path
		loop.flowers.insert(best_index + 1, flower)
		loop.grove_history.append(loop.flowers.duplicate())
		loop.path = _closed_path(loop.flowers)
		loop.colors = _blend_along(loop.path, loop.flowers, true)
		for thread in threads:
			thread.in_loop = false
		for existing in loops:
			_mark_loop_threads(existing)
		_ground.reshape_grove(loop, previous_path, _is_water)
		return


## Far-reaching threads can skip flowers that visibly belong to the ring. Take them in,
## so that every flower counts and light passes through all of them.
func _include_nearby(ring: Array[SacredPlant]) -> Array[SacredPlant]:
	var index := 0
	while index < ring.size():
		var a := ring[index]
		var b := ring[(index + 1) % ring.size()]
		var others := neighbours_of(b)
		var found: SacredPlant = null
		for flower in neighbours_of(a):
			if flower in others and not flower in ring:
				var nearest := Geometry2D.get_closest_point_to_segment(flower.global_position, a.global_position, b.global_position)
				if nearest.distance_to(flower.global_position) <= 70.0:
					found = flower
					break
		if found != null:
			ring.insert(index + 1, found)
		else:
			index += 1
	return ring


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
	if not is_sigil:
		loop.grove_history.append(flowers.duplicate())
	loop.path = _closed_path(flowers)
	loop.colors = _blend_along(loop.path, flowers, true)
	loops.append(loop)
	_mark_loop_threads(loop)
	_ground.add_grove(loop, _is_water)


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
		if not thread.a.gives_moon_seed or not thread.b.gives_moon_seed or is_in_sigil(thread.a) or is_in_sigil(thread.b):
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


## Charge enters at the closest flowers in a tree's shade and flows on along the threads.
func spread_charge() -> void:
	_charge_leads.clear()
	var level: Dictionary = {}
	for tree in get_tree().get_nodes_in_group("awake_trees"):
		var roots: Vector2 = tree.global_position
		var shaded: Array[SacredPlant] = _flowers.filter(func(flower: SacredPlant) -> bool:
			return roots.distance_to(flower.global_position) <= tree.shade_radius and not _crosses_water(roots, flower.global_position))
		shaded.sort_custom(func(x: SacredPlant, y: SacredPlant) -> bool:
			return roots.distance_squared_to(x.global_position) < roots.distance_squared_to(y.global_position))
		var fed := shaded.slice(0, leads_per_tree)
		tree.undergrowth.sense(shaded, fed, _is_water)
		if tree.charge <= 0.0:
			continue
		for flower in fed:
			_charge_leads.append([_open_path(roots, flower.global_position), tree])
			level[flower] = maxf(level.get(flower, 0.0), tree.charge)
	for flower in _flowers:
		if flower.carried_light > level.get(flower, 0.0):
			level[flower] = flower.carried_light
	_spread(level, charge_carried)
	for flower in _flowers:
		flower.charge = level.get(flower, 0.0)


## Every flower connected to the ring colours the sky: 0 is night, 1 is day.
## Flowers in the ring count fully, and others less with every step away from it.
func pond_warmth() -> float:
	var level := _pond_influence()
	var sum := 0.0
	var total := 0.0
	for flower in level:
		sum += flower.pond_warmth * level[flower]
		total += level[flower]
	return sum / total if total > 0.0 else 0.0


func _pond_influence() -> Dictionary:
	var level: Dictionary = {}
	for loop in loops:
		if not loop.is_sigil:
			for flower in loop.flowers:
				level[flower] = 1.0
	_spread(level, pond_carried)
	return level


## Pond water follows connected grown flowers; rain also reaches young and isolated ones.
func spread_water() -> void:
	var level := _pond_influence()
	for flower in _flowers:
		flower.water = maxf(rain, level.get(flower, 0.0))
	for flower in _growing:
		flower.water = rain


func _announce_pond_light() -> void:
	if loops.any(func(loop: LightLoop) -> bool: return not loop.is_sigil):
		pond_light_changed.emit(pond_warmth())


## Lets any influence flow from its sources along the threads, weakening at every flower.
func _spread(level: Dictionary, carried: float) -> void:
	var queue := level.keys()
	while not queue.is_empty():
		var current: SacredPlant = queue.pop_front()
		var passed_on: float = level[current] * carried
		if passed_on < 0.02:
			continue
		for next in neighbours_of(current):
			if passed_on > level.get(next, 0.0) + 0.001:
				level[next] = passed_on
				queue.append(next)


func _average_charge(flowers: Array[SacredPlant]) -> float:
	var sum := 0.0
	for flower in flowers:
		sum += flower.charge
	return sum / flowers.size()


func _process(delta: float) -> void:
	_time += delta
	_charge_update_left -= delta
	if _charge_update_left <= 0.0:
		_charge_update_left = CHARGE_UPDATE_TIME
		spread_charge()
		spread_water()
	for loop in loops:
		loop.age += delta
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if _hint_thread != null else 0.0, delta)
	# Slow ambient drawing is rebuilt every second frame, taking turns with other systems.
	if Engine.get_process_frames() % 2 == 0:
		queue_redraw()
		_charge_layer.queue_redraw()


func _draw() -> void:
	for echo in _formation_echoes:
		_draw_formation_echo(echo)
	var total := 0.0
	for thread in threads:
		total += thread.path.get_baked_length()
	_detail = minf(1.0, FULL_DETAIL_LENGTH / maxf(total, 1.0))
	for loop in loops:
		if loop.is_sigil:
			_draw_sigil(loop)
	for thread in threads:
		if not thread.in_loop:
			_draw_breeze(thread.path, thread.colors, false, 0.75, 1.0)
	for loop in loops:
		_draw_breeze(loop.path, loop.colors, true, smoothstep(0.0, 2.0, loop.age), _resting_level(loop))


func _draw_formation_echo(echo: Dictionary) -> void:
	var points: PackedVector2Array = echo["path"]
	if points.size() < 2:
		return
	var center := Vector2.ZERO
	for point in points:
		center += point
	center /= points.size()
	var glow := _glow_at(center, resting_glow)
	var color: Color = echo["color"]
	draw_polyline(points, Color(color, 0.34 * glow), 1.4, echo["closed"])
	var star: PackedVector2Array = echo["star"]
	if not star.is_empty():
		draw_polyline(star, Color(color, 0.18 * glow), 1.2, true)
	var pentagram: PackedVector2Array = echo["pentagram"]
	if not pentagram.is_empty():
		draw_polyline(pentagram, Color(color, 0.16 * glow), 1.0, true)


func _draw_charge() -> void:
	for lead in _charge_leads:
		if is_instance_valid(lead[1]):
			_draw_breeze(lead[0], _charge_colors, false, lead[1].charge, 1.0, _charge_layer)
	for thread in threads:
		var passing := minf(thread.a.charge, thread.b.charge)
		if passing > 0.02 and not thread.in_loop:
			_draw_breeze(thread.path, _charge_colors, false, passing, 1.0, _charge_layer)
	for loop in loops:
		var passing := _average_charge(loop.flowers)
		if passing > 0.02:
			_draw_breeze(loop.path, _charge_colors, true, passing, _resting_level(loop), _charge_layer)


## A new pattern shines fully for a moment before it settles.
func _resting_level(loop: LightLoop) -> float:
	return lerpf(1.0, resting_glow, smoothstep(6.0, 12.0, loop.age))


func _glow_at(spot: Vector2, resting: float) -> float:
	if not is_instance_valid(fairy):
		return 1.0
	var nearness := 1.0 - smoothstep(waking_distance * 0.4, waking_distance, spot.distance_to(fairy.global_position))
	return lerpf(resting, 1.0, nearness)


static func make_mote_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


func _open_path(from: Vector2, to: Vector2) -> Curve2D:
	var path := Curve2D.new()
	var bow := (to - from).orthogonal() * 0.1
	path.add_point(from, Vector2.ZERO, (to - from) / 3.0 + bow)
	path.add_point(to, (from - to) / 3.0 - bow, Vector2.ZERO)
	return path


func _closed_path(flowers: Array[SacredPlant]) -> Curve2D:
	var path := Curve2D.new()
	var count := flowers.size()
	for index in range(count + 1):
		var here := flowers[index % count].global_position
		var before := flowers[(index + count - 1) % count].global_position
		var after := flowers[(index + 1) % count].global_position
		var direction := (after - before).normalized()
		path.add_point(here, -direction * here.distance_to(before) * 0.25, direction * here.distance_to(after) * 0.25)
	return path


## Light takes on the colour of each flower that it passes.
func _blend_along(path: Curve2D, flowers: Array[SacredPlant], closed: bool = false) -> Gradient:
	var stops: Array[Array] = []
	for index in range(flowers.size()):
		var place := path.get_closest_offset(flowers[index].global_position) / path.get_baked_length()
		if index == 0:
			place = 0.0
		stops.append([place, flowers[index].light_color.lightened(0.15)])
	if closed:
		stops.append([1.0, stops[0][1]])
	stops.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(stops.map(func(stop: Array) -> float: return stop[0]))
	gradient.colors = PackedColorArray(stops.map(func(stop: Array) -> Color: return stop[1]))
	return gradient


## Motes spiral around a slowly meandering path, with a few short wisps of wind among them.
func _draw_breeze(path: Curve2D, blend: Gradient, closed: bool, strength: float, resting: float, canvas: CanvasItem = self) -> void:
	var length := path.get_baked_length()

	# A very full garden drops the wisps and keeps a few motes on every thread.
	var wisps := maxi(1, roundi(length / 110.0)) if _detail > 0.5 else 0
	for index in range(wisps):
		var head := length * index / maxi(1, roundi(length / 110.0)) + _time * light_speed * 1.3
		var side := 4.0 * sin(_time * 0.6 + index * 2.4)
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for step in range(25):
			var travelled := head - step * 4.0
			# Do not join the end of an open path to its beginning.
			if not closed and floorf(travelled / length) != floorf(head / length):
				break
			var along := step / 24.0
			points.append(_breeze_point(path, travelled, length, closed, Vector2(0.0, side)))
			colors.append(Color(blend.sample(fposmod(travelled, length) / length), 0.2 * strength * _glow_at(points[-1], resting) * sin(PI * along) * _end_fade(travelled, length, closed)))
		if points.size() > 1:
			canvas.draw_polyline_colors(points, colors, 1.5, true)

	for index in range(maxi(maxi(2, roundi(6.0 * _detail)), int(length * _detail / 10.0))):
		var chance := fposmod(index * 0.618034, 1.0)
		var other_chance := fposmod(index * 0.754878, 1.0)
		var travelled := chance * length + _time * light_speed * (0.7 + 0.6 * other_chance)
		var angle := _time * (0.8 + 0.7 * chance) + other_chance * TAU
		var radius := spiral_radius * (0.35 + 0.65 * other_chance)
		var spot := _breeze_point(path, travelled, length, closed, Vector2(sin(angle), cos(angle)) * radius)
		# The far side of the spiral is smaller and dimmer, and gusts pass along the path.
		var depth := 0.5 + 0.5 * sin(angle)
		var gust := 0.6 + 0.4 * sin(TAU * 2.0 * travelled / length - _time * 0.9)
		var alpha := strength * _glow_at(spot, resting) * gust * (0.4 + 0.6 * depth) * _end_fade(travelled, length, closed)
		var size := (6.0 + 6.0 * other_chance) * (0.7 + 0.3 * depth)
		canvas.draw_texture_rect(_mote_texture, Rect2(spot - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, Color(blend.sample(fposmod(travelled, length) / length), alpha))


func _breeze_point(path: Curve2D, travelled: float, length: float, closed: bool, offset: Vector2) -> Vector2:
	var place := path.sample_baked_with_rotation(fposmod(travelled, length))
	# Whole waves keep the meander seamless where a closed path meets itself.
	var waves := maxf(1.0, roundf(length / 120.0))
	var meander := 4.0 * sin(TAU * waves * travelled / length - _time * 0.5)
	return place * ((offset + Vector2(0.0, meander)) * _end_fade(travelled, length, closed))


func _end_fade(travelled: float, length: float, closed: bool) -> float:
	return 1.0 if closed else sqrt(sin(PI * fposmod(travelled, length) / length))


## The formation star fades to a quiet five-point mark and tiny resting lights.
func _draw_sigil(loop: LightLoop) -> void:
	var a := loop.flowers[0].global_position
	var b := loop.flowers[1].global_position
	var c := loop.flowers[2].global_position
	var color := ((loop.flowers[0].light_color + loop.flowers[1].light_color + loop.flowers[2].light_color) / 3.0).lightened(0.4)
	# The largest circle inside the triangle, flattened to lie on the ground. It keeps
	# the star's shape even when the triangle itself is long and narrow.
	var sides := Vector3(b.distance_to(c), c.distance_to(a), a.distance_to(b))
	var perimeter := sides.x + sides.y + sides.z
	var center := (a * sides.x + b * sides.y + c * sides.z) / perimeter
	var radius := absf((b - a).cross(c - a)) / perimeter
	var axes := Vector2(radius, radius * 0.6) * smoothstep(0.0, 1.5, loop.age)

	var star := PackedVector2Array()
	for index in range(13):
		var angle := TAU * index / 12.0 + _time * 0.04
		star.append(center + Vector2.from_angle(angle) * axes * (0.95 if index % 2 == 0 else 0.45))
	var line_strength := 1.0 - smoothstep(4.0, 9.0, loop.age)
	if line_strength > 0.0:
		draw_polyline(star, Color(color, 0.3 * line_strength), 1.5, true)

	var glow := _glow_at(center, _resting_level(loop))
	var points := PackedVector2Array()
	for index in range(5):
		var angle := TAU * index / 5.0 - PI * 0.5 + _time * 0.04
		points.append(center + Vector2.from_angle(angle) * axes * 0.62)
	var pentagram := PackedVector2Array()
	for index in [0, 2, 4, 1, 3, 0]:
		pentagram.append(points[index])
	draw_polyline(pentagram, Color(color, 0.2 * glow), 1.1, true)

	for index in range(0, 12, 2):
		var twinkle := 0.5 + 0.5 * sin(_time * (0.7 + 0.13 * index) + index * 2.4)
		var size := 9.0 + 4.0 * twinkle
		draw_texture_rect(_mote_texture, Rect2(star[index] - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, Color(color, glow * (0.3 + 0.5 * twinkle)))
