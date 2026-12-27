class_name SacredPlant
extends Node2D

@export var water_reach: float = 160.0

@onready var _light: Sprite2D = $Light
@onready var _flower: Sprite2D = $Plant/PlantSprite
@onready var _normal_color: Color = _flower.modulate

var _pond: Area2D
var _phase: float = 0.0
var _water_reach_shape := CircleShape2D.new()
var is_mature: bool = true


func set_pond(pond: Area2D) -> void:
	_pond = pond


func _process(delta: float) -> void:
	var shaded := false
	for node in get_tree().get_nodes_in_group("shade_trees"):
		if node is SanctuaryTree and global_position.distance_to(node.global_position) <= node.shade_radius:
			shaded = true
			break
	_flower.modulate = _normal_color * Color(0.55, 0.75, 1.0) if shaded else _normal_color

	if not is_mature or not is_instance_valid(_pond):
		_light.visible = false
		return

	var near_water := _is_near_water()
	_light.visible = near_water

	if not near_water:
		return

	_phase = fposmod(_phase + delta * 0.5, 2.0)
	var progress := _phase if _phase <= 1.0 else 2.0 - _phase

	var start := global_position + Vector2(0, -35)
	var destination := _pond.global_position + Vector2(0, -35)
	_light.global_position = start.lerp(destination, progress)


func _is_near_water() -> bool:
	if water_reach <= 0.0:
		push_error("The flower's water reach must be greater than zero.")
		_pond = null
		return false

	_water_reach_shape.radius = water_reach
	var reach_transform := Transform2D(0.0, global_position)
	var has_water_shape := false
	for owner_id in _pond.get_shape_owners():
		if _pond.is_shape_owner_disabled(owner_id):
			continue
		var water_transform := _pond.global_transform * _pond.shape_owner_get_transform(owner_id)
		for index in range(_pond.shape_owner_get_shape_count(owner_id)):
			has_water_shape = true
			var shape := _pond.shape_owner_get_shape(owner_id, index)
			if _water_reach_shape.collide(reach_transform, shape, water_transform):
				return true

	if not has_water_shape:
		push_error("Pond needs an enabled collision shape or collision polygon.")
		_pond = null
	return false
