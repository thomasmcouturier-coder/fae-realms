class_name SacredPlant
extends Node2D

@export var seed_type: ResourcePickup.ResourceType = ResourcePickup.ResourceType.FLOWER_SEED
## How far this kind of flower can send a thread of light to its own kind.
@export var connection_reach: float = 140.0
@export var light_color: Color = Color(1.0, 0.82, 0.4)
@export var light_texture: Texture2D
## A triangle of these flowers gives a moonbell seed, and the ground hints at the third spot.
@export var gives_moon_seed: bool = false
## Main colour of the petals. Linked flowers of other kinds borrow some of it.
@export var petal_color: Color = Color(0.85, 0.28, 0.28)
## The mood this flower brings to a ring around the pond: 0 is moonlit, 1 is sunlit.
@export_range(0.0, 1.0, 0.05) var pond_warmth: float = 1.0

@onready var _stem: Node2D = $Plant
@onready var _flower: Sprite2D = $Plant/PlantSprite
@onready var _normal_color: Color = _flower.modulate
@onready var _sway_time: float = randf() * TAU

const PETAL_SHADER: Shader = preload("res://petal_blend.gdshader")

var is_mature: bool = true
var borrowed_amount: float = 0.0
## Lightning that reaches this flower from an awake tree, from 0 to 1.
var charge: float = 0.0
## Water from the pond network or rain, from 0 to 1.
var water: float = 0.0
var _shown_charge: float = 0.0
var _shown_water: float = 0.0
var _company_scale: float = 1.0
var _company_lean: float = 0.0
var _shown_amount: float = 0.0
var _shown_scale: float = 1.0
var _shown_lean: float = 0.0
var _petals: ShaderMaterial
var _droplets: Node2D
var _full_sprite_scale: Vector2


func _ready() -> void:
	_full_sprite_scale = _flower.scale
	_droplets = Node2D.new()
	_droplets.draw.connect(_draw_droplets)
	_stem.add_child(_droplets)
	_petals = ShaderMaterial.new()
	_petals.shader = PETAL_SHADER
	_petals.set_shader_parameter("petal_color", petal_color)
	_flower.material = _petals


## Linked flowers are company: they make each other taller, lean together and share colour.
func set_company(neighbours: Array[SacredPlant]) -> void:
	var sum := Color(0, 0, 0)
	var different := 0
	var direction := 0.0
	for other in neighbours:
		direction += signf(other.global_position.x - global_position.x)
		if other.seed_type != seed_type:
			sum += other.petal_color
			different += 1
	_company_scale = 1.0 + 0.05 * mini(neighbours.size(), 3)
	_company_lean = 0.07 * direction / maxi(1, neighbours.size())
	borrowed_amount = [0.0, 0.22, 0.32][mini(different, 2)]
	if different > 0:
		_petals.set_shader_parameter("borrowed_color", sum / different)


func _process(delta: float) -> void:
	_sway_time += delta
	_shown_amount = move_toward(_shown_amount, borrowed_amount, delta * 0.15)
	_shown_scale = move_toward(_shown_scale, _company_scale, delta * 0.04)
	_shown_lean = move_toward(_shown_lean, _company_lean, delta * 0.03)
	_shown_water = move_toward(_shown_water, water, delta * 0.15)
	_petals.set_shader_parameter("amount", _shown_amount)
	_stem.scale = Vector2.ONE * _shown_scale * (1.0 + 0.06 * _shown_water)
	_stem.rotation = _shown_lean + sin(_sway_time * 1.3) * 0.05

	var shaded := false
	for node in get_tree().get_nodes_in_group("shade_trees"):
		if node is SanctuaryTree and global_position.distance_to(node.global_position) <= node.shade_radius:
			shaded = true
			break
	_shown_charge = move_toward(_shown_charge, charge, delta * 0.5)
	var shine := 1.0 + _shown_charge * (0.3 + 0.12 * sin(_sway_time * 1.7))
	var tint := _normal_color * Color(0.55, 0.75, 1.0) if shaded else _normal_color
	_flower.modulate = Color(tint.r * shine, tint.g * shine, tint.b * shine, tint.a)
	_droplets.queue_redraw()


func _draw_droplets() -> void:
	if _shown_water <= 0.01:
		return
	var growth := _flower.scale.x / _full_sprite_scale.x
	for offset in [Vector2(-7, 8), Vector2(8, 12)]:
		var center: Vector2 = _flower.position + offset * growth
		var size := 2.8 * growth
		var shape := PackedVector2Array([
			center + Vector2(0, -size * 1.4),
			center + Vector2(size * 0.8, 0),
			center + Vector2(size * 0.7, size * 0.7),
			center + Vector2(0, size),
			center + Vector2(-size * 0.7, size * 0.7),
			center + Vector2(-size * 0.8, 0),
		])
		_droplets.draw_colored_polygon(shape, Color(0.67, 0.88, 0.95, 0.85 * _shown_water))
		_droplets.draw_circle(center + Vector2(-size * 0.25, 0), size * 0.2, Color(1, 1, 1, _shown_water))
