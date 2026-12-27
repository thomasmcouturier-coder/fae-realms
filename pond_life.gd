class_name PondLife
extends Node2D
## Sleeps until a ring of flowers surrounds the pond, then brings it to life.

@export var pond_sprite: Sprite2D
@export var swim_radius: Vector2 = Vector2(125, 27)
@export var moonlit_tint: Color = Color(1.25, 1.3, 1.75)
@export var twilight_tint: Color = Color(1.9, 1.3, 1.6)
@export var sunlit_tint: Color = Color(1.95, 1.5, 0.85)

const SUN_COLOR := Color(1.0, 0.85, 0.45)
const MOON_COLOR := Color(0.72, 0.8, 1.0)

@onready var _lilies: Array[Node] = $Lilies.get_children()
@onready var _fish: Array[Node] = $Fish.get_children()

var is_awake: bool = false
## 0 is moonlit, 1 is sunlit, and anything between is twilight.
var warmth: float = 0.0
var _mote_texture: GradientTexture2D
var _time: float = 0.0
var _lily_positions: Array[Vector2] = []


func _ready() -> void:
	visible = false
	_mote_texture = LightWeb.make_mote_texture()
	for lily in _lilies:
		_lily_positions.append(lily.position)


func is_twilight() -> bool:
	return warmth > 0.01 and warmth < 0.99


func wake(ring_warmth: float) -> void:
	if is_awake:
		return
	is_awake = true
	warmth = ring_warmth
	var tint := moonlit_tint.lerp(twilight_tint, warmth * 2.0) if warmth < 0.5 else twilight_tint.lerp(sunlit_tint, warmth * 2.0 - 1.0)
	visible = true
	var tween := create_tween().set_parallel()
	if pond_sprite != null:
		tween.tween_property(pond_sprite, "modulate", tint, 3.0)
	for index in range(_lilies.size()):
		var lily := _lilies[index] as Sprite2D
		var full_scale := lily.scale
		lily.scale = Vector2.ZERO
		lily.modulate = _echo_color(index, _lilies.size()).lerp(Color.WHITE, 0.35)
		tween.tween_property(lily, "scale", full_scale, 1.2).set_delay(0.6 + index * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for index in range(_fish.size()):
		# Moonlit fish are pearly, sunlit fish golden.
		_fish[index].modulate = Color(1.15, 1.2, 1.0, 0.0) if _is_sunny(index, _fish.size()) else Color(1.0, 1.35, 2.8, 0.0)
		tween.tween_property(_fish[index], "modulate:a", 0.9, 1.5).set_delay(1.5 + index * 0.7)


## Spreads sunny and moonlit details in the same proportion as the ring's flowers.
func _is_sunny(index: int, count: int) -> bool:
	return (index + 0.5) / count < warmth


func _echo_color(index: int, count: int) -> Color:
	return SUN_COLOR if _is_sunny(index, count) else MOON_COLOR


func _process(delta: float) -> void:
	if not is_awake:
		return
	_time += delta
	for index in range(_lilies.size()):
		_lilies[index].position = _lily_positions[index] + Vector2(0, sin(_time * 1.1 + index * 1.7) * 1.2)
		_lilies[index].rotation = sin(_time * 0.7 + index) * 0.04
	for index in range(_fish.size()):
		var lane := 1.0 - index * 0.25
		var angle := _time * (0.32 + index * 0.07) + index * TAU / _fish.size()
		var fish := _fish[index] as Sprite2D
		fish.position = Vector2(cos(angle), sin(angle)) * swim_radius * lane
		fish.rotation = (Vector2(-sin(angle), cos(angle)) * swim_radius).angle()
		fish.skew = sin(_time * 6.0 + index) * 0.18
	queue_redraw()


func _draw() -> void:
	for index in range(4):
		var phase := fposmod(_time * 0.22 + index * 0.25, 1.0)
		var center := Vector2([-90, 70, -10, 110][index], [4, -14, 18, 8][index])
		var ripple := PackedVector2Array()
		for step in range(33):
			ripple.append(center + Vector2.from_angle(TAU * step / 32.0) * Vector2(38, 12) * phase)
		draw_polyline(ripple, Color(0.85, 0.95, 1.0, 0.45 * (1.0 - phase)), 1.2, true)
	_draw_glow()


func _draw_glow() -> void:
	var appear := smoothstep(2.0, 6.0, _time)
	for index in range(_lilies.size()):
		if not _is_sunny(index, _lilies.size()):
			_draw_mote(_lilies[index].position, Vector2(66, 34), Color(MOON_COLOR, appear * (0.3 + 0.1 * sin(_time * 0.8 + index))))
	var glints := roundi(16 * warmth)
	for index in range(glints):
		var angle := index * 2.399963
		var spot := Vector2(cos(angle), sin(angle)) * swim_radius * Vector2(1.2, 1.35) * sqrt((index + 0.5) / glints)
		var twinkle := pow(0.5 + 0.5 * sin(_time * (0.7 + 0.07 * (index % 5)) + index * 1.9), 3.0)
		_draw_mote(spot, Vector2(16, 5) * (0.6 + 0.4 * twinkle), Color(SUN_COLOR, 0.8 * appear * twinkle))
	if not is_twilight():
		return
	# Only a mixed ring lets lights of both colours rise from the water.
	for index in range(18):
		var chance := fposmod(index * 0.618034, 1.0)
		var life := fposmod(_time * (0.07 + 0.04 * chance) + fposmod(index * 0.754878, 1.0), 1.0)
		var spot := Vector2(lerpf(-140, 140, chance) + 9.0 * sin(_time * 0.7 + index), lerpf(16, -85, life) + 14.0 * sin(index * 2.1))
		_draw_mote(spot, Vector2.ONE * (7.0 + 4.0 * chance), Color(SUN_COLOR if index % 2 == 0 else MOON_COLOR, 0.8 * appear * sin(PI * life)))


func _draw_mote(spot: Vector2, size: Vector2, color: Color) -> void:
	draw_texture_rect(_mote_texture, Rect2(spot - size * 0.5, size), false, color)
