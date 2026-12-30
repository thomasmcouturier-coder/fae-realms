extends LightMember
## A ring that walking seeds tread around one flower. Lightning turns it into an altar.
## WalkingSeeds decides who belongs to it; this node only remembers and draws.

const WingPattern := preload("res://creatures/wing_pattern.gd")
const STORMS_TO_WAIT: int = 3
const MAX_STRENGTH: int = 3
## Three gifts close the stone circle.
const MAX_ARCHES: int = 3
## Wider than the circle that the seeds walk, and flattened like the ground.
const SIZE := Vector2(29, 21)
const HENGE_SIZE := Vector2(31, 21)
const MIN_ALTAR_DISTANCE: float = 216.0
const NEXUS_CENTER := Vector2(0, -55)
const NEXUS_RADIUS: float = 23.0
## Where the arches rise: first at the back, then front left and front right.
const ARCH_ANGLES: Array[float] = [PI * 1.5, PI * 0.83, PI * 0.17]

var flower: SacredPlant
var source_type: int = ResourcePickup.ResourceType.FLOWER_SEED
var source_links: Array[Vector2] = []
var anchor_detached: bool = false
var source_seed_returned: bool = false
## Storms that may still pass before an unstruck ring breaks up.
var storms_left: int = STORMS_TO_WAIT
## How often the sky has answered. Above zero the ring is a lasting altar.
var strength: int = 0
## Lightning has struck, and no seed has come back yet.
var answer_pending: bool = false
var answer_gifted: bool = false
## A drop of dew lies on the altar, waiting for the next storm.
var gift: bool = false
## Stone arches raised, one for every answered gift.
var arches: int = 0
var answered_strikes: int = 0
var nexus_open: bool = false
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


func answer(gift_waiting: bool = false, nexus_slot_available: bool = true) -> bool:
	if nexus_open:
		return false
	answer_pending = false
	answer_gifted = false
	if strength == 0:
		strength = 1
		answered_strikes = 1
		queue_redraw()
		return true
	if gift_waiting:
		if strength < MAX_STRENGTH:
			answered_strikes = maxi(answered_strikes, strength) + 1
			strength = mini(answered_strikes, MAX_STRENGTH)
			queue_redraw()
			return true
		return false
	if strength >= MAX_STRENGTH and arches >= MAX_ARCHES:
		if not nexus_slot_available:
			return false
		answered_strikes = MAX_STRENGTH + 1
		nexus_open = true
		queue_redraw()
		return true
	return false


## Whether a spot is on the altar, for leaving a gift.
func covers(spot: Vector2) -> bool:
	var offset := spot - global_position
	return (offset / HENGE_SIZE).length() <= 1.0 or (
		nexus_open and absf(offset.x) <= 44.0 and offset.y >= -126.0 and offset.y <= 17.0
	)


func is_altar_click(spot: Vector2) -> bool:
	return is_lasting() and covers(spot) and not is_flower_click(spot)


func is_flower_click(spot: Vector2) -> bool:
	if nexus_open or not is_instance_valid(flower) or flower.is_queued_for_deletion():
		return false
	var sprite := flower.get_node_or_null("Plant/PlantSprite") as Sprite2D
	return flower.global_position.distance_to(spot) <= 24.0 or (
		sprite != null and sprite.get_rect().has_point(sprite.to_local(spot))
	)


