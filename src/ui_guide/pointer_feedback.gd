class_name BankFeedback
extends Node2D
## Under the flora. Each pair is a real dry thread. A settling root has no graph edge.

const TRAIL_SECONDS := 0.55

class RootTrail:
	var origin: Vector2
	var root: Vector2
	var started: float


var threads := PackedVector2Array()
var roots := PackedVector2Array()
var _relay_root := Vector2.INF
var _targets := PackedVector2Array()
var _point := Vector2.INF
var _moss := Vector2.INF
var _time := 0.0
var _moved := -1.0
var _trails: Array[RootTrail] = []


func present(time: float, point: Vector2, on_moss: bool, relay_root: Vector2, targets: PackedVector2Array) -> void:
	_relay_root = relay_root
	_targets = targets
	_time = time
	# Backdated weave trails can arrive after a recent player planting.
	for i in range(_trails.size() - 1, -1, -1):
		if time - _trails[i].started >= TRAIL_SECONDS:
			_trails.remove_at(i)
	_point = point
	if not on_moss:
		_moss = Vector2.INF
	elif point != _moss:
		_moved = time
		_moss = point
	queue_redraw()


func settle(origin: Vector2, root: Vector2, started := _time) -> void:
	var trail := RootTrail.new()
	trail.origin = origin
	trail.root = root
	trail.started = started
	_trails.append(trail)


func _draw_relay_preview() -> void:
	# The dotted reach is a distance guide. Only the dashed paths are possible links.
	for i in 80:
		var angle := TAU * i / 80.0
		var at := _relay_root + Vector2.from_angle(angle) * CircuitGraph.ROOT_REACH
		if PondBank.BOUNDS.has_point(at):
			draw_circle(at, 1.35, Color("ffefaf90"), true, -1, true)
	for target in _targets:
		draw_dashed_line(_relay_root, target, Color("20423599"), 4, 6, true, true)
		draw_dashed_line(_relay_root, target, Color("aaffec"), 1.8, 6, true, true)
		draw_arc(target, 11, 0, TAU, 32, Color("c1ffdc"), 1.6, true)


func _draw() -> void:
	if _relay_root.is_finite():
		_draw_relay_preview()
	for i in range(0, roots.size(), 2):
		var start := roots[i]
		var end := roots[i + 1]
		draw_line(start, end, Color("20423599"), 4, true)
		draw_line(start, end, Color("8fffd7c4"), 1.5, true)
	for i in range(0, threads.size(), 2):
		var a := threads[i]
		var b := threads[i + 1]
		draw_line(a, b, Color("31463570"), 2.5, true)
		draw_line(a, b, Color("ededa299"), 1.15, true)
		if not _point.is_finite():
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(_point, a, b)
		var glow := 1.0 - smoothstep(3, 30, _point.distance_to(nearest))
		if glow > 0:
			var length := a.distance_to(b)
			var center := a.distance_to(nearest)
			var start := a.lerp(b, maxf(0, center - 18) / length)
			var end := a.lerp(b, minf(length, center + 18) / length)
			draw_line(start, end, Color(1, 0.91, 0.45, 0.23 * glow), 5, true)
			draw_line(start, end, Color(1, 1, 0.88, glow), 1.8, true)
	var age := _time - _moved
	if _moss.is_finite() and age < 0.68:
		for i in 6:
			var direction := Vector2.from_angle(i * 2.4 + _time * 0.36)
			var at := _moss + direction * (10 + (i % 3) * 5 + age * 15) + Vector2.UP * age * 10
			var light := Color(1, 0.94, 0.61, (0.7 - age) * (0.7 + 0.3 * sin(i + _time * 4)))
			draw_circle(at, 1.1 + (i % 2) * 0.5, light, true, -1, true)
	for trail in _trails:
		var phase := (_time - trail.started) / TRAIL_SECONDS
		var path := PackedVector2Array()
		var side := trail.origin.direction_to(trail.root).orthogonal()
		for i in 29:
			var t := i / 28.0
			path.append(trail.origin.lerp(trail.root, t) + side * sin(t * PI) * (12 + sin(t * 16) * 4))
		draw_polyline(path, Color(0.93, 0.68, 0.37, 0.88 * (1 - phase)), 2, true)
		draw_arc(trail.root, 5 + phase * 14, 0, TAU, 32, Color(1, 0.89, 0.53, 1 - phase), 2, true)
