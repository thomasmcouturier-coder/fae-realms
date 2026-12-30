extends Node2D
## A very small rain cloud that hatched from a cocoon. It floats from flower to
## flower, rains on them, and now and then stretches like a cat.
## It takes after the three lanternwings that spun the cocoon: their wing patterns
## shape its puffs, their colours tint it, and each leaves it one trailing wisp.
## Its position is the spot on the ground below it.

const WingPattern := preload("res://creatures/wing_pattern.gd")
## Seconds spent squeezing out and floating down.
const HATCH_TIME: float = 5.0
const STRETCH_TIME: float = 5.0
const DRIZZLE_TIME: float = 7.0
## Seconds that a drizzled flower stays wet.
const WET_TIME: float = 45.0
const SPEED: float = 12.0
## Seconds it dawdles after a shower before it looks for another flower.
const DAWDLE_TIME := Vector2(15.0, 35.0)
## How far from its dawdling place it drifts.
const DAWDLE_REACH: float = 70.0
const SUN_REST := Vector2(8.0, 14.0)
const SUN_BREAK := Vector2(45.0, 75.0)
## Seconds after which a sunbeam trip is given up, arrived or not.
const SUN_TRIP_LIMIT: float = 90.0
## Seconds between two small lightning bolts.
const ZAP_TIME := Vector2(20.0, 45.0)
const BOLT_TIME: float = 0.6
## How high above the ground it floats.
const FLOAT_HEIGHT: float = 62.0
## Where the puffs sit and how large they are before the parents change them.
const PUFFS: Array[Vector3] = [
	Vector3(-24, 2, 10), Vector3(-13, -7, 13), Vector3(3, -12, 16),
	Vector3(18, -5, 13), Vector3(27, 3, 9), Vector3(-9, 3, 12), Vector3(10, 4, 13),
]

static var _soft: GradientTexture2D

## The wing numbers of the three lanternwings it came from.
var parents: Array = []
var age: float = 100.0
## How high above the ground it hatched.
var fall_height: float = 0.0
## How much sun falls on the cloud, set by whoever knows where the sunrays are.
var sunlight: float = 0.0
## How visible its rainbow is; it follows `sunlight` slowly.
var _rainbow: float = 0.0
var _stretch_left: float = 0.0
var _drizzle_left: float = 0.0
var _flower: SacredPlant
var _flower_bend: float = 0.0
var _sun_goal := Vector2.INF
var _sun_rest: float = 0.0
var _sun_wait: float = 0.0
var _sun_trip: float = 0.0
var _showers: int = 0
var _dawdle_left: float = 0.0
var _wander_to: Vector2
var _wander_left: float = 0.0
var _velocity := Vector2.ZERO
var _zap_wait: float = 0.0
var _bolt: PackedVector2Array = PackedVector2Array()
var _bolt_left: float = 0.0
var _whim := RandomNumberGenerator.new()
var _puffs: Array[Vector3] = []
var _colors: Array[Color] = []
var _wings: Array[Texture2D] = []


func _ready() -> void:
	_whim.randomize()
	_zap_wait = _whim.randf_range(ZAP_TIME.x, ZAP_TIME.y)
	if _soft == null:
		_soft = _soft_texture()
	for wings: Array in parents:
		_colors.append(WingPattern.color(wings))
		_wings.append(WingPattern.texture(wings))
	for index in range(PUFFS.size()):
		var puff := PUFFS[index]
		var wing: Array = parents[index % 3]
		var swell := 1.0 + 0.22 * sin(wing[index % 4] * 7.0 + index)
		_puffs.append(Vector3(puff.x + 3.0 * sin(wing[(index + 1) % 4] * 5.0), puff.y, puff.z * swell))


static func _soft_texture() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.65), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture


func hatch(height: float) -> void:
	age = 0.0
	fall_height = height
	# It stretches as soon as it has floated down.
	_stretch_left = STRETCH_TIME


func stretch() -> void:
	if age >= HATCH_TIME and _stretch_left <= 0.0:
		_stretch_left = STRETCH_TIME


func is_stretching() -> bool:
	return age >= HATCH_TIME and _stretch_left > 0.0


