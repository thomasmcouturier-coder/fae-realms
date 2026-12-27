class_name SacredPlant
extends Node2D

@export var seed_type: ResourcePickup.ResourceType = ResourcePickup.ResourceType.FLOWER_SEED
## How far this kind of flower can send a thread of light to its own kind.
@export var connection_reach: float = 140.0
@export var light_color: Color = Color(1.0, 0.82, 0.4)
@export var light_texture: Texture2D
## A triangle of these flowers gives a moonbell seed, and the ground hints at the third spot.
@export var gives_moon_seed: bool = false

@onready var _stem: Node2D = $Plant
@onready var _flower: Sprite2D = $Plant/PlantSprite
@onready var _normal_color: Color = _flower.modulate
@onready var _sway_time: float = randf() * TAU

var is_mature: bool = true


func _process(delta: float) -> void:
	_sway_time += delta
	_stem.rotation = sin(_sway_time * 1.3) * 0.05

	var shaded := false
	for node in get_tree().get_nodes_in_group("shade_trees"):
		if node is SanctuaryTree and global_position.distance_to(node.global_position) <= node.shade_radius:
			shaded = true
			break
	_flower.modulate = _normal_color * Color(0.55, 0.75, 1.0) if shaded else _normal_color
