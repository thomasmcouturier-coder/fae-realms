extends Node2D
## A pocket storm: a lopsided bag of mist, tied with three silk tails, with six eyes
## floating inside and droplets for toes. It squeezes out of the cocoon, stretches
## like a cat, and then pads around the garden drizzling on flowers.
## It takes after the three lanternwings that spun the cocoon: their wing patterns
## shape its lumps and speckle its mist, and each gives it a tail and a pair of eyes.

const WingPattern := preload("res://wing_pattern.gd")
## Seconds spent squeezing out and floating down.
const HATCH_TIME: float = 5.0
const STRETCH_TIME: float = 4.0
const DRIZZLE_TIME: float = 4.0
## Seconds that a drizzled flower stays wet.
const WET_TIME: float = 45.0
const SPEED: float = 24.0
const OUTLINE_STEPS: int = 40
const SPECKLES: int = 260
## Where each parent's speckles gather: the rump, the middle and the head.
const PATCHES: Array[Vector2] = [Vector2(-13, -4), Vector2(-1, 0), Vector2(11, -1)]
## Where the eyes float inside the mist, and how large each one is.
const EYES: Array[Vector3] = [
	Vector3(13, -4, 4.6), Vector3(3, -7, 3.6), Vector3(17, 4, 2.6),
	Vector3(-6, -1, 2.4), Vector3(7, 3, 2.0), Vector3(-14, -6, 1.7),
]

## The wing numbers of the three lanternwings it came from.
var parents: Array = []
var age: float = 100.0
## How high above the ground it hatched.
var fall_height: float = 0.0
var facing: float = 1.0
var _walking: bool = false
var _stretch_left: float = 0.0
var _drizzle_left: float = 0.0
var _rest_left: float = 0.0
var _flower: SacredPlant
var _visited: Array = []
var _colors: Array[Color] = []
var _wings: Array[Texture2D] = []
var _dots: Array[PackedVector2Array] = []
## How far out the outline sits at each step around the body.
var _lumps := PackedFloat32Array()
var _eyes: Array[Vector3] = []
var _build := Vector2.ONE
var _legs: float = 1.0


func _ready() -> void:
	var profiles: Array[PackedFloat32Array] = []
	for wings: Array in parents:
		_colors.append(WingPattern.color(wings))
		_wings.append(WingPattern.texture(wings))
		var dots := WingPattern.points(wings, SPECKLES)
		_dots.append(dots)
		profiles.append(_profile(dots))
	_lumps.resize(OUTLINE_STEPS)
	for step in range(OUTLINE_STEPS):
		var angle := TAU * step / OUTLINE_STEPS
		var total := 0.0
		var sum := 0.0
		for index in range(3):
			# The first parent shapes the rump, the second the head, the third the belly.
			var weight := 0.02 + pow(maxf(0.0, cos(angle - [PI * 1.2, PI * 1.85, PI * 0.5][index])), 4.0)
			sum += profiles[index][step] * weight
			total += weight
		_lumps[step] = 0.66 + 0.66 * sum / total
	# Long or round, tall or squat, leggy or low: chaos in small differences.
	_build = Vector2(1.0 + 0.24 * sin(parents[0][0] * 11.0 + parents[1][3] * 5.0), 1.0 + 0.28 * sin(parents[1][2] * 9.0 + parents[2][1] * 7.0))
	_legs = 1.0 + 0.6 * sin(parents[2][3] * 8.0 + parents[0][1] * 6.0)
	for index in range(EYES.size()):
		var gene: Vector2 = _dots[index % 3][7 + index * 11]
		var eye := EYES[index]
		_eyes.append(Vector3(eye.x + gene.x * 4.0, eye.y + gene.y * 3.0, eye.z * (1.0 + 0.3 * gene.x * gene.y)))


