class_name SacredPlant
extends Node2D

@export var seed_type: ResourcePickup.ResourceType = ResourcePickup.ResourceType.FLOWER_SEED
## How far this kind of flower can send a thread of light to its own kind.
@export var connection_reach: float = 140.0
@export var light_color: Color = Color(1.0, 0.82, 0.4)
@export var light_texture: Texture2D
## A triangle of these flowers gives a moonbell seed, and the ground hints at the third spot.
@export var gives_moon_seed: bool = false
## Main colour of the petals.
@export var petal_color: Color = Color(0.85, 0.28, 0.28)
## An accent suited to neighbouring petals, rather than a full repaint.
@export var shared_petal_color: Color = Color(0.98, 0.3, 0.46)
## Colour sharing is mutual and separate from light-thread compatibility.
@export var color_partners: Array[ResourcePickup.ResourceType] = []
@export var petal_mask: Texture2D
## The mood this flower brings to a ring around the pond: 0 is moonlit, 1 is sunlit.
@export_range(0.0, 1.0, 0.05) var pond_warmth: float = 1.0

@onready var _stem: Node2D = $Plant
@onready var _flower: Sprite2D = $Plant/PlantSprite
@onready var _normal_color: Color = _flower.modulate
@onready var _sway_time: float = randf() * TAU

const PETAL_SHADER: Shader = preload("res://petal_blend.gdshader")
const CHARGED_RED: Texture2D = preload("res://placeholder_art/charged_red.svg")
const CHARGED_MOONBELL: Texture2D = preload("res://placeholder_art/charged_moonbell.svg")
const CHARGED_WOODLAND: Texture2D = preload("res://placeholder_art/charged_woodland.svg")
const MOTH_REST_TIME: float = 300.0

var is_mature: bool = true
var borrowed_amount: float = 0.0
var moth_rest_left: float = 0.0
## Lightning that reaches this flower from an awake tree, from 0 to 1.
var charge: float = 0.0:
	set(value):
		if charge > 0.05 and value <= 0.05:
			moth_rest_left = MOTH_REST_TIME
		charge = value
## Light that a lanternwing brought here, and the seconds it still lasts.
var carried_light: float = 0.0
var carried_left: float = 0.0
## Water from the pond network or rain, from 0 to 1.
var water: float = 0.0
var woodland_progress: float = 0.0
## Seconds that the Drizzelknot's rain still keeps this flower wet.
var drizzled_left: float = 0.0
var _shown_charge: float = 0.0
var _form_progress: float = 0.0
var _shown_water: float = 0.0
var _company_scale: float = 1.0
var _company_lean: float = 0.0
var _shown_amount: float = 0.0
var _borrowed_color: Color
var _shown_borrowed_color: Color
var _shown_scale: float = 1.0
var _shown_lean: float = 0.0
var _petals: ShaderMaterial
var _effects: Node2D
var _charged_form: Sprite2D
var _orbit: Node2D
## What the effects were last drawn from, so that they are only rebuilt on a change.
var _drawn_effects := Vector4.ZERO
var _full_sprite_scale: Vector2


func _ready() -> void:
	_full_sprite_scale = _flower.scale
	_effects = Node2D.new()
	_effects.draw.connect(_draw_effects)
	_stem.add_child(_effects)
	_charged_form = Sprite2D.new()
	match seed_type:
		ResourcePickup.ResourceType.MOON_SEED:
			_charged_form.texture = CHARGED_MOONBELL
		ResourcePickup.ResourceType.WOODLAND_SEED:
			_charged_form.texture = CHARGED_WOODLAND
		_:
			_charged_form.texture = CHARGED_RED
	_charged_form.offset.y = -_charged_form.texture.get_height() * 0.5
	_charged_form.hide()
	_stem.add_child(_charged_form)
	_orbit = Node2D.new()
	_orbit.draw.connect(_draw_orbit)
	_effects.add_child(_orbit)
	_petals = ShaderMaterial.new()
	_petals.shader = PETAL_SHADER
	_petals.set_shader_parameter("petal_mask", petal_mask)
	_borrowed_color = petal_color
	_shown_borrowed_color = petal_color
	_flower.material = _petals


## Linked flowers are company: they make each other taller, lean together and share colour.
func set_company(neighbours: Array[SacredPlant]) -> void:
	var nearest: SacredPlant
	var nearest_distance := INF
	var direction := 0.0
	for other in neighbours:
		direction += signf(other.global_position.x - global_position.x)
		if shares_color_with(other):
			var distance := global_position.distance_squared_to(other.global_position)
			if distance < nearest_distance or (distance == nearest_distance and nearest != null and other.seed_type < nearest.seed_type):
				nearest = other
				nearest_distance = distance
	_company_scale = 1.0 + 0.05 * mini(neighbours.size(), 3)
	_company_lean = 0.07 * direction / maxi(1, neighbours.size())
	borrowed_amount = 0.7 if nearest != null else 0.0
	if nearest != null:
		_borrowed_color = nearest.shared_petal_color


func shares_color_with(other: SacredPlant) -> bool:
	return (
		other != self and other.seed_type != seed_type
		and petal_mask != null and other.petal_mask != null
		and other.seed_type in color_partners and seed_type in other.color_partners
	)


func moisture() -> float:
	return maxf(water, 0.8 if drizzled_left > 0.0 else 0.0)


