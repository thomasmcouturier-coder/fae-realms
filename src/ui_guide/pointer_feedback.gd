class_name BankFeedback
extends Node2D
## Under the flora. Each pair is a real dry thread. A settling root has no graph edge.

const TRAIL_SECONDS := 0.55
const MOMENT_SECONDS := 1.45
const AMBER := Color("ffbe56")
const MINT := Color("85ffcd")

class Spark:
	var root: Vector2
	var target: Vector2
	var color: Color
	var started: float

class RootTrail:
	var origin: Vector2
	var root: Vector2
	var started: float


var threads := PackedVector2Array()
var roots := PackedVector2Array()
var root_signals := PackedVector2Array()
var thread_signals := PackedVector2Array()
var _old_roots := PackedVector2Array()
var _old_threads := PackedVector2Array()
var _fraction := 0.0
var _relay_root := Vector2.INF
var _targets := PackedVector2Array()
var _point := Vector2.INF
var _moss := Vector2.INF
var _time := 0.0
var _moved := -1.0
var _trails: Array[RootTrail] = []
var _sparks: Array[Spark] = []
var _glints := Node2D.new()
var _walk_path := PackedVector2Array()
var _halo := AMBER


func _ready() -> void:
	# Ripple beneath the subject, glints above the flower and below the guide.
	_glints.z_index = 5
	add_child(_glints)
	_glints.draw.connect(_draw_sparks)
	_glints.draw.connect(_draw_walk)


func clear_garden() -> void:
	show_walk(null)
	_trails.clear()
	_sparks.clear()
	_glints.queue_redraw()


## Only replace geometry on a new reading. The glint layer keeps even a
## sheltered route visible without changing foliage depth or pointer targets.
func show_walk(walk: WalkPreview) -> void:
	_walk_path.clear()
	if walk != null and walk.target_position.is_finite():
		_walk_path.append(walk.origin)
		_walk_path.append_array(walk.route)
		match walk.destination:
			WalkPreview.Destination.CANOPY:
				_halo = MINT
			WalkPreview.Destination.POND:
				_halo = Color("9ddfff")
			_:
				_halo = AMBER
	_glints.queue_redraw()


func _draw_walk() -> void:
	if _walk_path.is_empty():
		return
	var end := _walk_path[-1]
	var radius := 16.0 + 1.4 * sin(_time * 3.6)
	_glints.draw_set_transform(end, 0, Vector2(1.0, 0.68))
	_glints.draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(_halo, 0.26), 5.5, true)
	_glints.draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(_halo, 0.95), 1.7, true)
	_glints.draw_set_transform(Vector2.ZERO)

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
			_glints.draw_circle(at, 2.65, Color("542c16c0"), true, -1, true)
			_glints.draw_circle(at, 1.85, AMBER, true, -1, true)
			dot += 8.0
			side = -side
		while glint < length:
			var at := end + back * glint
			_glints.draw_circle(at, 5.2, Color(AMBER, 0.34), true, -1, true)
			_glints.draw_line(at, at + back * minf(5.0, length - glint), AMBER, 2.6, true)
			_glints.draw_circle(at, 2.15, Color("fff8cd"), true, -1, true)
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
	_sparks.append(spark)
	_glints.queue_redraw()


func _draw_sparks() -> void:
	for spark in _sparks:
		var phase := (_time - spark.started) / MOMENT_SECONDS
		for i in 7:
			var t := clampf(phase * 1.55 - i * 0.085, 0.0, 1.0)
			if t <= 0 or t >= 1:
				continue
			var arc := sin(PI * t)
			var at := spark.root.lerp(spark.target, t) + Vector2(12 * cos(i * 2.4), -29 - i) * arc
			var ink := Color(spark.color, arc * 0.9)
			_glints.draw_circle(at, 5.0, Color(ink, arc * 0.18), true, -1, true)
			var tip := Vector2.UP * (2 + 2 * arc)
			_glints.draw_line(at - tip, at + tip, ink, 1.5, true)
			tip = tip.orthogonal() * 0.72
			_glints.draw_line(at - tip, at + tip, ink, 1.5, true)
			_glints.draw_circle(at, 1.35, Color(Color.WHITE, arc), true, -1, true)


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


