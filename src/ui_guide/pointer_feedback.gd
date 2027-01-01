class_name BankFeedback
extends Node2D
## Retained geometry under the flora. One particle pass above it keeps routes
## legible through crowns. Neither layer owns any simulation state.

const Particles := preload("res://src/ui_guide/feedback_particles.gd")
const TRAIL_SECONDS := 0.55
const MOMENT_SECONDS := 1.45
const AMBER := Color("ffbe56")
const MINT := Color("85ffcd")
const ROOT_INK := Color("93f4ce")
const THREAD_INK := Color("fff3b0")
const RING_RADIUS := 16.0

class Spark:
	var root: Vector2
	var target: Vector2
	var color: Color
	var started: float
	var outer: Line2D
	var inner: Line2D

class RootTrail:
	var origin: Vector2
	var root: Vector2
	var started: float
	var path: Line2D
	var ring: Line2D


var threads := PackedVector2Array()
var roots := PackedVector2Array()
var root_signals := PackedVector2Array()
var thread_signals := PackedVector2Array()
var _old_roots := PackedVector2Array()
var _old_threads := PackedVector2Array()
var _relay_root := Vector2.INF
var _targets := PackedVector2Array()
var _moss := Vector2.INF
var _time := 0.0
var triangle := PackedVector2Array()
var _glimmer := Node2D.new()
var _moved := -1.0
var _trails: Array[RootTrail] = []
var _sparks: Array[Spark] = []
var _walk_path := PackedVector2Array()
var _halo := AMBER
var _destination: Line2D
var _particles := Particles.new()
var _route_capacity := 0
var _links: Array[Line2D] = []
var _highlights: Array[Line2D] = []
var _dashes: Array[Line2D] = []
var _markers: Array[Line2D] = []
var _free_rings: Array[Line2D] = []
var _free_paths: Array[Line2D] = []
var _circle := PackedVector2Array()
var _stroke := _ink()
var _loop := _ink(true)
var _dashed := _ink(false, true)


func _ready() -> void:
	for i in 56:
		_circle.append(Vector2.from_angle(TAU * i / 56.0) * RING_RADIUS)
	_destination = _line(_loop)
	_destination.z_index = 5
	add_child(_particles)
	_glimmer.z_index = 4
	add_child(_glimmer)
	_glimmer.draw.connect(_draw_triangle)


func show_triangle(points: PackedVector2Array) -> void:
	if points.is_empty() and triangle.is_empty():
		return
	triangle = points
	_glimmer.queue_redraw()


func _draw_triangle() -> void:
	if triangle.size() != 3 or (triangle[1] - triangle[0]).cross(triangle[2] - triangle[0]) == 0:
		return
	var pulse := 0.5 + 0.5 * sin(_time * 2.4)
	var gold := Color("ffda78")
	_glimmer.draw_colored_polygon(triangle, Color(gold, 0.13 + 0.08 * pulse))
	for i in 3:
		var a := triangle[i]
		var b := triangle[(i + 1) % 3]
		_glimmer.draw_line(a, b, Color(gold, 0.15), 5, true)
		_glimmer.draw_line(a, b, Color(gold, 0.77), 1.4, true)
		_glimmer.draw_circle(a.lerp(b, fposmod(_time * 0.29, 1.0)), 2.2, Color("fff2ba"), true, -1, true)


static func _ink(ring := false, dashed := false) -> ShaderMaterial:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://src/ui_guide/feedback_line.gdshader")
	ink.set_shader_parameter(&"loop", ring)
	ink.set_shader_parameter(&"dashed", dashed)
	return ink


func _line(ink: ShaderMaterial) -> Line2D:
	var line := Line2D.new()
	line.material = ink
	line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	line.closed = ink == _loop
	line.width = 7.0 if line.closed else 1.0
	line.points = _circle if line.closed else PackedVector2Array([Vector2.ZERO, Vector2.RIGHT])
	line.hide()
	add_child(line)
	return line


# Change transforms and modulation only. Editing Line2D points, width or
# default_color during presentation would rebuild the strip every frame.
static func _segment(line: Line2D, a: Vector2, b: Vector2, width: float, tint: Color) -> void:
	var along := b - a
	line.transform = Transform2D(along, -along.normalized().orthogonal() * width, a)
	line.self_modulate = tint
	line.show()


static func _ring(line: Line2D, center: Vector2, radius: float, squash: float, tint: Color) -> void:
	line.position = center
	line.scale = Vector2(1, squash) * (radius / RING_RADIUS)
	line.self_modulate = tint
	line.show()


func _take_ring() -> Line2D:
	return _line(_loop) if _free_rings.is_empty() else _free_rings.pop_back()


func _release_ring(line: Line2D) -> void:
	line.hide()
	_free_rings.append(line)


