class_name PineView
extends Node2D
## Passive conifer. Its trunk blocks visitors, its needles shelter the forest floor.

const TREE := preload("res://placeholder_art/tree_art/pine_full_young.png")
const SAPLING := preload("res://placeholder_art/pine_sapling.svg")

var _growth := 0.0
var _previous := 0.0
var _height := 30.0
var _full_height := 158.0


func sync(plant: GardenModel.Plant, snap: bool) -> void:
	_previous = _growth
	_growth = float(plant.lifecycle.growth_steps) / PlantLifecycle.MATURITY_STEPS
	_full_height = 150.0 + plant.variation_seed % 24
	if snap:
		_previous = _growth


func present(fraction: float) -> void:
	var height := lerpf(30.0, _full_height, lerpf(_previous, _growth, fraction))
	if height != _height:
		_height = height
		queue_redraw()


func attachment(kind: String) -> Vector2:
	return Vector2(-38, -17) if kind == "pine" else Vector2(20, -12)


func hit_at(point: Vector2) -> bool:
	var depth := -point.y / _height
	return depth >= -0.04 and depth <= 1.0 and absf(point.x) <= (
		13.0 if depth < 0.23 else (1.0 - depth) * _height * 0.37 + 5.0)


func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.27))
	draw_circle(Vector2.ZERO, _height * 0.35, Color("0b222844"), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	# The painted crown starts a quarter of the way down the plate.
	var size := Vector2(1.07, 1.33) * _height
	draw_texture_rect(TREE, Rect2(Vector2(-size.x * 0.5, -size.y + 3), size), false)