## How far a wing reaches in each direction, from 0 for its nearest edge to 1 for its farthest.
func _profile(dots: PackedVector2Array) -> PackedFloat32Array:
	var reach := PackedFloat32Array()
	reach.resize(OUTLINE_STEPS)
	for dot in dots:
		var step := int(fposmod(dot.angle(), TAU) / TAU * OUTLINE_STEPS) % OUTLINE_STEPS
		reach[step] = maxf(reach[step], dot.length())
	var smooth := PackedFloat32Array()
	var low := INF
	var high := -INF
	for step in range(OUTLINE_STEPS):
		var sum := 0.0
		for offset in range(-1, 2):
			sum += reach[posmod(step + offset, OUTLINE_STEPS)]
		smooth.append(sum / 3.0)
		low = minf(low, smooth[step])
		high = maxf(high, smooth[step])
	for step in range(OUTLINE_STEPS):
		smooth[step] = inverse_lerp(low, high, smooth[step]) if high > low else 0.5
	return smooth


func hatch(height: float) -> void:
	age = 0.0
	fall_height = height
	# It stretches as soon as it lands.
	_stretch_left = STRETCH_TIME


func stretch() -> void:
	if age >= HATCH_TIME and _stretch_left <= 0.0:
		_stretch_left = STRETCH_TIME


func is_stretching() -> bool:
	return age >= HATCH_TIME and _stretch_left > 0.0


## Pads to a flower, rains on it, and every few flowers stretches. `flowers` are the
## grown ones; with none to visit it keeps near `home`.
func roam(flowers: Array, home: Vector2, delta: float, is_water: Callable) -> void:
	age += delta
	_walking = false
	queue_redraw()
	if age < HATCH_TIME:
		return
	if _stretch_left > 0.0:
		_stretch_left -= delta
		return
	if _drizzle_left > 0.0:
		_drizzle_left -= delta
		if _drizzle_left <= 0.0:
			_rest_left = 2.0
			if _visited.size() % 3 == 0:
				stretch()
		return
	if _rest_left > 0.0:
		_rest_left -= delta
		return
	if not is_instance_valid(_flower) or _flower.is_queued_for_deletion():
		_flower = _driest(flowers)
	var goal := home if _flower == null else _flower.global_position + Vector2(-26.0 * facing, 6)
	if global_position.distance_to(goal) <= 3.0:
		if _flower != null:
			_drizzle(_flower)
		return
	var next := global_position.move_toward(goal, SPEED * delta)
	if is_water.call(next):
		_visited.append(_flower)
		_flower = null
		_rest_left = 1.0
		return
	if absf(goal.x - global_position.x) > 4.0:
		facing = signf(goal.x - global_position.x)
	global_position = next
	_walking = true


func _drizzle(flower: SacredPlant) -> void:
	_visited.append(flower)
	flower.drizzled_left = WET_TIME
	_drizzle_left = DRIZZLE_TIME
	_flower = null


func _driest(flowers: Array) -> SacredPlant:
	var candidates := flowers.filter(func(flower: SacredPlant) -> bool: return not flower in _visited)
	if candidates.is_empty():
		_visited.clear()
		candidates = flowers.duplicate()
	var best: SacredPlant = null
	for flower: SacredPlant in candidates:
		if best == null or flower.moisture() < best.moisture() or (flower.moisture() == best.moisture() and global_position.distance_squared_to(flower.global_position) < global_position.distance_squared_to(best.global_position)):
			best = flower
	return best