func present(time: float, fraction: float, point: Vector2, on_moss: bool, relay_root: Vector2, targets: PackedVector2Array) -> void:
	_fraction = fraction
	_relay_root = relay_root
	_targets = targets
	_time = time
	if not _walk_path.is_empty():
		_glints.queue_redraw()
	# Backdated weave trails can arrive after a recent player planting.
	for i in range(_trails.size() - 1, -1, -1):
		if time - _trails[i].started >= TRAIL_SECONDS:
			_trails.remove_at(i)
	if not _sparks.is_empty():
		while not _sparks.is_empty() and time - _sparks[0].started >= MOMENT_SECONDS:
			_sparks.pop_front()
		_glints.queue_redraw()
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


# Potential keeps the path legible. A moving glint requires actual transfer.
static func pulse_strength(state: Vector2) -> float:
	return minf(1.0, 6.0 * absf(state.y))


func _links(points: PackedVector2Array, old: PackedVector2Array, current: PackedVector2Array,
		relay: bool) -> void:
	var ink := Color("93f4ce") if relay else Color("fff3b0")
	for i in current.size():
		var state := old[i].lerp(current[i], _fraction)
		var a := points[2*i]
		var b := points[2*i + 1]
		var power := pulse_strength(state)
		var weight := state.x * 0.55 + power * 0.30
		var width := 1.25 if relay else 1.0
		draw_line(a, b, Color(0.08, 0.20, 0.17, 0.16 + 0.22 * weight), width + 1.8, true)
		draw_line(a, b, Color(ink, 0.15 + weight), width + 0.3 * weight, true)
		if power > 0.001:
			var t := fposmod(_time * 0.52 + 0.095 * i, 1.0)
			var at := a.lerp(b, t if state.y > 0 else 1.0 - t)
			var fade := power * sin(t * PI)
			var dash := a.direction_to(b) * (2.0 + 5.0 * power)
			draw_line(at - dash, at + dash, Color(ink, 0.66 * fade), 2.25, true)
			draw_circle(at, 3.0 + 4.0 * power, Color(ink, 0.35 * fade), true, -1, true)
			draw_circle(at, 0.9 + 1.6 * power, Color(0.99, 1, 0.87, fade), true, -1, true)
		if not _point.is_finite():
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(_point, a, b)
		var glow := (1.0 - smoothstep(3, 30, _point.distance_to(nearest))) * (0.25 + weight)
		if glow > 0:
			var length := a.distance_to(b)
			var center := a.distance_to(nearest)
			var start := a.lerp(b, maxf(0, center - 18) / length)
			var end := a.lerp(b, minf(length, center + 18) / length)
			draw_line(start, end, Color(ink, 0.21 * glow), 5, true)
			draw_line(start, end, Color(1, 1, 0.88, glow), 1.8, true)


func _draw() -> void:
	if _relay_root.is_finite():
		_draw_relay_preview()
	_links(roots, _old_roots, root_signals, true)
	_links(threads, _old_threads, thread_signals, false)
	for spark in _sparks:
		var t := (_time - spark.started) / MOMENT_SECONDS
		var radius := 9.0 + 53.0 * (1.0 - pow(1.0 - t, 2))
		draw_set_transform(spark.root, 0, Vector2(1.0, 0.57))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 56, Color(spark.color, 0.7 * (1 - t)), 2.2, true)
		draw_arc(Vector2.ZERO, radius * 0.76, 0, TAU, 56, Color(spark.color, 0.38 * (1 - t)), 1.3, true)
		draw_set_transform(Vector2.ZERO)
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
