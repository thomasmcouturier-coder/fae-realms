class_name FlowerView
extends Node2D

const RED := preload("res://art/flora/red.png")
const PETALS := preload("res://art/flora/petals.png")
const MOONBELL := preload("res://art/flora/moonbell.png")

const RED_SEED := Vector2(23, -28)

var _bell := false
var _phase := 0.0
var _previous := Vector2.ZERO
var _current := Vector2.ZERO
var _stem := Transform2D.IDENTITY
var shown_charge := 0.0


func sync(plant: GardenModel.Plant, snap: bool) -> void:
	_bell = plant.kind == "moonbell"
	_phase = (plant.variation_seed % 127) * 0.37
	_previous = _current
	_current = Vector2(plant.lifecycle.growth_steps, plant.charge)
	if snap:
		_previous = _current


func present(time: float, fraction: float) -> void:
	var shown := _previous.lerp(_current, fraction)
	shown_charge = shown.y
	var growth := lerpf(0.24, 1.0, shown.x / PlantLifecycle.MATURITY_STEPS)
	var lean := 0.033 * sin(_phase + time * 1.6) + 0.038 * cos(_phase)
	_stem = Transform2D(lean, Vector2.ONE * growth, 0.0, Vector2.ZERO)
	queue_redraw()


func attachment(kind: String) -> Vector2:
	return _stem * resting_offset(kind)


func resting_offset(kind: String) -> Vector2:
	if kind == "dew":
		return Vector2(-13, -19)
	if kind == "moonbell" and not _bell:
		return Vector2(-21, -36)
	return Vector2(27, -22) if _bell else RED_SEED


func hit_at(point: Vector2) -> bool:
	var local := _stem.affine_inverse() * point
	var head := Vector2(9, -40) if _bell else Vector2(4, -44)
	return point.length() <= 10.0 or local.distance_to(head) <= 20.0 or (
		absf(local.x) <= 8.0 and local.y >= -42.0 and local.y <= 0.0
	)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 16, Color("19363365"))
	draw_set_transform_matrix(_stem)
	if not _bell:
		var rect := Rect2(-19, -62, 44, 62)
		draw_texture_rect(RED, rect, false)
		draw_texture_rect(PETALS, rect, false, Color(1.28, 1.38, 1.05, 0.7 * shown_charge))
		_draw_cradle()
		return
	draw_texture_rect(MOONBELL, Rect2(-18, -59, 49, 59), false)
	var base := Vector2(0, -8)
	var tip := Vector2(40, -17)
	var curve := PackedVector2Array([base, tip + Vector2(-24, 4), tip + Vector2(-14, 3),
		tip + Vector2(-6, 4), tip, tip + Vector2(-5, 8), tip + Vector2(-13, 12),
		tip + Vector2(-23, 12), base + Vector2(0, 3)])
	draw_colored_polygon(curve, Color("84b96b"))
	curve.append(base)
	draw_polyline(curve, Color("304136"), 1.5, true)
	draw_line(base, tip + Vector2(-6, 5), Color("465e3a"), 1.0, true)


func _draw_cradle() -> void:
	# The leaf wraps across the stalk, then folds up around the seed.
	draw_set_transform_matrix(_stem.translated_local(RED_SEED))
	var leaf := PackedVector2Array([Vector2(-28, 6), Vector2(-24, 8), Vector2(-20, 8),
		Vector2(-13, 6), Vector2(-10, 4), Vector2(-8, 0), Vector2(-4, 4),
		Vector2(1, 6), Vector2(6, 3), Vector2(9, -2), Vector2(8, 4), Vector2(5, 8),
		Vector2(0, 10), Vector2(-5, 10), Vector2(-11, 9), Vector2(-20, 12),
		Vector2(-25, 11), Vector2(-28, 8), Vector2(-28, 6)])
	draw_colored_polygon(leaf, Color("83a076"))
	draw_polyline(leaf, Color("405442"), 1.1, true)
	draw_polyline(PackedVector2Array([Vector2(-24, 10), Vector2(-19, 10), Vector2(-12, 8),
		Vector2(-5, 8), Vector2(2, 7), Vector2(6, 4)]), Color("b1c68e"), 1, true)
