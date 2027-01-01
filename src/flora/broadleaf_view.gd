class_name BroadleafView
extends Node2D

const CLIMBERS := preload("res://art/flora/climbers.png")
const CROWN := preload("res://art/flora/crown.png")
const TRUNK := preload("res://art/flora/trunk.png")
const ROOTS := preload("res://art/flora/roots.png")
const VINE := preload("res://art/flora/vine.png")
const HOLLOW := preload("res://art/flora/hollow.png")
const EYES := preload("res://art/flora/eyes.png")
const BUD := preload("res://art/flora/crystal.png")
const SAPLING := preload("res://art/materials/sapling.png")
const FORK_GROWTH := BroadleafContext.FORK_GROWTH
const CROWN_RECT := Rect2(-81, -119, 158, 124)

var vine_steps := 0
var _climber := -1
var _prior_age := 0.0
var _age := 0.0
var _shown_age := 0.0
var _variation := 0
var mature := false
var awake := false
var offering := false
var aimed := false
var _time := 0.0
var _awakened := -INF
var _pulse := 0.0
var facing := Vector2.ZERO
var _id: String
var _phase: float
var _pose: Dictionary
var _size: float
var _fork: Vector2
var _crown: Transform2D
var _bough: Transform2D
var _sway: float
var _blink: bool
var _previous: float
var _growth: float
var _shown: float


func sync(plant: GardenModel.Plant, snap: bool) -> void:
	if plant.awake and not awake and not _id.is_empty():
		_awakened = _time
	awake = plant.awake
	_variation = plant.variation_seed
	vine_steps = plant.vine_steps
	_climber = Botany.SPECIES[Botany.VINES].find(plant.vine_kind)
	_prior_age = plant.vine_light if snap else _age
	_age = plant.vine_light
	_id = plant.id
	mature = plant.lifecycle.is_mature()
	_previous = _growth
	_growth = float(plant.lifecycle.growth_steps) / PlantLifecycle.MATURITY_STEPS
	if snap:
		_previous = _growth


## Only convert the detached posture to artwork transforms. (0, 0) is always the root.
func apply_posture(pose: Dictionary) -> void:
	_pose = pose
	facing = pose.facing
	_phase = pose.phase
	_fork = Vector2(pose.branch_lean, pose.crown_offset.y)
	_crown = Transform2D(Vector2(pose.crown_size.x, -0.105 * pose.branch_bias),
		Vector2(-0.16 * pose.branch_bias, pose.crown_size.y), pose.crown_offset)
	var span: float = pose.bough_span
	_bough = Transform2D(Vector2(span, 0), Vector2(0, span * 0.79), _fork + pose.bough_offset)


func projection() -> Dictionary:
	return {"id": _id, "anchor": _pose.anchor, "facing": facing, "distance": position.distance_to(_pose.anchor),
		"lean": _fork.x * _pose.scale_factor, "width": _crown.x.x * _pose.scale_factor,
		"height": _pose.scale_factor * _height() / 231.0, "flip_h": _pose.flip_h, "silhouette": CROWN}


func attachment(kind: String) -> Vector2:
	return Vector2(-37, -16) if kind == "broadleaf" else Vector2(20, -12)


func present(time: float, fraction: float) -> void:
	_time = time
	_pulse = 0.78 + 0.18 * sin(time * 2.6 + _phase)
	_shown = lerpf(_previous, _growth, fraction)
	_shown_age = lerpf(_prior_age, _age, fraction)
	_size = BroadleafContext.scale_at(_pose, _shown, _height())
	_sway = sin(time * 1.18 + _phase)
	_blink = fposmod(time + _phase, 9.7 + sin(_phase)) < 0.19
	queue_redraw()


func _height() -> float:
	return -(_crown * Vector2(0, CROWN_RECT.position.y)).y


func hit_at(point: Vector2) -> bool:
	if _shown < FORK_GROWTH:
		return Rect2(-12, -30, 24, 34).has_point(point)
	var local := point / _size
	var trunk := Geometry2D.get_closest_point_to_segment(local, Vector2.ZERO, _fork)
	return local.distance_to(trunk) < 17.0 or _in_crown(local, _crown) or (
		_bough.x.x > 0.28 and _in_crown(local, _bough))


func _in_crown(local: Vector2, pose: Transform2D) -> bool:
	var point := pose.affine_inverse() * local - Vector2(_sway, 0)
	return ((point + Vector2(0, 69)) / Vector2(55, 49)).length_squared() <= 1.0 or (
		((point + Vector2(0, 33)) / Vector2(75, 32)).length_squared() <= 1.0)


