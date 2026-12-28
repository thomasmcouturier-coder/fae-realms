class_name ResourcePickup
extends Area2D

enum ResourceType { FLOWER_SEED, TREE_SAPLING, MOON_SEED, TWILIGHT_DEW, WOODLAND_SEED, PINE_SAPLING, AFTERGLOW }

## The scene node that shows each kind of pickup.
const SPRITE_NAMES: Dictionary[int, String] = {
	ResourceType.FLOWER_SEED: "SeedSprite",
	ResourceType.TREE_SAPLING: "SaplingSprite",
	ResourceType.MOON_SEED: "MoonSeedSprite",
	ResourceType.TWILIGHT_DEW: "DewSprite",
	ResourceType.WOODLAND_SEED: "WoodlandSeedSprite",
	ResourceType.PINE_SAPLING: "PineSaplingSprite",
	ResourceType.AFTERGLOW: "AfterglowSprite",
}

signal fairy_entered_pickup(pickup: ResourcePickup)

@export var resource_type: ResourceType = ResourceType.FLOWER_SEED

var walking: bool = false
var spark_origin: Variant = null
var _walk_time: float = 0.0
var _walking_art: Node2D


func _ready() -> void:
	add_to_group("resource_pickups")
	_walking_art = Node2D.new()
	_walking_art.draw.connect(_draw_walking)
	add_child(_walking_art)
	if resource_type == ResourceType.AFTERGLOW:
		var sparkle := Node2D.new()
		sparkle.z_index = 6
		sparkle.draw.connect(_draw_sparkle.bind(sparkle))
		add_child(sparkle)
		_sparkle_art = sparkle


var _sparkle_art: Node2D
var _spark_phase: float = randf() * TAU


func set_spark_origin(origin: Vector2) -> void:
	spark_origin = origin
	$AfterglowSprite.visible = false


func _on_body_entered(body: Node2D) -> void:
	if body is Fairy:
		fairy_entered_pickup.emit(self)


func _process(delta: float) -> void:
	if walking or spark_origin != null:
		_walk_time += delta
	if walking and Engine.get_process_frames() % 2 == 0:
		_walking_art.queue_redraw()
	if spark_origin != null and _sparkle_art != null:
		_sparkle_art.queue_redraw()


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


func _draw_sparkle(canvas: Node2D) -> void:
	if spark_origin == null:
		return
	var origin: Vector2 = canvas.to_local(spark_origin)
	canvas.draw_circle(Vector2.ZERO, 3.0, Color(1.0, 0.88, 0.56, 0.3 + 0.15 * sin(_walk_time * 0.8 + _spark_phase)))
	# A few motes wander slowly through the crown on their own uneven paths and
	# fade in and out, so several sparks never line up into a fixed ring.
	for index in range(3):
		var phase := _spark_phase + index * 2.1
		var drift := Vector2(sin(_walk_time * (0.13 + index * 0.04) + phase) * 38.0, -72.0 + sin(_walk_time * (0.09 + index * 0.03) + phase * 1.7) * 30.0)
		var breath := maxf(0.0, sin(_walk_time * (0.35 + index * 0.07) + phase))
		canvas.draw_circle(origin + drift, 1.6 + breath, Color(1.0, 0.9, 0.65, breath * 0.6))