func is_shaded() -> bool:
	for node in get_tree().get_nodes_in_group("shade_trees"):
		if node is SanctuaryTree and global_position.distance_to(node.global_position) <= node.shade_radius:
			return true
	return false


func _process(delta: float) -> void:
	_sway_time += delta
	if charge <= 0.05 and _form_progress <= 0.0:
		moth_rest_left = maxf(0.0, moth_rest_left - delta)
	_shown_amount = move_toward(_shown_amount, borrowed_amount, delta * 0.25)
	_shown_borrowed_color = _shown_borrowed_color.lerp(_borrowed_color, minf(delta, 1.0))
	_shown_scale = move_toward(_shown_scale, _company_scale, delta * 0.04)
	_shown_lean = move_toward(_shown_lean, _company_lean, delta * 0.03)
	drizzled_left = maxf(0.0, drizzled_left - delta)
	_shown_water = move_toward(_shown_water, moisture(), delta * 0.15)
	_petals.set_shader_parameter("amount", _shown_amount)
	_petals.set_shader_parameter("borrowed_color", _shown_borrowed_color)
	_stem.rotation = _shown_lean + sin(_sway_time * 1.3) * 0.05 + sin(_sway_time * 0.35) * 0.07 * _shown_charge

	_shown_charge = move_toward(_shown_charge, charge, delta * 0.5)
	var charging := charge > 0.05
	_form_progress = move_toward(_form_progress, 1.0 if charging else 0.0, delta * 1.25)
	var transformed := _form_progress > 0.5
	var expansion := absf(_form_progress * 2.0 - 1.0)
	var height := maxf(0.001, ease(expansion, 0.55 if transformed == charging else 1.6))
	_stem.scale = Vector2(lerpf(0.45, 1.0, height), height) * _shown_scale * (1.0 + 0.06 * _shown_water)
	_flower.visible = _form_progress < 0.5
	_charged_form.visible = transformed
	var shine := 1.0 + _shown_charge * (0.3 + 0.12 * sin(_sway_time * 1.7))
	var shade := Color(0.72, 0.84, 1.0) if is_shaded() else Color.WHITE
	var tint := _normal_color * shade
	_flower.modulate = Color(tint.r * shine, tint.g * shine, tint.b * shine, tint.a)
	# Rounded, because tree charge fades a tiny amount every frame.
	var effects := Vector4(snappedf(_shown_water, 0.02), snappedf(_shown_charge, 0.02), _flower.scale.x, snappedf(woodland_progress, 0.005))
	if effects != _drawn_effects:
		_drawn_effects = effects
		_effects.queue_redraw()
		_orbit.queue_redraw()
	elif _shown_charge > 0.01 and Engine.get_process_frames() % 2 == 0:
		_orbit.queue_redraw()
	if transformed:
		_charged_form.scale = Vector2.ONE * (0.85 * _flower.scale.x / _full_sprite_scale.x)
		_charged_form.modulate = shade.lerp(shade * _shown_borrowed_color, _shown_amount * 0.22)


func _draw_effects() -> void:
	var growth := _flower.scale.x / _full_sprite_scale.x
	if woodland_progress > 0.0 and woodland_progress < 1.0:
		var bud := Vector2(-9, -16)
		var size := 2.0 + woodland_progress * 4.0
		_effects.draw_circle(bud, size + 1.0, Color(0.19, 0.35, 0.3))
		_effects.draw_circle(bud, size, Color(0.61, 0.84, 0.68))
		_effects.draw_circle(bud + Vector2(-1, -1), size * 0.3, Color(0.9, 0.97, 0.79))
	if _shown_water > 0.01:
		var damp_ground := PackedVector2Array()
		for index in range(24):
			var angle := TAU * index / 24.0
			damp_ground.append(Vector2(cos(angle) * 17.0, sin(angle) * 5.0) * growth)
		_effects.draw_colored_polygon(damp_ground, Color(0.35, 0.68, 0.75, 0.15 * _shown_water))
		for offset in [Vector2(-7, 8), Vector2(8, 12)]:
			var center: Vector2 = _flower.position + offset * growth
			var size := 3.8 * growth
			var shape := PackedVector2Array([
				center + Vector2(0, -size * 1.4),
				center + Vector2(size * 0.8, 0),
				center + Vector2(size * 0.7, size * 0.7),
				center + Vector2(0, size),
				center + Vector2(-size * 0.7, size * 0.7),
				center + Vector2(-size * 0.8, 0),
			])
			_effects.draw_colored_polygon(shape, Color(0.67, 0.88, 0.95, 0.85 * _shown_water))
			_effects.draw_circle(center + Vector2(-size * 0.25, 0), size * 0.2, Color(1, 1, 1, _shown_water))


## The only part of the effects that keeps moving.
func _draw_orbit() -> void:
	if _shown_charge <= 0.01:
		return
	var growth := _flower.scale.x / _full_sprite_scale.x
	for index in range(2):
		var angle := _sway_time * 0.7 + index * PI
		var spot := _flower.position + Vector2(cos(angle) * 13.0, sin(angle) * 6.0 - 4.0) * growth
		_orbit.draw_circle(spot, 2.0 * growth, Color(0.86, 0.8, 1.0, 0.75 * _shown_charge))
