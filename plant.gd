class_name SacredPlant
extends Node2D

@export var water_reach: float = 160.0

@onready var _light: Sprite2D = $Light
@onready var _flower: Sprite2D = $Plant/PlantSprite
@onready var _normal_color: Color = _flower.modulate

var _pond: Area2D
var _phase: float = 0.0


func set_pond(pond: Area2D) -> void:
	_pond = pond


func _process(delta: float) -> void:
	var shaded := false
	for node in get_tree().get_nodes_in_group("shade_trees"):
		if node is SanctuaryTree and global_position.distance_to(node.global_position) <= node.shade_radius:
			shaded = true
			break
	_flower.modulate = _normal_color * Color(0.55, 0.75, 1.0) if shaded else _normal_color

	if not is_instance_valid(_pond):
		_light.visible = false
		return

	var near_water := global_position.distance_to(_pond.global_position) <= water_reach
	_light.visible = near_water

	if not near_water:
		return

	_phase = fposmod(_phase + delta * 0.5, 2.0)
	var progress := _phase if _phase <= 1.0 else 2.0 - _phase

	var start := global_position + Vector2(0, -35)
	var destination := _pond.global_position + Vector2(0, -35)
	_light.global_position = start.lerp(destination, progress)
