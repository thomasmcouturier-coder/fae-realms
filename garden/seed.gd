class_name ResourcePickup
extends Area2D

## RETIRED_AFTERGLOW keeps its number so that older saves can still be read.
enum ResourceType { FLOWER_SEED, TREE_SAPLING, MOON_SEED, TWILIGHT_DEW, WOODLAND_SEED, PINE_SAPLING, RETIRED_AFTERGLOW, FULGURITE }

## The scene node that shows each kind of pickup.
const SPRITE_NAMES: Dictionary[int, String] = {
	ResourceType.FLOWER_SEED: "SeedSprite",
	ResourceType.TREE_SAPLING: "SaplingSprite",
	ResourceType.MOON_SEED: "MoonSeedSprite",
	ResourceType.TWILIGHT_DEW: "DewSprite",
	ResourceType.WOODLAND_SEED: "WoodlandSeedSprite",
	ResourceType.PINE_SAPLING: "PineSaplingSprite",
	ResourceType.FULGURITE: "FulguriteSprite",
}

signal fairy_entered_pickup(pickup: ResourcePickup)

@export var resource_type: ResourceType = ResourceType.FLOWER_SEED

var walking: bool = false
var _walk_time: float = 0.0
var _walking_art: Node2D


func _ready() -> void:
	add_to_group("resource_pickups")
	_walking_art = Node2D.new()
	_walking_art.draw.connect(_draw_walking)
	add_child(_walking_art)


func _on_body_entered(body: Node2D) -> void:
	if body is Fairy:
		fairy_entered_pickup.emit(self)


func _process(delta: float) -> void:
	if walking:
		_walk_time += delta
		if Engine.get_process_frames() % 2 == 0:
			_walking_art.queue_redraw()


func _draw_walking() -> void:
	if not walking:
		return
	var step := sin(_walk_time * 8.0) * 2.5
	var leg := Color(0.32, 0.27, 0.24)
	_walking_art.draw_line(Vector2(-3, 0), Vector2(-4 + step * 0.5, 3), leg, 3.5, true)
	_walking_art.draw_line(Vector2(-4 + step * 0.5, 3), Vector2(-5 + step, 6), leg, 1.7, true)
	_walking_art.draw_line(Vector2(3, 0), Vector2(4 - step * 0.5, 3), leg, 3.5, true)
	_walking_art.draw_line(Vector2(4 - step * 0.5, 3), Vector2(5 - step, 6), leg, 1.7, true)
	var glance := signf(sin(_walk_time * 1.7)) * 0.7
	for x in [-2.4, 2.4]:
		_walking_art.draw_circle(Vector2(x, -5), 2.0, Color(0.96, 0.92, 0.77))
		_walking_art.draw_circle(Vector2(x + glance, -5), 0.9, Color(0.17, 0.16, 0.2))
