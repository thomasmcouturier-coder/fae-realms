extends Node2D
## A small, clumsy, friendly mothman. He tumbles out of the cocoon, waddles after
## the brightest light or else after the fairy, and now and then trips over.

const WingPattern := preload("res://wing_pattern.gd")
const FALL_TIME: float = 1.6
const DAZE_TIME: float = 3.0
const TRIP_EVERY: float = 9.0
const TRIP_TIME: float = 1.6
const SPEED: float = 26.0
const KEEP_AWAY: float = 62.0

var wings: Array = []
var age: float = 100.0
## How high above the ground he fell from.
var fall_height: float = 0.0
var _walking: bool = false
var _wing: ImageTexture


func _ready() -> void:
	_wing = WingPattern.texture(wings)


func hatch(height: float) -> void:
	age = 0.0
	fall_height = height


func is_tripping() -> bool:
	return age > FALL_TIME + DAZE_TIME and fposmod(age, TRIP_EVERY) < TRIP_TIME


## `goal` is where the light or the fairy is.
func waddle(goal: Vector2, delta: float, keep_away: float) -> void:
	age += delta
	_walking = age > FALL_TIME + DAZE_TIME and not is_tripping() and global_position.distance_to(goal) > keep_away
	if _walking:
		global_position = global_position.move_toward(goal, SPEED * delta)
	queue_redraw()


func _draw() -> void:
	var lift := 0.0
	var tilt := 0.0
	if age < FALL_TIME:
		var fallen := age / FALL_TIME
		lift = fall_height * (1.0 - fallen * fallen)
		tilt = fallen * TAU * 2.0
	elif is_tripping():
		tilt = 1.4 * sin(PI * minf(fposmod(age, TRIP_EVERY) / TRIP_TIME, 1.0))
	elif _walking:
		tilt = 0.16 * sin(age * 7.0)
	var dazed := age < FALL_TIME + DAZE_TIME or is_tripping()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 14.0, Color(0.1, 0.12, 0.15, 0.22))
	var center := Vector2(0, -20.0 - lift)
	var flutter := 0.8 + 0.2 * sin(age * (16.0 if age < FALL_TIME else 3.0))
	for side in [-1.0, 1.0]:
		draw_set_transform(center, tilt + side * 0.25, Vector2(side * flutter, 1.0))
		draw_texture_rect(_wing, Rect2(5, -22, 28, 30), false)
	draw_set_transform(center, tilt)
	var fur := Color(0.45, 0.38, 0.5)
	for side in [-1.0, 1.0]:
		var step: float = maxf(0.0, side * sin(age * 7.0)) * 3.0 if _walking else 0.0
		draw_line(Vector2(side * 6, 10), Vector2(side * 7, 19 - step), Color(0.28, 0.22, 0.3), 3.0, true)
		draw_line(Vector2(side * 7, 19 - step), Vector2(side * 11, 20 - step), Color(0.28, 0.22, 0.3), 3.0, true)
		draw_line(Vector2(side * 5, -16), Vector2(side * 10, -29), fur, 1.5, true)
		draw_circle(Vector2(side * 10, -29), 2.2, WingPattern.color(wings))
	draw_circle(Vector2(0, 3), 11.0, fur)
	draw_circle(Vector2(0, -8), 11.0, fur)
	draw_circle(Vector2(0, 1), 7.0, Color(0.82, 0.76, 0.82))
	# Huge round eyes, spinning while he does not know where he is.
	for side in [-1.0, 1.0]:
		var eye := Vector2(side * 5.2, -10)
		draw_circle(eye, 5.0, Color(1.0, 0.62, 0.34))
		if dazed:
			var swirl := PackedVector2Array()
			for index in range(14):
				swirl.append(eye + Vector2.from_angle(index * 0.9 + age * 6.0 * side) * index * 0.28)
			draw_polyline(swirl, Color(0.3, 0.1, 0.14), 1.0, true)
		else:
			draw_circle(eye + Vector2(side * -0.8, 0.5), 2.4, Color(0.2, 0.08, 0.12))
			draw_circle(eye + Vector2(side * -1.6, -0.8), 0.9, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
