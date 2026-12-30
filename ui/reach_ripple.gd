extends Node2D
## Shown once, when the fairy's magic grows: rings of light run out from her to
## the new edge of her reach, and are gone.

const DURATION: float = 4.0

var focus: PlayerFocus
var reach: float = 210.0
var _age: float = 0.0


func _ready() -> void:
	z_index = 7


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
		return
	global_position = focus.position()
	queue_redraw()


func _draw() -> void:
	for wave in range(3):
		var far := clampf((_age - wave * 0.6) / 2.4, 0.0, 1.0)
		if far <= 0.0 or far >= 1.0:
			continue
		var radius := reach * (1.0 - pow(1.0 - far, 2.0))
		var fade := 1.0 - far
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Color(0.8, 0.92, 1.0, 0.55 * fade), 2.0 + 5.0 * fade, true)
		for index in range(24):
			var spot := Vector2.from_angle(TAU * index / 24.0 + wave * 0.4) * radius
			draw_circle(spot, 1.0 + 2.5 * fade, Color(1.0, 0.95, 0.75, fade))
	# The fairy herself glows while it happens.
	var glow := sin(PI * _age / DURATION)
	for layer in range(4):
		draw_circle(Vector2(0, -55), 20.0 + layer * 12.0, Color(0.85, 0.92, 1.0, 0.07 * glow))
