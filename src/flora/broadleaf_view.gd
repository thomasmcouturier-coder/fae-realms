class_name BroadleafView
extends Node2D

const CROWN := preload("res://art/flora/crown.png")
const TRUNK := preload("res://art/flora/trunk.png")
const ROOTS := preload("res://art/flora/roots.png")
const VINE := preload("res://art/flora/vine.png")
const HOLLOW := preload("res://art/flora/hollow.png")
const EYES := preload("res://art/flora/eyes.png")
const BUD := preload("res://art/flora/crystal.png")
const SAPLING := preload("res://art/materials/sapling.png")

var mature := false
var facing := Vector2.ZERO
var _id: String
var _phase: float
var _anchor: Vector2
var _reach: Vector2
var _lean: float
var _width: float
var _sway: float
var _blink: bool
var _previous: float
var _growth: float
var _shown: float


func sync(plant: GardenModel.Plant, snap: bool) -> void:
	_id = plant.id
	_phase = (plant.variation_seed % 251) * 0.39
	mature = plant.lifecycle.is_mature()
	_previous = _growth
	_growth = float(plant.lifecycle.growth_steps) / PlantLifecycle.MATURITY_STEPS
	if snap:
		_previous = _growth


## Only the crown, fork and spreading tips respond. The root origin stays fixed.
func adapt(shore: Vector2, trees: Array[BroadleafView]) -> void:
	_anchor = shore
	facing = position.direction_to(shore)
	var distance := position.distance_to(shore)
	var nearby := 1.0 - smoothstep(80.0, 210.0, distance)
	var space := 0.0
	for other in trees:
		if other != self and other.mature:
			var gap := position - other.position
			space += gap.normalized().x * (1.0 - smoothstep(64.0, 165.0, gap.length()))
	_lean = 21.0 * facing.x * nearby + 5.0 * sin(_phase) + 13.0 * clampf(space, -1, 1)
	_width = 1.0 + 0.045 * cos(_phase)
	_reach = facing * minf(distance - 9.0, lerpf(32.0, 62.0, nearby))


func projection() -> Dictionary:
	return {"id": _id, "anchor": _anchor, "facing": facing, "distance": position.distance_to(_anchor),
		"lean": _lean, "width": _width, "silhouette": CROWN}


func attachment(kind: String) -> Vector2:
	return Vector2(-37, -16) if kind == "broadleaf" else Vector2(20, -12)


func present(time: float, fraction: float) -> void:
	_shown = lerpf(_previous, _growth, fraction)
	_sway = sin(time * 1.18 + _phase)
	_blink = fposmod(time + _phase, 9.7 + sin(_phase)) < 0.19
	queue_redraw()


func hit_at(point: Vector2) -> bool:
	if _shown < 0.14:
		return Rect2(-12, -30, 24, 34).has_point(point)
	var local := point / lerpf(0.15, 1.0, _shown)
	var crown := (local - Vector2(_lean + _sway, -169)) / Vector2(73 * _width, 57)
	var trunk := Geometry2D.get_closest_point_to_segment(local, Vector2.ZERO, Vector2(_lean, -121))
	return crown.length_squared() <= 1.0 or local.distance_to(trunk) < 19.0


func _draw() -> void:
	var size := lerpf(0.15, 1.0, _shown)
	draw_set_transform(Vector2.ZERO, 0, Vector2(size, size * 0.25))
	draw_circle(Vector2.ZERO, 70, Color("10252f54"))
	draw_circle(Vector2.ZERO, 45, Color("17222c55"))
	draw_set_transform(Vector2.ZERO)
	if _shown < 0.14:
		var height := 30 + 90 * _shown
		draw_texture_rect(SAPLING, Rect2(-height * 0.4, -height, height * 0.8, height), false)
		return
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * size)
	_draw_feeders()
	draw_texture_rect(ROOTS, Rect2(-50, -32, 90, 40), false)
	# Shear increases from zero at the joint above the roots to full reach at the fork.
	var fork := Transform2D(Vector2.RIGHT, Vector2(-_lean / 100.0, 1), Vector2(0, -30))
	draw_set_transform_matrix(fork.scaled(Vector2.ONE * size))
	draw_texture_rect(TRUNK, Rect2(-50, -103, 90, 104), false)
	var hollow := Rect2(-6.5, -37, 15.5, 26.5)
	draw_texture_rect(HOLLOW, hollow, false)
	if mature and not _blink:
		draw_texture_rect(EYES, hollow, false)
	draw_set_transform(Vector2(_lean, -112) * size, 0, Vector2.ONE * size)
	for side: int in [-1, 1]:
		var start := Vector2(51 * side, -6)
		var length := 51 + side * 6 + 5 * sin(_phase)
		var swing := _sway * 2.2
		draw_texture_rect(VINE, Rect2(start.x - 9 + swing, start.y, 18, length), false)
		_bud(start + Vector2(swing + 1, length))
		var loop := PackedVector2Array()
		for i in 19:
			var t := i / 18.0
			loop.append(Vector2((15 + 30 * t) * side, -6 + 34 * sin(t * PI) + swing))
		draw_polyline(loop, Color("344535"), 3, true)
		draw_polyline(loop, Color("a4ba74"), 1, true)
		_bud(loop[9])
	draw_texture_rect(CROWN, Rect2(-81 * _width + _sway, -119, 158 * _width, 124), false)


func _draw_feeders() -> void:
	for side: int in [-1, 1]:
		var end := _reach.rotated(0.35 * side) * (0.88 + side * 0.10)
		var start := Vector2(side * 13, -12)
		var path := PackedVector2Array()
		for i in 17:
			var t := i / 16.0
			path.append(start.bezier_interpolate(start + Vector2(side * 2, 25),
				end - Vector2(side * 19, 6), end, t))
		draw_polyline(path, Color("3b3035"), 6, true)
		draw_polyline(path, Color("926653"), 3.5, true)
		for i in [6, 9, 10]:
			draw_circle(path[i] + Vector2(-2, -2), 2.4, Color("668149"))
		_bud(end)


func _bud(center: Vector2) -> void:
	draw_texture_rect(BUD, Rect2(center - Vector2(5, 7), Vector2(10, 14)), false)
