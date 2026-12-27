class_name GroveGround
extends Node2D
## Grows moss and tiny blooms on the ground of settled groves.
## Everything is worked out from flower positions, so the same grove always looks the same.

class Tuft:
	var spot: Vector2
	var size: float
	var delay: float
	var mirrored: bool
	var is_bloom: bool
	var color: Color


@export var moss_texture: Texture2D
@export var bloom_texture: Texture2D
## Distance between tufts. Higher values leave more bare ground.
@export var spacing: float = 9.0
## How far moss spreads to either side of a ring around the pond.
@export var ring_width: float = 16.0
## Seconds until the growth has spread from the flowers across the whole grove.
@export var spread_duration: float = 12.0

const TUFT_GROW_TIME: float = 3.0

var _tufts: Dictionary = {}


func add_grove(loop: LightWeb.LightLoop, is_water: Callable) -> void:
	var points := PackedVector2Array()
	for flower in loop.flowers:
		points.append(flower.global_position)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(points)

	var length := loop.path.get_baked_length()
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	var attempts := int((bounds.get_area() if loop.is_sigil else length * ring_width * 2.0) / (spacing * spacing) * 8.0)
	var tufts: Array[Tuft] = []
	var farthest := 1.0
	for attempt in range(attempts):
		var spot: Vector2
		if loop.is_sigil:
			spot = bounds.position + Vector2(rng.randf(), rng.randf()) * bounds.size
			if not Geometry2D.is_point_in_polygon(spot, points):
				continue
		else:
			spot = loop.path.sample_baked(rng.randf() * length) + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * ring_width
		if is_water.call(spot) or _is_crowded(spot, tufts):
			continue
		var tuft := Tuft.new()
		tuft.spot = spot
		tuft.size = rng.randf_range(0.75, 1.2)
		tuft.mirrored = rng.randf() < 0.5
		tuft.is_bloom = rng.randf() < 0.07
		tuft.color = loop.flowers[0].light_color.lightened(0.3) if tuft.is_bloom else Color.WHITE.darkened(rng.randf() * 0.12)
		tuft.delay = INF
		for point in points:
			tuft.delay = minf(tuft.delay, spot.distance_to(point))
		farthest = maxf(farthest, tuft.delay)
		tufts.append(tuft)
	for tuft in tufts:
		tuft.delay = tuft.delay / farthest * maxf(0.0, spread_duration - TUFT_GROW_TIME)
	tufts.sort_custom(func(a: Tuft, b: Tuft) -> bool:
		if a.is_bloom != b.is_bloom:
			return b.is_bloom
		return a.spot.y < b.spot.y)
	_tufts[loop] = tufts
	queue_redraw()


func remove_grove(loop: LightWeb.LightLoop) -> void:
	_tufts.erase(loop)
	queue_redraw()


func tuft_count(loop: LightWeb.LightLoop) -> int:
	return _tufts[loop].size() if _tufts.has(loop) else 0


func _is_crowded(spot: Vector2, tufts: Array[Tuft]) -> bool:
	for tuft in tufts:
		if tuft.spot.distance_squared_to(spot) < spacing * spacing:
			return true
	return false


func _process(_delta: float) -> void:
	for loop in _tufts:
		if loop.age <= spread_duration + 1.0:
			queue_redraw()
			return


func _draw() -> void:
	for loop in _tufts:
		for tuft in _tufts[loop]:
			var grown := smoothstep(0.0, TUFT_GROW_TIME, loop.age - tuft.delay)
			if grown > 0.0:
				_draw_tuft(tuft, grown)


func _draw_tuft(tuft: Tuft, grown: float) -> void:
	var texture := bloom_texture if tuft.is_bloom else moss_texture
	if texture == null:
		return
	var width := (9.0 if tuft.is_bloom else 38.0) * tuft.size
	var size := Vector2(width, width * texture.get_height() / texture.get_width())
	draw_set_transform(tuft.spot, 0.0, Vector2(-grown if tuft.mirrored else grown, grown))
	draw_texture_rect(texture, Rect2(Vector2(-size.x * 0.5, -size.y), size), false, Color(tuft.color, (0.85 if tuft.is_bloom else 0.4) * grown))
	draw_set_transform(Vector2.ZERO)
