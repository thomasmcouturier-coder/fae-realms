class_name PondLife
extends Node2D
## Sleeps until a ring of flowers surrounds the pond, then brings it to life.
## The awake water reflects a sky that follows the flowers connected to the ring.

@export var pond_sprite: Sprite2D
@export var swim_radius: Vector2 = Vector2(125, 27)
## How fast the sky follows a change in the flowers. 1 would go from night to day in a second.
@export var sky_change_speed: float = 0.06
## Size of the garden's reflection in the water, measured from its centre.
@export var mirror_size: Vector2 = Vector2(140, 37)
## Seconds of play for one complete cycle of moon phases.
@export_range(30.0, 3600.0, 1.0) var moon_cycle_duration: float = 300.0

const SUN_COLOR := Color(1.0, 0.85, 0.45)
const MOON_COLOR := Color(0.72, 0.8, 1.0)
const SKY_SHADER: Shader = preload("res://pond/pond_sky.gdshader")
const SKY_NAMES: Array[String] = ["a starry night", "a violet dusk", "a glowing sunset", "a golden morning", "a bright day"]
# One colour per name above. Everything between them is blended.
const HORIZONS: Array[Color] = [Color(0.24, 0.26, 0.5), Color(0.62, 0.4, 0.66), Color(1.0, 0.62, 0.55), Color(1.0, 0.84, 0.6), Color(0.8, 0.93, 1.0)]
const ZENITHS: Array[Color] = [Color(0.04, 0.06, 0.2), Color(0.13, 0.14, 0.4), Color(0.42, 0.32, 0.62), Color(0.5, 0.62, 0.82), Color(0.3, 0.62, 0.9)]

@onready var _lilies: Array[Node] = $Lilies.get_children()
@onready var _fish: Array[Node] = $Fish.get_children()

var web: LightWeb
## The part of the garden that the night sky mirrors.
var mirrored_area: Rect2 = Rect2(0, 0, 1152, 648)
var is_awake: bool = false
## The sky the flowers ask for: 0 is night, 1 is day.
var warmth: float = 0.0
## Storm clouds, from 0 to 1. They hide the stars.
var cloud_cover: float = 0.0
## 0 is new moon, 0.5 is full moon.
var moon_phase: float = 0.5
var _shown_warmth: float = 0.0
var _awake_amount: float = 0.0
var _mote_texture: GradientTexture2D
var _sky: ShaderMaterial
var _time: float = 0.0
var _lily_positions: Array[Vector2] = []
var _lily_scales: Array[Vector2] = []
var _wake_tween: Tween


func _ready() -> void:
	visible = false
	_mote_texture = LightWeb.make_mote_texture()
	for lily in _lilies:
		_lily_positions.append(lily.position)
		_lily_scales.append(lily.scale)
	if pond_sprite != null:
		_sky = ShaderMaterial.new()
		_sky.shader = SKY_SHADER
		_sky.set_shader_parameter("ground_size", pond_sprite.get_rect().size * pond_sprite.scale)
		pond_sprite.material = _sky


func sky_name() -> String:
	return SKY_NAMES[roundi(warmth * (SKY_NAMES.size() - 1))]


## How much starlight reaches the water. Daylight and clouds both hide it.
func starlight() -> float:
	return (1.0 - smoothstep(0.15, 0.65, _shown_warmth)) * (1.0 - 0.85 * cloud_cover)


