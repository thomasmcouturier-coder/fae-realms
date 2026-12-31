class_name LightWeb
extends Node2D
## Links mature flowers with threads of light and recognises closed loops.
## This node must stay at the origin of the clearing: it draws in ground coordinates.
## It keeps the thread graph, sigils, signals and public API; helpers it owns do the rest:
## PondRing (_ring) finds and grows the pond ring, LightFlow (_flow) spreads charge, water
## and warmth, LightWebArt (_art) draws, and LightWebSave (_save) captures and restores.

signal thread_formed(flower: SacredPlant)
signal sigil_formed(flowers: Array[SacredPlant], center: Vector2)
signal pond_encircled(members: Array[LightMember])
signal pond_ring_removed
## Emitted when flowers change while a ring surrounds the pond.
signal pond_light_changed(warmth: float)

class LightThread:
	var a: LightMember
	var b: LightMember
	var in_loop: bool = false
	var path: Curve2D
	var colors: Gradient

class LightLoop:
	var members: Array[LightMember] = []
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
@export_range(0.1, 0.95, 0.05) var charge_carried: float = 0.3
## How much pond water or sky colour is left after it passes from one flower to the next.
@export_range(0.1, 0.95, 0.05) var pond_carried: float = 0.85
## How many flowers in its shade a charged tree feeds directly.
@export var leads_per_tree: int = 3

const MAX_FORMATION_ECHOES := 128
const CHARGE_UPDATE_TIME: float = 0.25
## Gardens with more pixels of thread than this get sparser motes, to stay smooth.
const FULL_DETAIL_LENGTH: float = 6000.0

@onready var _hint: Polygon2D = $Hint
@onready var _ground: GroveGround = $GroveGround

var pond: Area2D
var focus: PlayerFocus
var threads: Array[LightThread] = []
var loops: Array[LightLoop] = []
var pond_is_encircled: bool = false
var rain: float = 0.0
## Only a nexus that inherited a flower participates in the graph.
var _nexus: LightMember
var _flowers: Array[SacredPlant] = []
var _growing: Array[SacredPlant] = []
var _time: float = 0.0
var _hint_thread: LightThread
var _charge_layer: Node2D
var _charge_update_left: float = 0.0
var _neighbours: Dictionary = {}
var _formation_echoes: Array[Dictionary] = []
var _art := LightWebArt.new(self)
var _save := LightWebSave.new(self)
var _ring := PondRing.new(self)
var _flow := LightFlow.new(self)


func _ready() -> void:
	_hint.modulate.a = 0.0
	# Above the storm's darkness, so that charge glows in the dark.
	_charge_layer = Node2D.new()
	_charge_layer.z_index = 6
	_charge_layer.draw.connect(_art.draw_charge)
	add_child(_charge_layer)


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
	_ring.take_in(flower)
	_update_hint()
	_flow.announce_pond_light()


## Transfer links before tree_exiting removes the flower and its sigil.
## Keeping the loop object preserves its age, moss and settled state.
func replace_with_nexus(flower: SacredPlant, nexus: LightMember) -> void:
	preserve_flower_formation(flower)
	attach_nexus(nexus, flower)
	nexus.charge = flower.charge
	for thread in threads:
		if thread.a == flower:
			thread.a = nexus
		if thread.b == flower:
			thread.b = nexus
	_neighbours.clear()
	for loop in loops:
		if loop.is_sigil or flower not in loop.members:
			continue
		loop.members[loop.members.find(flower)] = nexus
		for stage in loop.grove_history:
			var index: int = stage.find(flower)
			if index >= 0:
				stage[index] = nexus


func attach_nexus(nexus: LightMember, source: SacredPlant) -> void:
	_nexus = nexus
	nexus.light_color = source.light_color
	nexus.pond_warmth = source.pond_warmth
	nexus.tree_exiting.connect(remove_nexus.bind(nexus), CONNECT_ONE_SHOT)


func remove_nexus(nexus: LightMember) -> void:
	if _nexus == nexus:
		_nexus = null
		_remove_member(nexus)


func remove_flower(flower: SacredPlant) -> void:
	_growing.erase(flower)
	_flowers.erase(flower)
	_remove_member(flower)


func _remove_member(member: LightMember) -> void:
	var had_pond_ring := pond_is_encircled
	threads = threads.filter(func(thread: LightThread) -> bool: return thread.a != member and thread.b != member)
	_neighbours.clear()
	for loop in loops:
		if member in loop.members:
			_ground.remove_grove(loop)
	loops = loops.filter(func(loop: LightLoop) -> bool: return not member in loop.members)
	for thread in threads:
		thread.in_loop = false
	for loop in loops:
		_mark_loop_threads(loop)
	pond_is_encircled = loops.any(func(loop: LightLoop) -> bool: return not loop.is_sigil)
	_ring.after_removal(had_pond_ring)
	_update_company()
	_update_hint()
	_flow.announce_pond_light()


