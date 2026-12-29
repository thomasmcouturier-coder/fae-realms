class_name SanctuaryTree
extends Node2D

@export var shade_radius: float = 160.0
@export var is_pine: bool = false
## Seconds until a full charge has flowed out of the tree.
@export var charge_duration: float = 90.0
## Seconds at full charge until the growth around the roots is complete.
@export var undergrowth_duration: float = 150.0

const FILL_TIME: float = 1.5
const CROWN_CENTER := Vector2(0, -165)
const CROWN_SIZE := Vector2(105, 65)
const DUSK_COLORS: Array[Color] = [Color(1.0, 0.85, 0.5), Color(0.95, 0.68, 0.88), Color(0.72, 0.75, 1.0)]
const CHARGE_COLOR := Color(0.86, 0.8, 1.0)
const FOREST_FERN: Texture2D = preload("res://placeholder_art/fern.svg")
const FOREST_BERRIES: Texture2D = preload("res://placeholder_art/forest_berries.svg")
const FOREST_MUSHROOMS: Texture2D = preload("res://placeholder_art/forest_mushrooms.svg")
const LAKE_FRAME: GDScript = preload("res://forest_lake_frame.gd")
const TREE_SHAPE: GDScript = preload("res://tree_shape.gd")

@onready var _sprite: Sprite2D = $TreeSprite
@onready var undergrowth: Undergrowth = $Undergrowth

var is_mature: bool = true
var is_awake: bool = false
## Stored lightning, from 0 to 1.
var charge: float = 0.0
var _is_filling: bool = false
var _awake_time: float = 0.0
var _glow: Node2D
var _mote_texture: GradientTexture2D
var _forest_detail: Node2D
var _forest_amount: float = 0.0
var _forest_target: float = 0.0
var _lake_frame
var _shape


func _ready() -> void:
	add_to_group("garden_trees")
	_shape = TREE_SHAPE.new(self, _sprite)
	_lake_frame = LAKE_FRAME.new()
	_lake_frame.tree = self
	_lake_frame.visible = false
	add_child(_lake_frame)
	_forest_detail = Node2D.new()
	_forest_detail.draw.connect(_draw_forest_detail)
	add_child(_forest_detail)
	if is_mature:
		add_to_group("shade_trees")


func set_forest_presence(amount: float) -> void:
	_forest_target = clampf(amount, 0.0, 1.0)


func set_lake_framing(enabled: bool, pond_center: Vector2) -> void:
	_lake_frame.pond_center = pond_center
	_lake_frame.visible = enabled
	_sprite.visible = not enabled
	_forest_detail.visible = not enabled
	if _glow != null:
		_glow.visible = not enabled
	if enabled:
		_lake_frame.queue_redraw()


func lake_framed() -> bool:
	return _lake_frame.visible


func awaken() -> void:
	if is_awake or not is_mature:
		return
	is_awake = true
	add_to_group("awake_trees")
	_mote_texture = LightWeb.make_mote_texture()
	# A child draws over the tree's sprite, while the tree itself would draw behind it.
	_glow = Node2D.new()
	# Above the storm's darkness, so that magic glows in the dark.
	_glow.z_index = 6
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_glow.visible = not lake_framed()
	create_tween().tween_property(_sprite, "modulate", Color(1.2, 1.12, 1.3), 3.0)


func receive_lightning() -> void:
	if is_awake:
		_is_filling = true


## Whether a spot is on the drawing of the tree, so that clicking the crown works too.
func is_drawn_at(spot: Vector2) -> bool:
	if lake_framed():
		return _lake_frame.contains_spot(spot)
	return Rect2(-125, -245, 250, 280).has_point(to_local(spot))


func _process(delta: float) -> void:
	var before_shape := _sprite.transform
	_shape.advance(delta)
	if _forest_amount > 0.0 and _sprite.transform != before_shape:
		_forest_detail.queue_redraw()
	if lake_framed():
		_lake_frame.queue_redraw()
	_part_for_fairy(delta)
	var before := _forest_amount
	_forest_amount = move_toward(_forest_amount, _forest_target, delta * 0.4)
	if _forest_amount != before:
		_forest_detail.queue_redraw()
	if not is_awake:
		return
	_awake_time += delta
	if _is_filling:
		charge = move_toward(charge, 1.0, delta / FILL_TIME)
		_is_filling = charge < 1.0
	else:
		charge = move_toward(charge, 0.0, delta / charge_duration)
	undergrowth.spread = minf(undergrowth.spread + delta * charge / undergrowth_duration, 1.0)
	if Engine.get_process_frames() % 2 == 1:
		_glow.queue_redraw()