func _expire(time: float) -> void:
	# Backdated weaves can arrive after a newer player planting.
	for i in range(_trails.size() - 1, -1, -1):
		var trail := _trails[i]
		if time - trail.started >= TRAIL_SECONDS:
			trail.path.hide()
			_free_paths.append(trail.path)
			_release_ring(trail.ring)
			_trails.remove_at(i)
	while not _sparks.is_empty() and time - _sparks[0].started >= MOMENT_SECONDS:
		var spark: Spark = _sparks.pop_front()
		_release_ring(spark.outer)
		_release_ring(spark.inner)


func clear_garden() -> void:
	show_triangle(PackedVector2Array())
	show_walk(null)
	_expire(INF)
	_moss = Vector2.INF
	_particles.count = 0
	_particles.route_start = 0
	_particles.finish()


func _reserve() -> void:
	# 80 reach marks, six moss motes, one glint per real link and seven
	# stars per celebration. Only events and topology changes can resize.
	_particles.reserve(86 + root_signals.size() + thread_signals.size() + _sparks.size() * 7 + _route_capacity)


func show_walk(walk: WalkPreview) -> void:
	_walk_path.clear()
	_route_capacity = 0
	_destination.hide()
	_particles.multimesh.visible_instance_count = _particles.route_start
	if walk == null or not walk.target_position.is_finite():
		return
	_walk_path.append(walk.origin)
	_walk_path.append_array(walk.route)
	match walk.destination:
		WalkPreview.Destination.CANOPY:
			_halo = MINT
		WalkPreview.Destination.POND:
			_halo = Color("9ddfff")
		_:
			_halo = AMBER
	var length := 0.0
	for i in range(1, _walk_path.size()):
		length += _walk_path[i].distance_to(_walk_path[i - 1])
	_route_capacity = ceili(length / 8.0) + ceili(length / 34.0) + 2
	_reserve()


func _route() -> void:
	var end := _walk_path[-1]
	_ring(_destination, end, 16.0 + 1.4 * sin(_time * 3.6), 0.68, _halo)
	# Count back from the target so stationary dots never jump as the walker
	# advances. Carry both spacings across corners without cutting the bend.
	var dot := 9.0
	var side := 1.6
	var glint := fposmod(-_time * 44.0, 34.0)
	for i in range(_walk_path.size() - 1, 0, -1):
		var start := _walk_path[i - 1]
		var length := end.distance_to(start)
		var back := end.direction_to(start)
		while dot < length:
			var at := end + back * dot + back.orthogonal() * side
			_particles.put(at, 3.2, AMBER, Particles.Shape.FOOT)
			dot += 8.0
			side = -side
		while glint < length:
			_particles.put(end + back * glint, 6, AMBER, Particles.Shape.GLINT, back.angle())
			glint += 34.0
		dot -= length
		glint -= length
		end = start


func celebrate(root: Vector2, target: Vector2, color: Color) -> void:
	var spark := Spark.new()
	spark.root = root
	spark.target = target
	spark.color = color
	spark.started = _time
	spark.outer = _take_ring()
	spark.inner = _take_ring()
	_sparks.append(spark)
	_reserve()


func _celebrations() -> void:
	for spark in _sparks:
		var phase := (_time - spark.started) / MOMENT_SECONDS
		var radius := 9.0 + 53.0 * (1.0 - pow(1.0 - phase, 2))
		_ring(spark.outer, spark.root, radius, 0.57, Color(spark.color, 0.7 * (1 - phase)))
		_ring(spark.inner, spark.root, radius * 0.76, 0.57, Color(spark.color, 0.38 * (1 - phase)))
		for i in 7:
			var t := phase * 1.55 - i * 0.085
			if t <= 0 or t >= 1:
				continue
			var arc := sin(PI * t)
			var at := spark.root.lerp(spark.target, t) + Vector2(12 * cos(i * 2.4), -29 - i) * arc
			_particles.put(at, 4 + 2 * arc, Color(spark.color, arc), Particles.Shape.STAR)


func settle(origin: Vector2, root: Vector2, started := _time) -> void:
	var trail := RootTrail.new()
	trail.origin = origin
	trail.root = root
	trail.started = started
	trail.ring = _take_ring()
	trail.path = _line(_stroke) if _free_paths.is_empty() else _free_paths.pop_back()
	var path := PackedVector2Array()
	var side := origin.direction_to(root).orthogonal()
	for i in 29:
		var t := i / 28.0
		path.append(origin.lerp(root, t) + side * sin(t * PI) * (12 + sin(t * 16) * 4))
	trail.path.points = path
	trail.path.width = 7
	_trails.append(trail)