## Visits dry flowers and sunbeams; with neither due a visit it dawdles near `home`.
func roam(flowers: Array, home: Vector2, delta: float, sun_spots: Array[Vector2] = []) -> void:
	age += delta
	queue_redraw()
	var raining := age >= HATCH_TIME and _stretch_left <= 0.0
	_rainbow = move_toward(_rainbow, sunlight if raining else 0.0, delta * 0.5)
	_bolt_left = maxf(0.0, _bolt_left - delta)
	if raining:
		_zap_wait -= delta
		_sun_wait -= delta
	if age < HATCH_TIME:
		return
	if _stretch_left > 0.0:
		_stretch_left -= delta
		return
	if _drizzle_left > 0.0:
		_drizzle_left -= delta
		_drift(global_position, delta)
		if _drizzle_left <= 0.0:
			_dawdle_left = _whim.randf_range(DAWDLE_TIME.x, DAWDLE_TIME.y)
			_wander_left = 0.0
			if _showers % 3 == 0:
				stretch()
		return
	if _dawdle_left > 0.0:
		_dawdle_left -= delta
		_wander(global_position, delta)
		return
	if not is_instance_valid(_flower) or _flower.is_queued_for_deletion() or _flower.drizzled_left > 0.0:
		_flower = null
		if _visit_sun(sun_spots, delta):
			return
		_flower = _choose_flower(flowers)
		_flower_bend = _whim.randf_range(-1.0, 1.0)
	if _flower == null:
		_wander(home, delta)
		return
	var goal := _flower.global_position + Vector2(0, 1)
	if global_position.distance_to(goal) > 6.0:
		var offset := goal - global_position
		var bend := offset.normalized().orthogonal() * minf(offset.length() * 0.55, 75.0) * _flower_bend
		_drift(goal + bend, delta)
	else:
		_drizzle(_flower)


func _visit_sun(spots: Array[Vector2], delta: float) -> bool:
	if spots.is_empty():
		_sun_goal = Vector2.INF
		_sun_rest = 0.0
		return false
	if _sun_wait > 0.0:
		return false
	if not _sun_goal in spots:
		_sun_goal = spots[_whim.randi_range(0, spots.size() - 1)]
		_sun_rest = _whim.randf_range(SUN_REST.x, SUN_REST.y)
		_sun_trip = 0.0
	var ground := _sun_goal + Vector2(0, FLOAT_HEIGHT)
	_drift(ground, delta)
	_sun_trip += delta
	if global_position.distance_to(ground) <= 5.0:
		_sun_rest -= delta
	# A beam it can't quite settle in doesn't keep it forever.
	if _sun_rest <= 0.0 or _sun_trip > SUN_TRIP_LIMIT:
		_sun_trip = 0.0
		_sun_goal = Vector2.INF
		_sun_wait = _whim.randf_range(SUN_BREAK.x, SUN_BREAK.y)
	return true


## Ambles between slowly chosen spots near `center`.
func _wander(center: Vector2, delta: float) -> void:
	_wander_left -= delta
	if _wander_left <= 0.0 or _wander_to.distance_to(center) > DAWDLE_REACH * 1.5:
		_wander_left = _whim.randf_range(6.0, 12.0)
		_wander_to = center + Vector2.from_angle(_whim.randf() * TAU) * _whim.randf_range(0.0, DAWDLE_REACH) * Vector2(1.0, 0.6)
	_drift(_wander_to, delta, 0.5)


## Eases towards `goal` with a lazy sideways sway, slowing as it arrives.
func _drift(goal: Vector2, delta: float, laziness: float = 1.0) -> void:
	var to_goal := goal - global_position
	var desired := Vector2.ZERO
	if to_goal.length() > 2.0:
		var pace := SPEED * laziness * clampf(to_goal.length() / 40.0, 0.15, 1.0)
		var sway := to_goal.normalized().orthogonal() * sin(age * 0.45 + hash(parents) % 7) * 0.4
		desired = (to_goal.normalized() + sway) * pace
	_velocity = _velocity.lerp(desired, 1.0 - exp(-delta * 0.8))
	global_position += _velocity * delta


## Picks a dry flower on a whim; nearer ones are more tempting.
func _choose_flower(flowers: Array) -> SacredPlant:
	var dry: Array[SacredPlant] = []
	var weights := PackedFloat32Array()
	for flower: SacredPlant in flowers:
		if flower.is_queued_for_deletion() or flower.drizzled_left > 0.0:
			continue
		dry.append(flower)
		weights.append(1.0 / (1.0 + global_position.distance_to(flower.global_position) / 100.0) * (1.5 - flower.moisture()))
	if dry.is_empty():
		return null
	return dry[_whim.rand_weighted(weights)]


func zap_ready() -> bool:
	return age >= HATCH_TIME and _stretch_left <= 0.0 and _zap_wait <= 0.0


## Sends a thin bolt down to a global spot.
func zap(spot: Vector2) -> void:
	_zap_wait = _whim.randf_range(ZAP_TIME.x, ZAP_TIME.y)
	_bolt_left = BOLT_TIME
	var from := Vector2(0, -FLOAT_HEIGHT + 12.0)
	var to := to_local(spot)
	_bolt = PackedVector2Array([from])
	for step in range(1, 6):
		var along := step / 6.0
		_bolt.append(from.lerp(to, along) + (to - from).normalized().orthogonal() * _whim.randf_range(-6.0, 6.0))
	_bolt.append(to)