func _draw() -> void:
	var emerging := clampf(age / HATCH_TIME, 0.0, 1.0)
	var bow := 0.0
	var arch := 0.0
	if is_stretching():
		# First the long front stretch with the rump in the air, then the high arched back.
		var done := 1.0 - _stretch_left / STRETCH_TIME
		bow = smoothstep(0.05, 0.25, done) * (1.0 - smoothstep(0.5, 0.62, done))
		arch = smoothstep(0.6, 0.72, done) * (1.0 - smoothstep(0.86, 0.98, done))
	# While squeezing out it is thin and long, then it puffs back into shape.
	var squeeze := 1.0 - smoothstep(0.55, 0.9, emerging)
	var size := Vector2(1.0 - 0.65 * squeeze, 1.0 + 1.1 * squeeze) * smoothstep(0.0, 0.35, emerging)
	if age >= HATCH_TIME:
		size *= Vector2(1.0 + 0.03 * sin(age * 2.0), 1.0 - 0.03 * sin(age * 2.0))
	var lift := fall_height * (1.0 - smoothstep(0.3, 1.0, emerging))
	var blend := (_colors[0] + _colors[1] + _colors[2]) / 3.0
	var tint := Color(blend, 1.0).lerp(Color(0.74, 0.8, 0.95), 0.5)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 26.0 * (1.0 + 0.3 * bow - 0.2 * arch), Color(0.05, 0.1, 0.12, 0.25 * emerging))
	draw_set_transform(Vector2(0, -lift), 0.0, Vector2(facing, 1.0))

	_draw_tails(tint, bow, arch, size)
	_draw_paws(tint, bow, arch, emerging)

	var outline := PackedVector2Array()
	for step in range(OUTLINE_STEPS):
		var angle := TAU * step / OUTLINE_STEPS
		var raw := Vector2(cos(angle) * 26.0, sin(angle) * (17.0 if sin(angle) < 0.0 else 12.0)) * _lumps[step]
		if _walking:
			raw.y += sin(age * 8.0 + angle * 2.0)
		outline.append(_shape(raw, bow, arch, size))
	draw_colored_polygon(outline, Color(tint, 0.62))
	_draw_speckles(bow, arch, size, emerging)
	outline.append(outline[0])
	draw_polyline(outline, Color(tint.lightened(0.45), 0.85), 1.5, true)

	_draw_face(bow, arch, size, emerging)
	if _drizzle_left > 0.0:
		for index in range(9):
			var fall := fposmod(age * 1.3 + index * 0.37, 1.0)
			var drop := Vector2(14.0 + (index % 5) * 6.0, -14.0 + fall * 22.0)
			draw_line(drop, drop + Vector2(0, 4), Color(0.75, 0.9, 1.0, 1.0 - fall * 0.7), 1.6, true)
	draw_set_transform(Vector2.ZERO)


## Each parent's wing dots drift in its own patch of the mist.
func _draw_speckles(bow: float, arch: float, size: Vector2, emerging: float) -> void:
	for index in range(3):
		var color := Color(_colors[index].lightened(0.15), 0.8 * emerging)
		var drift := Vector2(sin(age * 0.5 + index * 2.0), cos(age * 0.4 + index)) * 1.5
		for dot in _dots[index]:
			var spot := _shape(PATCHES[index] + dot * Vector2(14, 11) + drift, bow, arch, size)
			draw_rect(Rect2(spot - Vector2(0.6, 0.6), Vector2(1.2, 1.2)), color)


## Bends a point of the resting body into the stretch poses. x points forward.
func _shape(raw: Vector2, bow: float, arch: float, size: Vector2) -> Vector2:
	var along := raw.x / 26.0
	var spot := Vector2(raw.x * (1.0 + 0.3 * bow - 0.28 * arch), raw.y) * _build
	spot.y += bow * (14.0 * along - 2.0)
	spot.y -= arch * 20.0 * (1.0 - along * along)
	return Vector2(0, -8.0 - 12.0 * _legs) + spot * size


