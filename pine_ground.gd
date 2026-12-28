extends Node2D
## Decorative woodland plants; they do not block planting or create resources.

@export var berries: Texture2D
@export var cranberries: Texture2D
@export var mushrooms: Texture2D
@export var fern: Texture2D

var _sprouts: Array[Dictionary] = []
var _amount: float = 0.0
var _tree: SanctuaryTree
var _web: LightWeb
var _connected: bool = false
var _check_left: float = 0.0


func _ready() -> void:
	_tree = get_parent() as SanctuaryTree
	_web = _tree.get_parent().get_node_or_null("LightWeb") as LightWeb
	call_deferred("_scatter")


func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_tree.global_position)
	for index in range(26):
		var angle := rng.randf_range(0.0, TAU)
		var distance := rng.randf_range(0.35, 1.0)
		var spot := Vector2(cos(angle) * 112.0, sin(angle) * 35.0) * distance
		if absf(spot.x) < 24.0 and absf(spot.y) < 14.0:
			continue
		if _web != null and _web._is_water(to_global(spot)):
			continue
		var texture: Texture2D = [fern, berries, cranberries, mushrooms][index % 4]
		_sprouts.append({"spot": spot, "texture": texture, "size": rng.randf_range(20.0, 38.0), "flip": rng.randf() < 0.5})
	_sprouts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["spot"].y < b["spot"].y)
	queue_redraw()


func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = 0.5
		_connected = false
		if _tree.is_mature and _web != null:
			for flower in _web._flowers:
				if is_instance_valid(flower) and not flower.is_queued_for_deletion() and _tree.global_position.distance_to(flower.global_position) <= _tree.shade_radius and not _web._crosses_water(_tree.global_position, flower.global_position):
					_connected = true
					break
	var before := _amount
	_amount = move_toward(_amount, 1.0 if _connected else 0.0, delta * 0.3)
	if _amount != before:
		queue_redraw()


func _draw() -> void:
	if _amount <= 0.0:
		return
	for sprout in _sprouts:
		var texture: Texture2D = sprout["texture"]
		var width: float = sprout["size"]
		var height: float = width * texture.get_height() / texture.get_width()
		draw_set_transform(sprout["spot"], 0.0, Vector2(-_amount if sprout["flip"] else _amount, _amount))
		draw_texture_rect(texture, Rect2(-width * 0.5, -height, width, height), false)
	draw_set_transform(Vector2.ZERO)