## Nothing to strike right now; it tries again a little later.
func no_target() -> void:
	_zap_wait = 4.0


func _drizzle(flower: SacredPlant) -> void:
	_showers += 1
	flower.drizzled_left = WET_TIME
	_drizzle_left = DRIZZLE_TIME
	_flower = null


## A few spots across the floating cloud, in global coordinates.
func cloud_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var center := body_position()
	for x in [-24.0, -12.0, 0.0, 12.0, 24.0]:
		spots.append(center + Vector2(x, 0))
	return spots


func body_position() -> Vector2:
	var emerging := clampf(age / HATCH_TIME, 0.0, 1.0)
	var height := lerpf(fall_height, FLOAT_HEIGHT, smoothstep(0.3, 1.0, emerging)) + sin(age * 0.8) * 2.5
	return to_global(Vector2(0, -height))


func _draw() -> void:
	_draw_bolt()
	var emerging := clampf(age / HATCH_TIME, 0.0, 1.0)
	var stretched := 0.0
	var arched := 0.0
	if is_stretching():
		# First a long slow stretch, then a high arched back.
		var done := 1.0 - _stretch_left / STRETCH_TIME
		stretched = smoothstep(0.05, 0.3, done) * (1.0 - smoothstep(0.45, 0.6, done))
		arched = smoothstep(0.55, 0.72, done) * (1.0 - smoothstep(0.82, 1.0, done))
	var grown := smoothstep(0.0, 0.7, emerging)
	var breath := 1.0 + 0.025 * sin(age * 1.3)
	var size := Vector2(1.0 + 0.35 * stretched - 0.15 * arched, 1.0 - 0.2 * stretched + 0.1 * arched) * grown * breath
	var center := to_local(body_position())
	var tint := Color((_colors[0] + _colors[1] + _colors[2]) / 3.0, 1.0)
	var mist := Color(0.9, 0.93, 0.97).lerp(tint, 0.14)
	var shade := Color(0.56, 0.64, 0.79).lerp(tint, 0.2)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
	_blob(Vector2.ZERO, 34.0 * size.x, Color(0.03, 0.08, 0.1, 0.4 * emerging))
	draw_set_transform(Vector2.ZERO)

	_draw_rainbow(center)
	_draw_wisps(center, size, emerging)
	for index in range(_puffs.size()):
		_blob(_puff_spot(index, center, size, arched), _puffs[index].z * 1.75 * size.x, Color(mist, 0.45 * emerging))
	for index in range(_puffs.size()):
		draw_circle(_puff_spot(index, center, size, arched) + Vector2(0, 2), _puffs[index].z * grown, shade)
	for index in range(_puffs.size()):
		draw_circle(_puff_spot(index, center, size, arched), _puffs[index].z * grown * 0.92, shade.lerp(mist, 0.6))
	for index in range(_puffs.size()):
		var radius := _puffs[index].z * grown
		_blob(_puff_spot(index, center, size, arched) + Vector2(-radius * 0.2, -radius * 0.35), radius * 0.95, Color(1, 1, 1, 0.75))

	_draw_face(center, size, arched, emerging)
	_draw_rain(center, emerging)


func _puff_spot(index: int, center: Vector2, size: Vector2, arched: float) -> Vector2:
	var puff := _puffs[index]
	var spot := Vector2(puff.x, puff.y) * size
	spot.y -= arched * 14.0 * (1.0 - pow(puff.x / 30.0, 2.0))
	spot.y += sin(age * 0.9 + index * 1.7) * 0.8
	return center + spot