## Keeps a quiet visual trace when a nexus absorbs a flower from a pattern.
func preserve_flower_formation(flower: SacredPlant) -> void:
	for thread in threads:
		if thread.in_loop or (thread.a != flower and thread.b != flower):
			continue
		var linked_flowers: Array[LightMember] = [thread.a, thread.b]
		_formation_echoes.append(_make_formation_echo(thread.path, false, linked_flowers))
	for loop in loops:
		if flower not in loop.members:
			continue
		var echo := _make_formation_echo(loop.path, true, loop.members)
		if loop.is_sigil:
			_add_sigil_echo(echo, loop.members)
		_formation_echoes.append(echo)
	while _formation_echoes.size() > MAX_FORMATION_ECHOES:
		_formation_echoes.pop_front()
	queue_redraw()


func _make_formation_echo(path: Curve2D, closed: bool, flowers: Array[LightMember]) -> Dictionary:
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


func _add_sigil_echo(echo: Dictionary, flowers: Array[LightMember]) -> void:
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
func capture(plants: Array[Node2D], rings: Array) -> Dictionary:
	return _save.capture(plants, rings)


## Brings back saved links without celebrating them or giving their gifts again.
func restore(plants: Array[Node2D], saved: Dictionary) -> bool:
	return _save.restore(plants, saved)


func _valid_grove_history(history: Variant, final_flowers: Array[LightMember], plants: Array[Node2D]) -> bool:
	return _save.valid_grove_history(history, final_flowers, plants)


func _add_thread(a: LightMember, b: LightMember) -> void:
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
		if loop.is_sigil and flower in loop.members:
			return true
	return false


## Flowers in any completed pattern are settled: they stop scattering seeds.
func is_settled(flower: SacredPlant) -> bool:
	for loop in loops:
		if flower in loop.members:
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


## Forwarders to the world query, kept for tests and callers that use these names.
func _crosses_water(from: Vector2, to: Vector2) -> bool:
	return WorldQuery.of(self).crosses_water(from, to)


func _is_water(spot: Vector2) -> bool:
	return WorldQuery.of(self).is_water(spot)


func _triangle_height(a: Vector2, b: Vector2, c: Vector2) -> float:
	var longest := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
	return absf((b - a).cross(c - a)) / longest if longest > 0.0 else 0.0


## Flower-only view for petal sharing, sigils and altar gifts.
func neighbours_of(flower: SacredPlant) -> Array[SacredPlant]:
	var flowers: Array[SacredPlant] = []
	for member in linked_members(flower):
		if member is SacredPlant:
			flowers.append(member)
	return flowers


func linked_members(member: LightMember) -> Array[LightMember]:
	if _neighbours.is_empty():
		for thread in threads:
			for pair in [[thread.a, thread.b], [thread.b, thread.a]]:
				if not _neighbours.has(pair[0]):
					var linked: Array[LightMember] = []
					_neighbours[pair[0]] = linked
				_neighbours[pair[0]].append(pair[1])
	var none: Array[LightMember] = []
	return _neighbours.get(member, none)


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
	var members: Array[LightMember] = []
	members.assign(flowers)
	_add_loop(members, true)
	sigil_formed.emit(flowers, (flowers[0].global_position + flowers[1].global_position + flowers[2].global_position) / 3.0)


func _add_loop(flowers: Array[LightMember], is_sigil: bool) -> void:
	var loop := LightLoop.new()
	loop.members = flowers
	loop.is_sigil = is_sigil
	if not is_sigil:
		loop.grove_history.append(flowers.duplicate())
	loop.path = _closed_path(flowers)
	loop.colors = _blend_along(loop.path, flowers, true)
	loops.append(loop)
	_mark_loop_threads(loop)
	_ground.add_grove(loop, WorldQuery.of(self))


func _mark_loop_threads(loop: LightLoop) -> void:
	for index in range(loop.members.size()):
		var a := loop.members[index]
		var b := loop.members[(index + 1) % loop.members.size()]
		for thread in threads:
			if (thread.a == a and thread.b == b) or (thread.a == b and thread.b == a):
				thread.in_loop = true


func _update_hint() -> void:
	_hint_thread = null
	for index in range(threads.size() - 1, -1, -1):
		var thread := threads[index]
		if not thread.a is SacredPlant or not thread.b is SacredPlant:
			continue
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
	var reach: float = _hint_thread.a.connection_reach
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
	_flow.spread_charge()


## Every flower connected to the ring colours the sky: 0 is night, 1 is day.
func pond_warmth() -> float:
	return _flow.pond_warmth()


## Forwarder kept for WorldQuery.pond_influence.
func _pond_influence() -> Dictionary:
	return _flow.pond_influence()


## Pond water follows connected grown flowers; rain also reaches young and isolated ones.
func spread_water() -> void:
	_flow.spread_water()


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
	_art.draw()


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


func _closed_path(flowers: Array[LightMember]) -> Curve2D:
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
func _blend_along(path: Curve2D, flowers: Array[LightMember], closed: bool = false) -> Gradient:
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