func wake(ring_warmth: float, instantly: bool = false) -> void:
	if is_awake:
		return
	is_awake = true
	warmth = ring_warmth
	_shown_warmth = ring_warmth
	visible = true
	if instantly:
		_awake_amount = 1.0
		_time = 60.0
		return
	_wake_tween = create_tween().set_parallel()
	for index in range(_lilies.size()):
		var lily := _lilies[index] as Sprite2D
		lily.scale = Vector2.ZERO
		_wake_tween.tween_property(lily, "scale", _lily_scales[index], 1.2).set_delay(0.6 + index * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func sleep() -> void:
	if not is_awake:
		return
	is_awake = false
	if _wake_tween != null and _wake_tween.is_valid():
		_wake_tween.kill()
	for index in range(_lilies.size()):
		_lilies[index].scale = _lily_scales[index]
	_awake_amount = 0.0
	_time = 0.0
	_update_sky()
	visible = false


## Spreads sunny and moonlit details in the same proportion as the light in the sky.
func _sunniness(index: int, count: int) -> float:
	return clampf(_shown_warmth * count - index, 0.0, 1.0)


func _process(delta: float) -> void:
	moon_phase = fposmod(moon_phase + delta / moon_cycle_duration, 1.0)
	if not is_awake:
		return
	_time += delta
	_awake_amount = move_toward(_awake_amount, 1.0, delta / 3.0)
	_shown_warmth = move_toward(_shown_warmth, warmth, delta * sky_change_speed)
	_update_sky()
	for index in range(_lilies.size()):
		_lilies[index].position = _lily_positions[index] + Vector2(0, sin(_time * 1.1 + index * 1.7) * 1.2)
		_lilies[index].rotation = sin(_time * 0.7 + index) * 0.04
		_lilies[index].modulate = MOON_COLOR.lerp(SUN_COLOR, _sunniness(index, _lilies.size())).lerp(Color.WHITE, 0.35)
	for index in range(_fish.size()):
		var lane := 1.0 - index * 0.25
		var angle := _time * (0.32 + index * 0.07) + index * TAU / _fish.size()
		var fish := _fish[index] as Sprite2D
		fish.position = Vector2(cos(angle), sin(angle)) * swim_radius * lane
		fish.rotation = (Vector2(-sin(angle), cos(angle)) * swim_radius).angle()
		fish.skew = sin(_time * 6.0 + index) * 0.18
		# Moonlit fish are pearly, sunlit fish golden.
		var appear := 0.9 * smoothstep(1.5 + index * 0.7, 3.0 + index * 0.7, _time)
		fish.modulate = Color(Color(1.0, 1.35, 2.8).lerp(Color(1.15, 1.2, 1.0), _sunniness(index, _fish.size())), appear)
	if Engine.get_process_frames() % 2 == 1:
		queue_redraw()


func _update_sky() -> void:
	if _sky == null:
		return
	_sky.set_shader_parameter("horizon", _sky_color(HORIZONS))
	_sky.set_shader_parameter("zenith", _sky_color(ZENITHS))
	_sky.set_shader_parameter("awake", _awake_amount)
	_sky.set_shader_parameter("starlight", starlight())
	_sky.set_shader_parameter("cloud_cover", cloud_cover)


func _sky_color(colors: Array[Color]) -> Color:
	var place := _shown_warmth * (colors.size() - 1)
	var index := mini(int(place), colors.size() - 2)
	return colors[index].lerp(colors[index + 1], place - index)


## Where a spot in the garden appears in the water. The square garden is rounded to fit the pond.
func mirror(spot: Vector2) -> Vector2:
	var place := ((spot - mirrored_area.get_center()) / (mirrored_area.size * 0.5)).clamp(-Vector2.ONE, Vector2.ONE)
	return Vector2(place.x * sqrt(1.0 - place.y * place.y * 0.5), place.y * sqrt(1.0 - place.x * place.x * 0.5)) * mirror_size


func _draw() -> void:
	_draw_sun_and_moon()
	_draw_constellations()
	for index in range(4):
		var phase := fposmod(_time * 0.22 + index * 0.25, 1.0)
		var center := Vector2([-90, 70, -10, 110][index], [4, -14, 18, 8][index])
		var ripple := PackedVector2Array()
		for step in range(33):
			ripple.append(center + Vector2.from_angle(TAU * step / 32.0) * Vector2(38, 12) * phase)
		draw_polyline(ripple, Color(0.85, 0.95, 1.0, 0.3 * (1.0 - phase)), 1.2, true)
	_draw_glow()


## The sun rises from the far shore as the sky warms, while the moon sinks towards it.
func _draw_sun_and_moon() -> void:
	var clear := 0.7 * _awake_amount * (1.0 - 0.8 * cloud_cover)
	var sun := smoothstep(0.35, 1.0, _shown_warmth)
	var moon := smoothstep(0.35, 1.0, 1.0 - _shown_warmth)
	_draw_disc(Vector2(78, lerpf(-34, -8, sun)), Color(1.0, 0.95, 0.75), SUN_COLOR, clear * smoothstep(0.0, 0.12, sun))
	_draw_moon(Vector2(-40, lerpf(-44, -14, moon)), clear * smoothstep(0.0, 0.12, moon))


func _draw_moon(spot: Vector2, strength: float) -> void:
	var illumination := (1.0 - cos(TAU * moon_phase)) * 0.5
	if strength <= 0.0 or illumination < 0.001:
		return
	_draw_mote(spot, Vector2(74, 46), Color(MOON_COLOR, 0.4 * strength * illumination))
	draw_set_transform(spot + Vector2(sin(_time * 0.9) * 0.6, 0), 0.0, Vector2(1.0, 0.72))
	var side := 1.0 if moon_phase <= 0.5 else -1.0
	var terminator := cos(TAU * moon_phase) * side
	var points := PackedVector2Array()
	for index in range(25):
		var y := -1.0 + 2.0 * index / 24.0
		points.append(Vector2(side * sqrt(maxf(0.0, 1.0 - y * y)), y) * 8.0)
	for index in range(24, -1, -1):
		var y := -1.0 + 2.0 * index / 24.0
		points.append(Vector2(terminator * sqrt(maxf(0.0, 1.0 - y * y)), y) * 8.0)
	draw_colored_polygon(points, Color(0.95, 0.96, 1.0, 0.85 * strength))
	draw_set_transform(Vector2.ZERO)


func _draw_disc(spot: Vector2, color: Color, halo: Color, strength: float) -> void:
	if strength <= 0.0:
		return
	_draw_mote(spot, Vector2(74, 46), Color(halo, 0.4 * strength))
	draw_set_transform(spot + Vector2(sin(_time * 0.9) * 0.6, 0), 0.0, Vector2(1.0, 0.72))
	draw_circle(Vector2.ZERO, 8.0, Color(color, 0.85 * strength), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


## Every grown flower is a star, and finished patterns join their stars into constellations.
func _draw_constellations() -> void:
	var light := 0.65 * starlight() * _awake_amount
	if web == null or light <= 0.01:
		return
	for loop in web.loops:
		var count := loop.members.size()
		var drawn := smoothstep(2.0, 6.0, loop.age)
		for index in range(count):
			var from := mirror(loop.members[index].global_position)
			var to := mirror(loop.members[(index + 1) % count].global_position)
			draw_line(from, from.lerp(to, drawn), Color(0.82, 0.88, 1.0, 0.38 * light), 1.0, true)
	var flowers := web.grown_flowers()
	for index in range(flowers.size()):
		var flower := flowers[index]
		var twinkle := 0.75 + 0.25 * sin(_time * (0.6 + 0.1 * (index % 5)) + index * 1.9)
		# Lightning that reaches a flower also brightens its star.
		var size := (8.0 + 5.0 * flower.charge) * (0.85 + 0.15 * twinkle)
		var spot := mirror(flower.global_position)
		_draw_mote(spot, Vector2.ONE * size, Color(flower.light_color.lightened(0.35), light * twinkle))
		_draw_mote(spot, Vector2.ONE * size * 0.45, Color(1, 1, 1, light * twinkle))


func _draw_glow() -> void:
	var appear := smoothstep(2.0, 6.0, _time)
	for index in range(_lilies.size()):
		var moonlight := 1.0 - _sunniness(index, _lilies.size())
		if moonlight > 0.0:
			_draw_mote(_lilies[index].position, Vector2(66, 34), Color(MOON_COLOR, moonlight * appear * (0.24 + 0.08 * sin(_time * 0.8 + index))))
	for index in range(16):
		var angle := index * 2.399963
		var spot := Vector2(cos(angle), sin(angle)) * swim_radius * Vector2(1.2, 1.35) * sqrt((index + 0.5) / 16.0)
		var twinkle := pow(0.5 + 0.5 * sin(_time * (0.7 + 0.07 * (index % 5)) + index * 1.9), 3.0)
		_draw_mote(spot, Vector2(16, 5) * (0.6 + 0.4 * twinkle), Color(SUN_COLOR.lightened(0.3), 0.8 * _sunniness(index, 16) * appear * twinkle))
	# Lights of both colours rise from the water, most of all when sun and moon are balanced.
	var balance := 1.0 - absf(2.0 * _shown_warmth - 1.0)
	if balance < 0.02:
		return
	for index in range(18):
		var chance := fposmod(index * 0.618034, 1.0)
		var life := fposmod(_time * (0.07 + 0.04 * chance) + fposmod(index * 0.754878, 1.0), 1.0)
		var spot := Vector2(lerpf(-140, 140, chance) + 9.0 * sin(_time * 0.7 + index), lerpf(16, -85, life) + 14.0 * sin(index * 2.1))
		_draw_mote(spot, Vector2.ONE * (7.0 + 4.0 * chance), Color(SUN_COLOR if index % 2 == 0 else MOON_COLOR, 0.8 * balance * appear * sin(PI * life)))


func _draw_mote(spot: Vector2, size: Vector2, color: Color) -> void:
	draw_texture_rect(_mote_texture, Rect2(spot - size * 0.5, size), false, color)