func _blob(spot: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(_soft, Rect2(spot - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)


## One slow thread of mist for each parent, ending in a faint echo of its wings.
func _draw_wisps(center: Vector2, size: Vector2, emerging: float) -> void:
	for index in range(3):
		var points := PackedVector2Array()
		var from := center + Vector2(-22 + index * 4, -2 + index * 4) * size
		for part in range(7):
			var far := part / 6.0
			var sway := sin(age * 0.7 + index * 2.0 - far * 2.5) * 4.0 * far
			points.append(from + Vector2(-26.0 - index * 4.0, -12.0 + index * 12.0) * far * size.x + Vector2(0, sway))
		draw_polyline(points, Color(0.95, 0.96, 1.0, 0.45 * emerging), 1.5, true)
		var spread := 11.0 + 1.0 * sin(age * 1.5 + index)
		for side in [-1.0, 1.0]:
			draw_texture_rect(_wings[index], Rect2(points[-1] - Vector2(0, 8), Vector2(side * spread, 15.0)), false, Color(1, 1, 1, 0.55 * emerging))


## Two calm eyes, and a small third one that opens only while it stretches.
func _draw_face(center: Vector2, size: Vector2, arched: float, emerging: float) -> void:
	if emerging < 0.6:
		return
	var face := center + Vector2(10, -1 - 9.0 * arched) * size
	var ink := Color(0.2, 0.22, 0.36)
	var content := is_stretching()
	var blinking := fposmod(age, 5.5) < 0.18
	var apart := 7.0 + 1.5 * sin(parents[0][0] * 3.0)
	for side in [-1.0, 1.0]:
		var eye := face + Vector2(side * apart, 0)
		if content or blinking:
			draw_arc(eye, 2.6, 0.25, PI - 0.25, 8, ink, 1.4, true)
		else:
			draw_circle(eye, 2.6, ink)
			draw_circle(eye + Vector2(-0.8, -0.9), 0.8, Color.WHITE)
		_blob(eye + Vector2(side * 3.0, 4.5), 4.0, Color(0.95, 0.6, 0.68, 0.45))
	var third := face + Vector2(0, -9)
	if content:
		draw_circle(third, 2.0, ink)
		draw_circle(third + Vector2(-0.6, -0.7), 0.6, Color.WHITE)
	else:
		draw_arc(third, 1.8, 0.3, PI - 0.3, 6, Color(ink, 0.7), 1.0, true)
	if is_stretching() and arched < 0.1 and 1.0 - _stretch_left / STRETCH_TIME < 0.5:
		draw_circle(face + Vector2(0, 5), 2.6, ink)
	else:
		draw_arc(face + Vector2(0, 3.5), 2.2, 0.35, PI - 0.35, 6, ink, 1.1, true)


## A thin pale bolt that fades out quickly, with a soft glow where it lands.
func _draw_bolt() -> void:
	if _bolt_left <= 0.0 or _bolt.size() < 2:
		return
	var fade := pow(_bolt_left / BOLT_TIME, 2.0)
	draw_polyline(_bolt, Color(0.75, 0.78, 1.0, 0.25 * fade), 4.0, true)
	draw_polyline(_bolt, Color(0.97, 0.96, 1.0, 0.8 * fade), 1.4, true)
	_blob(_bolt[-1], 12.0, Color(0.85, 0.85, 1.0, 0.35 * fade))


## When sun shines through its rain, a small soft rainbow arches inside the drizzle.
func _draw_rainbow(center: Vector2) -> void:
	if _rainbow <= 0.01:
		return
	var strength := _rainbow * (0.55 if _drizzle_left > 0.0 else 0.35)
	var bands: Array[Color] = [
		Color(1.0, 0.62, 0.62), Color(1.0, 0.8, 0.55), Color(1.0, 0.95, 0.6),
		Color(0.65, 0.92, 0.65), Color(0.6, 0.8, 1.0), Color(0.78, 0.66, 1.0),
	]
	var foot := Vector2(0, -2)
	var outer := minf(36.0, foot.y - center.y - 14.0)
	for band in range(bands.size()):
		var radius := outer - band * 1.6
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for step in range(25):
			var along := step / 24.0
			points.append(foot + Vector2.from_angle(PI + PI * along) * radius)
			# The ends melt into the rain instead of touching the ground.
			colors.append(Color(bands[band], strength * pow(sin(PI * along), 0.7)))
		draw_polyline_colors(points, colors, 1.8, true)


## A few slow drops always, and a proper little shower over a flower.
func _draw_rain(center: Vector2, emerging: float) -> void:
	if emerging < 1.0 or is_stretching():
		return
	var drops := 3
	var strength := 0.45
	if _drizzle_left > 0.0:
		drops = 14
		# The shower starts and ends softly.
		strength = 0.85 * clampf(minf(_drizzle_left, DRIZZLE_TIME - _drizzle_left), 0.0, 1.0)
	elif _rainbow > 0.0:
		drops = 9
	var top := center.y + 12.0
	for index in range(drops):
		var fall := fposmod(age * 0.55 + index * 0.618, 1.0)
		var x := -22.0 + fposmod(index * 17.3, 44.0)
		var drop := Vector2(x, lerpf(top, -2.0, fall))
		var fade := _rainbow if index >= 3 and _drizzle_left <= 0.0 else 1.0
		var color := Color(0.7, 0.86, 1.0, strength * fade * sin(PI * fall))
		draw_line(drop, drop + Vector2(0, 5), color, 1.4, true)
		draw_circle(drop + Vector2(0, 5), 1.2, color)