func _draw_paws(tint: Color, bow: float, arch: float, emerging: float) -> void:
	if emerging < 0.6:
		return
	var paw := Color(tint.lightened(0.2), 0.95)
	for index in range(4):
		var front := index >= 2
		var x := (9.0 + (index - 2) * 8.0) if front else (-15.0 + index * 8.0)
		var step := maxf(0.0, sin(age * 8.0 + index * 1.7)) * 3.0 if _walking else 0.0
		var reach := 17.0 * bow if front else 0.0
		var foot := Vector2(x * _build.x + reach - (6.0 * arch if front else -6.0 * arch), -2.0 - step)
		var hip := _shape(Vector2(x, 6), bow, arch, Vector2.ONE)
		draw_line(hip, foot, Color(tint, 0.7), 3.5, true)
		draw_circle(foot, 3.4, paw)
		for toe in [-2.2, 0.0, 2.2]:
			draw_circle(foot + Vector2(toe + 1.0, 2.0), 1.1, paw)


## Three silk threads tie the knot on top. They swish like a cat's tail.
func _draw_tails(tint: Color, bow: float, arch: float, size: Vector2) -> void:
	var knot := _shape(Vector2(-17, -12), bow, arch, size)
	for index in range(3):
		var points := PackedVector2Array([knot])
		var swish := sin(age * (1.4 + index * 0.3) + index * 2.0) * 5.0
		for part in range(1, 7):
			var far := part / 6.0
			points.append(knot + Vector2(-14.0 * far - index * 13.0 * far + swish * far * far, -24.0 * far - 6.0 * bow * far + 12.0 * far * far * index) * size.x)
		draw_polyline(points, Color(0.93, 0.92, 1.0, 0.9), 1.6, true)
		# A small pair of that parent's wings, still fluttering.
		var spread := (15.0 + 5.0 * sin(age * 6.0 + index * 2.0)) * size.x
		for side in [-1.0, 1.0]:
			draw_texture_rect(_wings[index], Rect2(points[-1] - Vector2(0, 12) * size.x, Vector2(side * spread, 22.0 * size.x)), false)
		draw_circle(points[-1], 1.6, Color(tint.lightened(0.5), 0.9))
	draw_circle(knot, 3.4, Color(0.93, 0.92, 1.0))


func _draw_face(bow: float, arch: float, size: Vector2, emerging: float) -> void:
	var content := is_stretching() and (bow > 0.5 or arch > 0.5)
	for index in range(_eyes.size()):
		var eye := _eyes[index]
		# Eyes peep out one after another while it is still coming out.
		if emerging < 0.08 + index * 0.09:
			continue
		var bob := Vector2(0, sin(age * (1.1 + index * 0.2) + index * 2.0) * 1.2)
		var spot := _shape(Vector2(eye.x, eye.y), bow, arch, size) + bob
		var radius := eye.z
		var depth := 1.0 - index * 0.07
		var blinking := fposmod(age + index * 0.83, 3.1 + index * 0.4) < 0.16
		if content or blinking:
			draw_arc(spot, radius * 0.9, 0.2, PI - 0.2, 8, Color(0.12, 0.1, 0.2, depth), 1.4, true)
			continue
		draw_circle(spot, radius, Color(Color(1.0, 0.92, 0.66).lerp(_colors[index % 3], 0.3), depth))
		draw_circle(spot + Vector2(radius * 0.2, radius * 0.1), radius * 0.62, Color(0.1, 0.08, 0.18, depth))
		draw_circle(spot + Vector2(-radius * 0.05, -radius * 0.3), radius * 0.22, Color(1, 1, 1, depth))
	# A tiny mouth, which opens wide for the yawn at the start of a stretch.
	var mouth := _shape(Vector2(20, 9), bow, arch, size)
	if bow > 0.6:
		draw_circle(mouth, 4.0 * bow, Color(0.2, 0.12, 0.24))
		draw_circle(mouth + Vector2(0, 1.8), 2.0 * bow, Color(0.95, 0.6, 0.66))
	elif emerging > 0.5:
		draw_arc(mouth + Vector2(-2, -1), 2.0, 0.1, PI - 0.1, 6, Color(0.2, 0.12, 0.24), 1.2, true)
		draw_arc(mouth + Vector2(2, -1), 2.0, 0.1, PI - 0.1, 6, Color(0.2, 0.12, 0.24), 1.2, true)
