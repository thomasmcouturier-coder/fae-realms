class_name PondLife
extends Node2D
## Sleeps until a ring of flowers surrounds the pond, then brings it to life.

@export var pond_sprite: Sprite2D
@export var swim_radius: Vector2 = Vector2(125, 27)
@export var awake_tint: Color = Color(1.25, 1.5, 1.45)

@onready var _lilies: Array[Node] = $Lilies.get_children()
@onready var _fish: Array[Node] = $Fish.get_children()

var is_awake: bool = false
var _time: float = 0.0
var _lily_positions: Array[Vector2] = []


func _ready() -> void:
	visible = false
	for lily in _lilies:
		_lily_positions.append(lily.position)


func wake() -> void:
	if is_awake:
		return
	is_awake = true
	visible = true
	var tween := create_tween().set_parallel()
	if pond_sprite != null:
		tween.tween_property(pond_sprite, "modulate", awake_tint, 3.0)
	for index in range(_lilies.size()):
		var lily := _lilies[index] as Sprite2D
		var full_scale := lily.scale
		lily.scale = Vector2.ZERO
		tween.tween_property(lily, "scale", full_scale, 1.2).set_delay(0.6 + index * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for index in range(_fish.size()):
		_fish[index].modulate.a = 0.0
		tween.tween_property(_fish[index], "modulate:a", 0.9, 1.5).set_delay(1.5 + index * 0.7)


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