func sync_links(model: GardenModel, snap: bool) -> void:
	var new_roots := model.thread_segments(true)
	var new_threads := model.thread_segments()
	var previous_roots := root_signals
	var previous_threads := thread_signals
	root_signals = model.link_signals(true)
	thread_signals = model.link_signals()
	_old_roots = root_signals if snap or new_roots != roots else previous_roots
	_old_threads = thread_signals if snap or new_threads != threads else previous_threads
	roots = new_roots
	threads = new_threads
	var count := root_signals.size() + thread_signals.size()
	while _links.size() < count:
		_links.append(_line(_stroke))
		_highlights.append(_line(_stroke))
	for i in range(count, _links.size()):
		_links[i].hide()
		_highlights[i].hide()
	_reserve()


# Potential keeps the path legible. A moving glint requires actual transfer.
static func pulse_strength(state: Vector2) -> float:
	return minf(1.0, 6.0 * absf(state.y))


func _present_links(points: PackedVector2Array, old: PackedVector2Array, current: PackedVector2Array,
		relay: bool, fraction: float, point: Vector2) -> void:
	var ink := ROOT_INK if relay else THREAD_INK
	var offset := 0 if relay else root_signals.size()
	for i in current.size():
		var state := old[i].lerp(current[i], fraction)
		var a := points[2*i]
		var b := points[2*i + 1]
		var power := pulse_strength(state)
		var weight := state.x * 0.55 + power * 0.30
		var width := 6.0 if relay else 5.0
		_segment(_links[offset + i], a, b, width + weight, Color(ink, 0.28 + 0.84 * weight))
		if power > 0.001:
			var t := fposmod(_time * 0.52 + 0.095 * i, 1.0)
			var at := a.lerp(b, t if state.y > 0 else 1.0 - t)
			var fade := power * sin(t * PI)
			_particles.put(at, 4.0 + 5.0 * power, Color(ink, fade), Particles.Shape.GLINT, (b - a).angle())
		var highlight := _highlights[offset + i]
		if not point.is_finite():
			highlight.hide()
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(point, a, b)
		var glow := (1.0 - smoothstep(3, 30, point.distance_to(nearest))) * (0.25 + weight)
		if glow <= 0:
			highlight.hide()
			continue
		var length := a.distance_to(b)
		var center := a.distance_to(nearest)
		var start := a.lerp(b, maxf(0, center - 18) / length)
		var end := a.lerp(b, minf(length, center + 18) / length)
		_segment(highlight, start, end, 8, Color(1, 1, 0.88, glow))


func _relay(root: Vector2, targets: PackedVector2Array) -> void:
	if root != _relay_root or targets != _targets:
		_relay_root = root
		_targets = targets
		while _dashes.size() < targets.size():
			_dashes.append(_line(_dashed))
			_markers.append(_line(_loop))
		for i in _dashes.size():
			if root.is_finite() and i < targets.size():
				_segment(_dashes[i], root, targets[i], 8, MINT)
				_ring(_markers[i], targets[i], 11, 1, MINT)
			else:
				_dashes[i].hide()
				_markers[i].hide()
	if root.is_finite():
		for i in 80:
			var at := root + Vector2.from_angle(TAU * i / 80.0) * CircuitGraph.ROOT_REACH
			if PondBank.BOUNDS.has_point(at):
				_particles.put(at, 1.9, Color(1, 0.94, 0.69, 0.56))


func present(time: float, fraction: float, point: Vector2, on_moss: bool, relay_root: Vector2, targets: PackedVector2Array) -> void:
	_time = time
	_expire(time)
	_particles.count = 0
	_relay(relay_root, targets)
	_present_links(roots, _old_roots, root_signals, true, fraction, point)
	_present_links(threads, _old_threads, thread_signals, false, fraction, point)
	_celebrations()
	if not on_moss:
		_moss = Vector2.INF
	elif point != _moss:
		_moved = time
		_moss = point
	var age := time - _moved
	if _moss.is_finite() and age < 0.68:
		for i in 6:
			var direction := Vector2.from_angle(i * 2.4 + time * 0.36)
			var at := _moss + direction * (10 + (i % 3) * 5 + age * 15) + Vector2.UP * age * 10
			var light := Color(1, 0.94, 0.61, (0.7 - age) * (0.7 + 0.3 * sin(i + time * 4)))
			_particles.put(at, 1.6 + (i % 2) * 0.6, light)
	for trail in _trails:
		var phase := (time - trail.started) / TRAIL_SECONDS
		trail.path.self_modulate = Color(0.93, 0.68, 0.37, 0.88 * (1 - phase))
		trail.path.show()
		_ring(trail.ring, trail.root, 5 + phase * 14, 1, Color(1, 0.89, 0.53, 1 - phase))
	_particles.route_start = _particles.count
	if not _walk_path.is_empty():
		_route()
	_particles.finish()
