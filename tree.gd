class_name SanctuaryTree
extends Node2D

@export var shade_radius: float = 160.0

var is_mature: bool = true


func _ready() -> void:
	if is_mature:
		add_to_group("shade_trees")
