class_name SacredPlant
extends Node2D

@export var water_reach: float = 160.0

@onready var _light: Sprite2D = $Light

var _pond: Area2D
var _phase: float = 0.0


func set_pond(pond: Area2D) -> void:
	_pond = pond
	print("MAGIC DEBUG: plant=", global_position, " pond=", pond.global_position, " distance=", global_position.distance_to(pond.global_position), " reach=", water_reach, " texture=", _light.texture, " scale=", _light.scale)

func _process(delta: float) -> void:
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
