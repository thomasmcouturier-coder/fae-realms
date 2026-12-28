class_name ResourcePickup
extends Area2D

enum ResourceType { FLOWER_SEED, TREE_SAPLING, MOON_SEED, TWILIGHT_DEW, WOODLAND_SEED }

signal fairy_entered_pickup(pickup: ResourcePickup)

@export var resource_type: ResourceType = ResourceType.FLOWER_SEED


func _ready() -> void:
	add_to_group("resource_pickups")


func _on_body_entered(body: Node2D) -> void:
	if body is Fairy:
		fairy_entered_pickup.emit(self)
