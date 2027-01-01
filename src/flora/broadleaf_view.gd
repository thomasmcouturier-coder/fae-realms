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

# One shared soft shadow replaces seven concentric antialiased discs.
static var _shadow := _root_shadow()


var vine_steps := 0
var _berries := false
var _climber := -1
var ivy_stalks: Dictionary[int, AtlasTexture] = {}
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


static func _root_shadow() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0, 0.5, 0.8, 1])
	texture.gradient.colors = PackedColorArray([
		Color("10252f94"), Color("10252f94"), Color("10252f56"), Color("10252f00")
	])
	return texture


func sync(plant: GardenModel.Plant, snap: bool) -> void:
	if plant.awake and not awake and not _id.is_empty():
		_awakened = _time
	awake = plant.awake
	_variation = plant.variation_seed
	vine_steps = plant.vine_steps
	_berries = plant.has_berries
	ivy_stalks.clear()
	for slot in plant.ivy_slots():
		ivy_stalks[slot] = BotanicalAtlas.tile(Botany.IVY if plant.is_variegated(slot) else "climbing_ivy")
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
	draw_texture_rect(_shadow, Rect2(-64, -64, 128, 128), false)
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


# Each section has its own feathered, leafy tip in the atlas. Unfurl the entire
# section around its lower stem. The source rectangles never change with age.
func _unfurl(cell: Vector2i, box: Rect2, age: float) -> void:
	for stage in Botany.VINE_STAGES:
		var progress := smoothstep(0.0, 1.0, age * Botany.VINE_STAGES - stage)
		if progress <= 0:
			break
		var source := Rect2(cell.x * 320, cell.y * 448 + stage * 896, 320, 448)
		var pivot := Vector2(0.5, 0.91 - stage * 0.20)
		var size := box.size * Vector2(0.60 + 0.40 * progress, 0.24 + 0.76 * progress)
		var spread := Rect2(box.position + (box.size - size) * pivot, size)
		draw_texture_rect_region(CLIMBERS, spread, source, Color(Color.WHITE, progress))


func _dress_trunk(trunk: Transform2D, size_factor: float) -> void:
	var twist := sin(_variation % 97) * 0.09
	draw_set_transform(Vector2(-17, -21) * size_factor, twist, Vector2.ONE * size_factor)
	_unfurl(Vector2i(_variation % 3, 1), Rect2(-22, -35, 44, 70), 0.09 + 0.91 * _shown_age)
	if _climber < 0:
		return
	draw_set_transform_matrix(trunk.scaled(Vector2.ONE * size_factor))
	_unfurl(Vector2i(_climber, 0), Rect2(-36, -87, 72, 105), _shown_age)

	# Two independent sprays emerge from the same root. Never tint the whole vine.
	for slot in ivy_stalks:
		var side := -1 if slot == 0 else 1
		var marked := ivy_stalks[slot] == BotanicalAtlas.tile(Botany.IVY)
		var height := 37.0 + 40.0 * _shown_age
		var width := 52.0 if marked else 36.0
		draw_set_transform(Vector2(side * 5, 3) * size_factor, side * 0.26, Vector2.ONE * size_factor)
		var light := Color(1.42, 1.37, 1.22) if marked else Color.WHITE
		draw_texture_rect(ivy_stalks[slot], Rect2(-width / 2, -height * 0.91, width, height), false, light)
	draw_set_transform_matrix(trunk.scaled(Vector2.ONE * size_factor))
	if _berries:
		var spray := BotanicalAtlas.tile(Botany.BERRY)
		draw_texture_rect(spray, Rect2(-32, -63, 39, 39), false)
		draw_texture_rect(spray, Rect2(-5, -85, -42, 42), false)

	# The spare atlas cell holds two hanging lengths per climber. Reveal a
	# single strip along the lower branch, leaving the far crystal clear.
	if _shown_age > 0.77:
		var side := -1 if (_variation & 4) == 0 else 1
		var unfurl := smoothstep(0.77, 1.0, _shown_age)
		var strip := Rect2(960 + 160 * ((_variation >> 1) & 1), 448 + 112 * _climber, 160, 112)
		var stretch := Vector2(side / 3.5, (1.0 - 0.54 * _pose.low) / 3.0)
		draw_set_transform(_fork * size_factor, 0, stretch * size_factor)
		draw_texture_rect_region(CLIMBERS, Rect2(5, -16, 160 * unfurl, 112 * unfurl), strip)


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
