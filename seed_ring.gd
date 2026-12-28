extends Node2D
## A ring that walking seeds tread around one flower. Lightning turns it into an altar.
## WalkingSeeds decides who belongs to it; this node only remembers and draws.

const STORMS_TO_WAIT: int = 3
const MAX_STRENGTH: int = 3
## Wider than the circle that the seeds walk, and flattened like the ground.
const SIZE := Vector2(29, 21)

var flower: SacredPlant
## Storms that may still pass before an unstruck ring breaks up.
var storms_left: int = STORMS_TO_WAIT
## How often the sky has answered. Above zero the ring is a lasting altar.
var strength: int = 0
## Lightning has struck, and no seed has come back yet.
var answer_pending: bool = false
var _shown: float = 0.0


func _ready() -> void:
	add_to_group("seed_rings")
	z_index = -1
	_shown = strength


func is_lasting() -> bool:
	return strength > 0 or answer_pending


func answer() -> void:
	answer_pending = false
	strength = mini(strength + 1, MAX_STRENGTH)


func _process(delta: float) -> void:
	if _shown != float(strength):
		_shown = move_toward(_shown, strength, delta / 3.0)
		queue_redraw()


func _draw() -> void:
	var trodden := PackedVector2Array()
	for step in range(33):
		trodden.append(Vector2.from_angle(TAU * step / 32.0) * SIZE)
	draw_polyline(trodden, Color(0.45, 0.36, 0.3, 0.4), 5.0, true)
	var warmth := clampf(_shown - 1.0, 0.0, 1.0)
	if warmth > 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, SIZE.y / SIZE.x))
		for layer in range(3):
			draw_circle(Vector2.ZERO, SIZE.x * (1.35 - 0.3 * layer), Color(1.0, 0.85, 0.55, 0.09 * warmth))
		draw_set_transform(Vector2.ZERO)
	for index in range(16):
		var grown := clampf(_shown - (index % 2), 0.0, 1.0)
		if grown > 0.0:
			_draw_stone(Vector2.from_angle(TAU * index / 16.0) * SIZE, Vector2(4.5, 3.0) * grown * (1.0 if index % 2 == 0 else 0.7))
	var standing := clampf(_shown - 2.0, 0.0, 1.0)
	if standing <= 0.0:
		return
	for angle in [PI * 1.2, PI * 1.5, PI * 1.8]:
		var foot := Vector2.from_angle(angle) * SIZE * 1.12
		_draw_stone(foot + Vector2(0, -8.0 * standing), Vector2(4.0, 10.0 * standing))
		draw_circle(foot + Vector2(0, -23.0 * standing), 1.8, Color(1.0, 0.93, 0.7, 0.85 * standing))


func _draw_stone(center: Vector2, half: Vector2) -> void:
	var outline := PackedVector2Array()
	for step in range(10):
		outline.append(center + Vector2.from_angle(TAU * step / 10.0) * half)
	draw_colored_polygon(outline, Color(0.68, 0.68, 0.74))
	draw_line(center + Vector2(-half.x * 0.5, -half.y * 0.55), center + Vector2(half.x * 0.3, -half.y * 0.7), Color(0.9, 0.9, 0.93, 0.8), 1.0, true)
