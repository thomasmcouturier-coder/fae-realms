class_name SanctuaryTree
extends Node2D

@export var shade_radius: float = 160.0
## Seconds until a full charge has flowed out of the tree.
@export var charge_duration: float = 90.0
## Seconds at full charge until the growth around the roots is complete.
@export var undergrowth_duration: float = 150.0

const FILL_TIME: float = 1.5
const CROWN_CENTER := Vector2(0, -165)
const CROWN_SIZE := Vector2(105, 65)
const DUSK_COLORS: Array[Color] = [Color(1.0, 0.85, 0.5), Color(0.95, 0.68, 0.88), Color(0.72, 0.75, 1.0)]
const CHARGE_COLOR := Color(0.86, 0.8, 1.0)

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


func _ready() -> void:
	if is_mature:
		add_to_group("shade_trees")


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
	create_tween().tween_property(_sprite, "modulate", Color(1.2, 1.12, 1.3), 3.0)


func receive_lightning() -> void:
	if is_awake:
		_is_filling = true


## Whether a spot is on the drawing of the tree, so that clicking the crown works too.
func is_drawn_at(spot: Vector2) -> bool:
	return Rect2(-125, -245, 250, 280).has_point(to_local(spot))


func _process(delta: float) -> void:
	if not is_awake:
		return
	_awake_time += delta
	if _is_filling:
		charge = move_toward(charge, 1.0, delta / FILL_TIME)
		_is_filling = charge < 1.0
	else:
		charge = move_toward(charge, 0.0, delta / charge_duration)
	undergrowth.spread = minf(undergrowth.spread + delta * charge / undergrowth_duration, 1.0)
	_glow.queue_redraw()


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


func _draw_mote(spot: Vector2, size: Vector2, color: Color) -> void:
	_glow.draw_texture_rect(_mote_texture, Rect2(spot - size * 0.5, size), false, color)