func _draw() -> void:
	var size := _size
	draw_set_transform(Vector2.ZERO, 0, Vector2(size * _pose.root_spread, size * 0.25))
	for radius in range(63, 31, -5):
		draw_circle(Vector2.ZERO, radius, Color("10252f1e"), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	if _shown < FORK_GROWTH:
		var height := 30 + 90 * _shown
		draw_texture_rect(SAPLING, Rect2(-height * 0.4, -height, height * 0.8, height), false)
		return
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * size)
	_draw_feeders()
	var joint := Vector2(0, -30 + 10 * _pose.low)
	draw_set_transform(Vector2.ZERO, 0, Vector2(size, size * -joint.y / 30.0))
	draw_texture_rect(ROOTS, Rect2(-50, -32, 90, 40), false)
	if awake:
		for side: int in [-1, 1]:
			var vein := PackedVector2Array([Vector2(0, -23), Vector2(side * 4, -13),
				Vector2(side * 13, -7), Vector2(side * 24, -4), Vector2(side * 32, 3)])
			_light(vein)
	var trunk := Transform2D(Vector2.RIGHT, (joint - _fork) / 82.0, joint)
	draw_set_transform_matrix(trunk.scaled(Vector2.ONE * size))
	draw_texture_rect(TRUNK, Rect2(-50, -103, 90, 104), false)
	if awake:
		_dress_trunk(trunk, size)
	# Keep the eyes round even where the trunk is squat.
	var center: Vector2 = trunk * Vector2(1.25, -23.75) + Vector2.DOWN * 7 * _pose.low
	draw_set_transform(center * size, _fork.x * 0.006, Vector2.ONE * size)
	var hollow := Rect2(-7.75, -13.25, 15.5, 26.5)
	draw_texture_rect(HOLLOW, hollow, false)
	if mature and not _blink:
		draw_texture_rect(EYES, hollow, false)
	draw_set_transform(_fork * size, 0, Vector2.ONE * size)
	for side: int in [-1, 1]:
		_draw_branch(side)
	if _bough.x.x > 0.28:
		var end := _bough.origin - _fork
		draw_line(Vector2(0, 14), end + Vector2.UP * 9, Color("493239"), 7, true)
		draw_line(Vector2(0, 14), end + Vector2.UP * 9, Color("916f56"), 4, true)
		_draw_crown(_bough, size)
	_draw_crown(_crown, size)


# Anchor moss at the left root flare. Paint each new length upwards, behind the hollow.
func _dress_trunk(trunk: Transform2D, size_factor: float) -> void:
	var moss := _variation % 3
	var rise := 0.17 + 0.83 * smoothstep(0.0, 0.86, _shown_age)
	var patch := Rect2(320 * moss, 448 + 448 * (1 - rise), 320, 448 * rise)
	var twist := sin(_variation % 97) * 0.09
	draw_set_transform(Vector2(-17, -21) * size_factor, twist, Vector2.ONE * size_factor)
	draw_texture_rect_region(CLIMBERS, Rect2(-22, 35 - 70 * rise, 44, 70 * rise), patch)
	if _climber < 0 or _shown_age <= 0.25:
		return
	var fraction := inverse_lerp(0.25, 1.0, _shown_age)
	var crop := Rect2(320 * _climber, 448 * (1 - fraction), 320, 448 * fraction)
	# The painted tangle follows the actual leaning trunk, including low shoreline poses.
	draw_set_transform_matrix(trunk.scaled(Vector2.ONE * size_factor))
	var height := 105 * fraction
	draw_texture_rect_region(CLIMBERS, Rect2(-36, 18 - height, 72, height), crop)

	if _shown_age > 0.77:
		draw_set_transform(_fork * size_factor, 0, Vector2.ONE * size_factor)
		_festoon(smoothstep(0.77, 1.0, _shown_age))


# The last length clings to one lower branch. Clip the path by age and keep
# a gap around the hanging crystal at the far end.
func _festoon(progress: float) -> void:
	var side := -1 if (_variation & 4) == 0 else 1
	var thread := PackedVector2Array()
	for i in 25:
		var t := minf(progress, i / 24.0)
		var x := side * (4.0 + 38.0 * t)
		var y := 11.0 * (1.0 - t) + 15 * sin(t * PI) + 2.8 * sin(t * TAU * 2 + _phase)
		thread.append(Vector2(x, y * (1 - 0.54 * _pose.low)))
		if t >= progress:
			break
	draw_polyline(thread, Color("383932"), 2.75, true)
	draw_polyline(thread, Color("83a064"), 1.15, true)
	for i in [4, 8, 11, 16, 20]:
		var size := smoothstep(i - 1, i + 1, progress * 24)
		if size < 0.08:
			continue
		var at := thread[i]
		var spread := Vector2(side * 3, 4.5 if i % 3 else -4.0) * size
		var leaf := PackedVector2Array([at, at + spread.orthogonal() * 0.32 + spread * 0.35,
			at + spread, at + spread * 0.45 - spread.orthogonal() * 0.42, at])
		draw_colored_polygon(leaf, Color("799b59"))
		draw_polyline(leaf, Color("3b3532"), 0.8, true)
		if i == 8 or i == 16:
			var kind: String = Botany.SPECIES[Botany.VINES][_climber]
			match kind:
				"porcelain_vine":
					for j in 3:
						draw_circle(at + Vector2(j * 2 - 2, 3 + j % 2) * size, 1.35 * size,
							[Color("88d6cf"), Color("d3a2dc"), Color("f3bdba")][j], true, -1, true)
				"nightshade":
					for j in 5:
						draw_circle(at + Vector2.from_angle(j * TAU / 5) * size * 1.6, size, Color("c095ea"))
					draw_circle(at, size, Color("ffd17a"))
					draw_circle(at + Vector2(3, 3) * size, 1.6 * size, Color("bc3752"))
				"honeysuckle":
					for j in [-1, 1]:
						draw_line(at, at + Vector2(j * 2, 5) * size, Color("f4c595"), 1.45 * size, true)


