extends Node2D
## One lanternwing, part moth and part firefly. Lanternwings decides where it flies;
## this node only remembers and draws.

const WingPattern := preload("res://creatures/wing_pattern.gd")

## The starting numbers of its wing pattern.
var wings: Array = []
## Where it hatched, and where it rests when nothing shines.
var home: Vector2
var carrying: bool = false
## The flower it is flying to.
var errand: SacredPlant
var pause: float = 0.0
## Where it will rest next while there is no lightning light about.
var perch := Vector2.INF
var visits: int = 0
var age: float = 0.0
## Resting with the flock by a trunk, wings slowly opening and closing.
var resting: bool = false
var _wing: ImageTexture
var _glow: GradientTexture2D


func _ready() -> void:
	_wing = WingPattern.texture(wings)
	_glow = LightWeb.make_mote_texture()


func _process(delta: float) -> void:
	age += delta
	queue_redraw()


func _draw() -> void:
	var tint := WingPattern.color(wings)
	var bob := Vector2(0, sin(age * 3.1) * 2.0)
	var shine := 1.0 if carrying else 0.45
	var spread := 0.35 + 0.65 * absf(sin(age * 9.0))
	if resting:
		bob = Vector2(0, sin(age * 0.8) * 0.6)
		shine = 0.3
		spread = 0.5 + 0.5 * (0.5 + 0.5 * sin(age * 1.1 + wings[0] * 6.0))
	draw_texture_rect(_glow, Rect2(bob + Vector2(-16, -12), Vector2(32, 32)), false, Color(1.0, 0.85, 0.5, 0.55 * shine))
	for side in [-1.0, 1.0]:
		draw_set_transform(bob, side * -0.15, Vector2(side * spread, 1.0))
		draw_texture_rect(_wing, Rect2(1, -13, 20, 20), false)
	draw_set_transform(bob)
	draw_line(Vector2(0, -4), Vector2(0, 4), Color(0.36, 0.28, 0.3), 4.0, true)
	draw_circle(Vector2(0, 5), 2.6, Color(1.0, 0.9, 0.55, shine))
	for side in [-1.0, 1.0]:
		draw_line(Vector2(side, -5), Vector2(side * 5, -11), tint, 1.0, true)
		draw_circle(Vector2(side * 1.6, -4.5), 1.3, Color(0.98, 0.96, 0.88))
	draw_set_transform(Vector2.ZERO)