## The fairy flies through trees, so the leaves turn faint while she is behind them.
func _part_for_fairy(delta: float) -> void:
	var fairy: Node2D = get_parent().get("fairy")
	var hides := fairy != null and fairy.global_position.y < global_position.y and _sprite.get_rect().has_point(_sprite.to_local(fairy.global_position + Vector2(0, -50)))
	_sprite.self_modulate.a = move_toward(_sprite.self_modulate.a, 0.4 if hides else 1.0, delta * 2.0)


func _draw_glow() -> void:
	var appear := smoothstep(0.0, 4.0, _awake_time)
	_draw_mote(CROWN_CENTER, CROWN_SIZE * 3.2, Color(CHARGE_COLOR, 0.3 * charge))
	for index in range(18):
		var chance := fposmod(index * 0.618034, 1.0)
		var angle := index * 2.399963 + _awake_time * 0.05 * (0.5 + chance)
		var spot := CROWN_CENTER + Vector2.from_angle(angle) * CROWN_SIZE * sqrt((index + 0.5) / 18.0)
		spot += Vector2(sin(_awake_time * 0.5 + index), cos(_awake_time * 0.4 + index * 1.7)) * 6.0
		var twinkle := 0.5 + 0.5 * sin(_awake_time * (0.5 + 0.4 * chance) + index * 1.9)
		_draw_mote(spot, Vector2.ONE * (9.0 + 5.0 * chance), Color(DUSK_COLORS[index % 3], appear * (0.2 + 0.6 * twinkle)))
	# Stored charge sinks from the crown to the roots.
	for index in range(16):
		var chance := fposmod(index * 0.754878, 1.0)
		var fall := fposmod(_awake_time * (0.1 + 0.06 * chance) + chance * 7.0, 1.0)
		var width := lerpf(60.0, 14.0, minf(fall * 1.6, 1.0)) + 40.0 * smoothstep(0.8, 1.0, fall)
		var spot := Vector2(sin(_awake_time * 1.1 + index * 2.4) * width, lerpf(-190.0, 4.0, fall))
		_draw_mote(spot, Vector2.ONE * (8.0 + 6.0 * chance), Color(CHARGE_COLOR, charge * sin(PI * fall)))


func _draw_forest_detail() -> void:
	if _forest_amount <= 0.01:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var moss := Color(0.49, 0.66, 0.4, _forest_amount)
	_forest_detail.draw_set_transform(Vector2.ZERO, _sprite.rotation, Vector2(_shape._width, 1.0))
	_forest_detail.draw_line(Vector2(side * 13, -12), Vector2(side * 12, -90), moss, 8.0, true)
	for index in range(5):
		var up := -20.0 - index * 14.0
		_forest_detail.draw_circle(Vector2(side * (12.0 + index % 2 * 3.0), up), 5.0, moss)
	_forest_detail.draw_set_transform(Vector2.ZERO)
	if is_pine:
		return
	var web := get_parent().get_node_or_null("LightWeb") as LightWeb
	for index in range(10):
		var spot := Vector2(rng.randf_range(-100, 100), rng.randf_range(8, 30))
		if absf(spot.x) < 20.0 or (web != null and web._is_water(global_position + spot)):
			continue
		var texture: Texture2D = [FOREST_FERN, FOREST_BERRIES, FOREST_MUSHROOMS][index % 3]
		var width := rng.randf_range(22.0, 34.0)
		var height := width * texture.get_height() / texture.get_width()
		_forest_detail.draw_texture_rect(texture, Rect2(spot - Vector2(width * 0.5, height), Vector2(width, height)), false, Color(1, 1, 1, _forest_amount))


func _draw_mote(spot: Vector2, size: Vector2, color: Color) -> void:
	_glow.draw_texture_rect(_mote_texture, Rect2(spot - size * 0.5, size), false, color)