func remember_links(neighbours: Array[SacredPlant]) -> void:
	source_links.clear()
	for neighbour in neighbours:
		if is_instance_valid(neighbour) and not neighbour.is_queued_for_deletion():
			source_links.append(neighbour.global_position - global_position)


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
	if nexus_open:
		_draw_nexus()
		return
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
func _draw_nexus() -> void:
	var center := NEXUS_CENTER
	draw_circle(center, 47.0, Color(1.0, 0.73, 0.36, 0.035))
	draw_circle(center, 40.0, Color(1.0, 0.79, 0.46, 0.045))

	var ground := PackedVector2Array()
	for step in range(49):
		var angle := TAU * step / 48.0
		ground.append(Vector2(cos(angle) * 41.0, sin(angle) * 14.0))
	draw_colored_polygon(ground, Color(0.18, 0.29, 0.27))
	ground.append(ground[0])
	draw_polyline(ground, Color(0.68, 0.68, 0.63, 0.92), 2.0, true)

	draw_circle(center, NEXUS_RADIUS + 2.0, Color(1.0, 0.69, 0.34, 0.32))
	draw_circle(center, NEXUS_RADIUS, Color(0.045, 0.075, 0.14, 0.98))
	_draw_nexus_horizon(center, NEXUS_RADIUS)
	for star in [Vector2(-10, -9), Vector2(7, -15), Vector2(13, -2), Vector2(-14, 4), Vector2(7, 9)]:
		draw_circle(center + star, 1.1, Color(0.95, 0.9, 0.76, 0.9))
	draw_polyline(PackedVector2Array([
		center + Vector2(-3, -22), center + Vector2(2, -16),
		center + Vector2(-4, -8), center + Vector2(4, -2),
	]), Color(1.0, 0.86, 0.59, 0.88), 1.8, true)

	_draw_circle_outline(center, 27.0, Color(1.0, 0.77, 0.4, 0.78), 1.8)
	_draw_circle_outline(center, 30.0, Color(1.0, 0.84, 0.57, 0.4), 1.0)

	var outer_arch := PackedVector2Array()
	var inner_arch := PackedVector2Array()
	for step in range(25):
		var angle := PI + PI * step / 24.0
		outer_arch.append(center + Vector2.from_angle(angle) * 38.0)
		inner_arch.append(center + Vector2.from_angle(angle) * 32.0)
	var stone_arch := outer_arch.duplicate()
	for index in range(inner_arch.size() - 1, -1, -1):
		stone_arch.append(inner_arch[index])
	draw_colored_polygon(stone_arch, Color(0.37, 0.44, 0.43))
	draw_polyline(outer_arch, Color(0.73, 0.75, 0.69, 0.94), 2.2, false)
	draw_polyline(inner_arch, Color(0.63, 0.66, 0.63, 0.88), 1.4, false)

	var left_stone := PackedVector2Array([
		Vector2(-42, 1), Vector2(-44, -56), Vector2(-39, -64),
		Vector2(-33, -62), Vector2(-30, -4), Vector2(-35, 4),
	])
	var right_stone := PackedVector2Array()
	for point in left_stone:
		right_stone.append(Vector2(-point.x, point.y))
	draw_colored_polygon(left_stone, Color(0.34, 0.41, 0.4))
	draw_colored_polygon(right_stone, Color(0.4, 0.46, 0.44))
	draw_polyline(left_stone, Color(0.7, 0.73, 0.68, 0.92), 1.6, true)
	draw_polyline(right_stone, Color(0.77, 0.77, 0.7, 0.92), 1.6, true)

	var sigil_numbers := WingPattern.numbers(source_type, source_links, strength, answered_strikes)
	var sigil_color := WingPattern.color(sigil_numbers).lightened(0.3)
	var flower_mark := Vector2(-36.5, -38.0)
	for petal in range(5):
		var angle := TAU * petal / 5.0 - PI * 0.5
		draw_circle(flower_mark + Vector2.from_angle(angle) * 1.7, 1.0, Color(sigil_color, 0.88))
	draw_circle(flower_mark, 0.9, Color(1.0, 0.9, 0.68, 0.95))
	var marks := WingPattern.points(sigil_numbers, 18)
	var rune_path := PackedVector2Array()
	for index in range(0, marks.size(), 2):
		rune_path.append(Vector2(37.0 + marks[index].x * 2.7, -39.0 + marks[index].y * 6.0))
	draw_polyline(rune_path, Color(sigil_color, 0.7), 0.8, false)
	for point in rune_path:
		draw_circle(point, 0.65, Color(sigil_color, 0.9))

	draw_polyline(PackedVector2Array([
		Vector2(-2, -120), Vector2(3, -111), Vector2(-4, -103),
		Vector2(2, -96), Vector2(0, -93),
	]), Color(1.0, 0.86, 0.62, 0.92), 1.8, true)
	draw_polyline(PackedVector2Array([
		Vector2(-4, -103), Vector2(-12, -100), Vector2(-15, -94),
	]), Color(0.8, 0.88, 0.81, 0.76), 1.1, true)
	draw_polyline(PackedVector2Array([
		Vector2(-4, -103), Vector2(7, -108), Vector2(12, -103),
	]), Color(0.8, 0.88, 0.81, 0.76), 1.1, true)
	draw_circle(Vector2(0, -93), 2.2, Color(1.0, 0.95, 0.77, 0.96))

	for side in [-1.0, 1.0]:
		draw_polyline(PackedVector2Array([
			Vector2(side * 36, -62), Vector2(side * 34, -60),
			Vector2(side * 36, -57), Vector2(side * 39, -59),
		]), Color(0.96, 0.79, 0.48, 0.9), 1.4, true)
	for index in range(9):
		var angle := PI + PI * (index + 1) / 10.0
		var pebble := Vector2(cos(angle) * 35.0, sin(angle) * 11.0 + 1.0)
		draw_circle(pebble, 2.0 + (index % 2) * 0.5, Color(0.74, 0.69, 0.63, 0.92))


func _draw_nexus_horizon(center: Vector2, radius: float) -> void:
	var horizon := PackedVector2Array()
	var lower_edge := PackedVector2Array()
	for step in range(25):
		var progress := float(step) / 24.0
		var x := lerpf(-radius, radius, progress)
		var edge_y := sqrt(maxf(0.0, radius * radius - x * x))
		var wave := sin(progress * TAU * 1.5) * 0.08
		horizon.append(center + Vector2(x, edge_y * (0.44 + wave)))
		lower_edge.append(center + Vector2(x, edge_y))
	var landscape := horizon.duplicate()
	for index in range(lower_edge.size() - 1, -1, -1):
		landscape.append(lower_edge[index])
	draw_colored_polygon(landscape, Color(0.19, 0.33, 0.38, 0.96))
	draw_polyline(horizon, Color(0.66, 0.78, 0.76, 0.86), 1.2, true)


func _draw_circle_outline(center: Vector2, radius: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for step in range(49):
		points.append(center + Vector2.from_angle(TAU * step / 48.0) * radius)
	draw_polyline(points, color, width, true)


func _draw_front() -> void:
	if nexus_open:
		return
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