func _draw_crown(pose: Transform2D, size: float) -> void:
	draw_set_transform_matrix(pose.scaled(Vector2.ONE * size))
	var rect := CROWN_RECT
	rect.position.x += _sway
	if _pose.flip_h:
		rect.size.x = -rect.size.x
	draw_texture_rect(CROWN, rect, false)


func _draw_branch(side: int) -> void:
	var room: float = 1.0 + side * 0.20 * _pose.branch_bias
	var start := (_crown.x * (51 * side) + Vector2(0, -6)).lerp(Vector2(48 * side, -3), _pose.low)
	var length: float = _pose.vine_lengths.x if side < 0 else _pose.vine_lengths.y
	var swing := _sway * 2.2
	draw_texture_rect(VINE, Rect2(start.x - 9 + swing, start.y, 18, length), false)
	_bud(start + Vector2(swing + 1, length))
	var loop := PackedVector2Array()
	for i in 19:
		var t := i / 18.0
		var drop: float = 34 * room * (1.0 - 0.64 * _pose.low) * sin(t * PI)
		loop.append(_crown.x * ((15 + 30 * t) * side) + Vector2(0, -6 + drop + swing))
	draw_polyline(loop, Color("344535"), 3, true)
	draw_polyline(loop, Color("a4ba74"), 1, true)
	_bud(loop[9])


func _feeder(side: int) -> PackedVector2Array:
	var end := Vector2(side * 46 * _pose.root_spread + 8 * facing.x,
		14 - 7 * _pose.water_opening + side * _pose.root_skew)
	end.y += maxf(0, facing.y) * 9
	var start := Vector2(side * 10, -10)
	var bend := Vector2(side * 38 * _pose.root_spread, -27 + 8 * _pose.water_opening)
	var path := PackedVector2Array()
	for i in 17:
		path.append(start.bezier_interpolate(bend, end - Vector2(side * 13, 4), end, i / 16.0))
	return path


## Only used when offering dew. Include the foot of the trunk and both painted roots.
func root_hit(point: Vector2) -> bool:
	if (point / Vector2(34, 20)).length_squared() <= 1:
		return true
	if _shown < FORK_GROWTH or absf(point.x) > 100 or absf(point.y) > 54:
		return false
	for side: int in [-1, 1]:
		for sample in _feeder(side):
			if point.distance_squared_to(sample * _size) <= 12 * 12:
				return true
	return false


func _draw_feeders() -> void:
	for side: int in [-1, 1]:
		var path := _feeder(side)
		draw_polyline(path, Color("3b3035"), 7, true)
		draw_polyline(path, Color("926653"), 4.5, true)
		if awake:
			_light(path)
		elif offering and mature:
			if aimed:
				draw_polyline(path, Color(1, 0.84, 0.36, 0.38 * _pulse), 11, true)
			draw_polyline(path, Color(1, 0.91, 0.56, _pulse), 1.8, true)
			draw_arc(path[-1], 10 + _pulse * 2, -2.8, 2.4, 24, Color("ffe7a5"), 1.6, true)
		for i in [6, 9, 10]:
			draw_circle(path[i] + Vector2(-2, -2), 2.4, Color("668149"))
		_bud(path[-1], 0.68)


func _light(path: PackedVector2Array) -> void:
	var reached := clampf((_time - _awakened) / 0.7, 0, 1)
	var index := reached * (path.size() - 1)
	var lit := path.slice(0, 1 + int(index))
	if reached < 1:
		lit.append(lit[-1].lerp(path[lit.size()], index - int(index)))
	if lit.size() > 1:
		draw_polyline(lit, Color(0.17, 1, 0.75, _pulse * 0.32), 6, true)
		draw_polyline(lit, Color(0.78, 1, 0.85, _pulse), 1.8, true)
	if reached < 1:
		for radius in [16, 10, 6]:
			draw_circle(lit[-1], radius, Color("a2ffe73b"), true, -1, true)
		draw_circle(lit[-1], 3, Color("f4ffd6"), true, -1, true)


func _bud(center: Vector2, delay := 0.9) -> void:
	draw_texture_rect(BUD, Rect2(center - Vector2(5, 7), Vector2(10, 14)), false)
	var age := _time - _awakened - delay
	if not awake or age < 0:
		return
	var flash := 1.0 - smoothstep(0.0, 0.65, age)
	if flash > 0:
		draw_arc(center, 5 + 22 * (1 - flash), 0, TAU, 32, Color(0.87, 1, 0.8, flash), 1.7, true)
	for radius in [10, 7, 4]:
		draw_circle(center, radius * (1 + flash), Color(0.35, 1, 0.81, _pulse * 0.22 + 0.18 * flash), true, -1, true)
	draw_circle(center, 2.1 + flash * 1.5, Color("ebffd3"), true, -1, true)
