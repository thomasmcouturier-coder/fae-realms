extends Node2D
## A ring that walking seeds tread around one flower. Lightning turns it into an altar.
## WalkingSeeds decides who belongs to it; this node only remembers and draws.

const STORMS_TO_WAIT: int = 3
const MAX_STRENGTH: int = 3
## Three gifts close the stone circle.
const MAX_ARCHES: int = 3
## Wider than the circle that the seeds walk, and flattened like the ground.
const SIZE := Vector2(29, 21)
const HENGE_SIZE := Vector2(48, 33)
## Where the arches rise: first at the back, then front left and front right.
const ARCH_ANGLES: Array[float] = [PI * 1.5, PI * 0.83, PI * 0.17]

var flower: SacredPlant
## Storms that may still pass before an unstruck ring breaks up.
var storms_left: int = STORMS_TO_WAIT
## How often the sky has answered. Above zero the ring is a lasting altar.
var strength: int = 0
## Lightning has struck, and no seed has come back yet.
var answer_pending: bool = false
## A drop of dew lies on the altar, waiting for the next storm.
var gift: bool = false
## Stone arches raised, one for every answered gift.
var arches: int = 0
var _shown: float = 0.0
var _shown_arches: float = 0.0
var _front: Node2D


func _ready() -> void:
	add_to_group("seed_rings")
	z_index = -1
	_shown = strength
	_shown_arches = arches
	# The front of the circle stands before the flower, the rest behind it.
	_front = Node2D.new()
	_front.z_index = 1
	_front.draw.connect(_draw_front)
	add_child(_front)


func is_lasting() -> bool:
	return strength > 0 or answer_pending


func answer() -> void:
	answer_pending = false
	strength = mini(strength + 1, MAX_STRENGTH)
	queue_redraw()


## Whether a spot is on the altar, for leaving a gift.
func covers(spot: Vector2) -> bool:
	return ((spot - global_position) / HENGE_SIZE).length() <= 1.0


func _process(delta: float) -> void:
	if _shown != float(strength):
		_shown = move_toward(_shown, strength, delta / 3.0)
		queue_redraw()
	if _shown_arches != float(arches):
		_shown_arches = move_toward(_shown_arches, arches, delta / 2.5)
		queue_redraw()
		_front.queue_redraw()
	if gift:
		_front.queue_redraw()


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
			_draw_stone(self, Vector2.from_angle(TAU * index / 16.0) * SIZE, Vector2(4.5, 3.0) * grown * (1.0 if index % 2 == 0 else 0.7))
	var standing := clampf(_shown - 2.0, 0.0, 1.0)
	if standing > 0.0:
		for angle in [PI * 1.2, PI * 1.5, PI * 1.8]:
			# The first arch takes the place of the middle stone.
			if arches > 0 and angle == PI * 1.5:
				continue
			var foot := Vector2.from_angle(angle) * SIZE * 1.12
			_draw_stone(self, foot + Vector2(0, -8.0 * standing), Vector2(4.0, 10.0 * standing))
			draw_circle(foot + Vector2(0, -23.0 * standing), 1.8, Color(1.0, 0.93, 0.7, 0.85 * standing))
	_draw_arch(self, 0)
	# Faint footprints show where the arches still missing will stand.
	if is_lasting():
		for index in range(arches, MAX_ARCHES):
			var foot := Vector2.from_angle(ARCH_ANGLES[index]) * HENGE_SIZE
			for side in [-7.0, 7.0]:
				draw_set_transform(foot + Vector2(side, 0), 0.0, Vector2(1.0, 0.55))
				draw_circle(Vector2.ZERO, 4.5, Color(0.86, 0.86, 0.95, 0.35))
			draw_set_transform(Vector2.ZERO)
	var whole := clampf(_shown_arches - 2.0, 0.0, 1.0)
	if whole > 0.0:
		var circle := PackedVector2Array()
		for step in range(49):
			circle.append(Vector2.from_angle(TAU * step / 48.0) * HENGE_SIZE)
		draw_polyline(circle, Color(0.86, 0.8, 1.0, 0.55 * whole), 2.0, true)
		for index in range(12):
			_draw_stone(self, Vector2.from_angle(TAU * (index + 0.5) / 12.0) * HENGE_SIZE, Vector2(4.0, 3.0) * whole)


func _draw_front() -> void:
	_draw_arch(_front, 1)
	_draw_arch(_front, 2)
	if gift:
		var time := Time.get_ticks_msec() / 1000.0
		var spot := Vector2(0, 13)
		_front.draw_circle(spot, 8.0 + sin(time * 2.0), Color(0.72, 0.86, 1.0, 0.28))
		_front.draw_circle(spot, 3.5, Color(0.78, 0.92, 1.0, 0.95))
		_front.draw_circle(spot + Vector2(-1.2, -1.2), 1.1, Color.WHITE)


## Two uprights and a stone across them, rising out of the ground.
func _draw_arch(canvas: Node2D, index: int) -> void:
	var grown := clampf(_shown_arches - index, 0.0, 1.0)
	if grown <= 0.0:
		return
	var foot := Vector2.from_angle(ARCH_ANGLES[index]) * HENGE_SIZE
	var height := 24.0 * grown
	for side in [-7.0, 7.0]:
		_draw_stone(canvas, foot + Vector2(side, -height * 0.5), Vector2(3.6, height * 0.56))
	_draw_stone(canvas, foot + Vector2(0, -height - 2.0), Vector2(13.0, 4.2 * grown))
	canvas.draw_circle(foot + Vector2(0, -height - 2.0), 1.5, Color(1.0, 0.93, 0.7, 0.9 * grown))


func _draw_stone(canvas: Node2D, center: Vector2, half: Vector2) -> void:
	var outline := PackedVector2Array()
	for step in range(10):
		outline.append(center + Vector2.from_angle(TAU * step / 10.0) * half)
	canvas.draw_colored_polygon(outline, Color(0.68, 0.68, 0.74))
	canvas.draw_line(center + Vector2(-half.x * 0.5, -half.y * 0.55), center + Vector2(half.x * 0.3, -half.y * 0.7), Color(0.9, 0.9, 0.93, 0.8), 1.0, true)
