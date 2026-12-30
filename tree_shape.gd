extends RefCounted

const GROVE_SHADER: Shader = preload("res://tree_grove.gdshader")
const BROADLEAF_FULL: Texture2D = preload("res://placeholder_art/tree_art/broadleaf_west.png")
const BROADLEAF_YOUNG: Texture2D = preload("res://placeholder_art/tree_art/broadleaf_young.png")
const BROADLEAF_GROVE: Texture2D = preload("res://placeholder_art/tree_art/broadleaf_elder.png")
const BROADLEAF_OPEN: Texture2D = preload("res://placeholder_art/tree_art/broadleaf_east.png")
const PINE_FULL: Texture2D = preload("res://placeholder_art/tree_art/pine_elder.png")
const PINE_FULL_YOUNG: Texture2D = preload("res://placeholder_art/tree_art/pine_full_young.png")
const PINE_YOUNG: Texture2D = preload("res://placeholder_art/tree_art/pine_young.png")
const PINE_GROVE: Texture2D = preload("res://placeholder_art/tree_art/pine_grove.png")
const PINE_WIND: Texture2D = preload("res://placeholder_art/tree_art/pine_wind.png")
const FERN: Texture2D = preload("res://placeholder_art/curly_fern.svg")
const BAT: Texture2D = preload("res://placeholder_art/forest_bat.svg")

var tree: SanctuaryTree
var sprite: Sprite2D
var base_scale: Vector2
var base_position: Vector2
var _material: ShaderMaterial
var _eyes: Node2D
var _ground: Node2D
var _bat: Sprite2D
var _ground_end := Vector2.ZERO
var _check_left: float = 0.0
var _amount: float = 1.0
var _ground_amount: float = 0.0
var _next_texture: Texture2D
var _has_neighbour: bool = false
var _neighbour_count: int = 0
var _push := Vector2.ZERO
var _older_pines: int = 0
var _elder: SanctuaryTree
var _grove_size: int = 1
var _openness: float = 1.0
var _shelter: float = 0.0
## Grove-wide depth, eased towards the target from the grove's size.
var _depth: float = 0.0
var _depth_target: float = 0.0
var _shadow: Texture2D
var _rng := RandomNumberGenerator.new()
var _seeded: bool = false
var _blink_wait: float = 0.0
var _blink_left: float = 0.0


func _init(owner: SanctuaryTree, tree_sprite: Sprite2D) -> void:
	tree = owner
	sprite = tree_sprite
	base_scale = sprite.scale
	base_position = sprite.position
	sprite.texture = PINE_FULL if tree.is_pine else BROADLEAF_FULL
	_next_texture = sprite.texture
	_material = ShaderMaterial.new()
	_material.shader = GROVE_SHADER
	_material.set_shader_parameter("grove_texture", _next_texture)
	var rect := sprite.get_rect()
	_material.set_shader_parameter("root_anchor", Vector2(rect.get_center().x, rect.end.y))
	sprite.material = _material
	_shadow = LightWeb.make_mote_texture()
	_eyes = Node2D.new()
	_eyes.position = Vector2(0, 100)
	_eyes.draw.connect(_draw_eyes)
	_eyes.visible = false
	sprite.add_child(_eyes)
	_bat = Sprite2D.new()
	_bat.texture = BAT
	_bat.position = Vector2(70, 50)
	_bat.rotation = PI
	_bat.scale = Vector2(0.7, 0.7)
	_bat.visible = false
	sprite.add_child(_bat)
	_ground = Node2D.new()
	_ground.z_index = -2
	_ground.draw.connect(_draw_ground)
	tree.add_child(_ground)


func advance(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = 0.5
		_find_neighbours()
		var desired := _choose_texture()
		if desired != _next_texture:
			if _amount >= 0.5:
				sprite.texture = _next_texture
			_next_texture = desired
			_material.set_shader_parameter("grove_texture", _next_texture)
			_amount = 0.0
		if is_instance_valid(_elder):
			_ground_end = tree.to_local(_elder.global_position)
		_ground.queue_redraw()
		if not _seeded:
			_rng.seed = hash(tree.global_position)
			_blink_wait = _rng.randf_range(8.0, 15.0)
			_seeded = true
		sprite.flip_h = _flipped_for(desired)
		_bat.position.x = -70.0 if sprite.flip_h else 70.0
	_amount = move_toward(_amount, 1.0, delta * 0.4)
	if is_equal_approx(_amount, 1.0):
		sprite.texture = _next_texture
	var before := _ground_amount
	_ground_amount = move_toward(_ground_amount, 1.0 if tree.is_mature and _elder != null else 0.0, delta * 0.4)
	var depth_before := _depth
	_depth = move_toward(_depth, _depth_target if tree.is_mature else 0.0, delta * 0.2)
	if _ground_amount != before or _depth != depth_before:
		_ground.queue_redraw()
	_material.set_shader_parameter("grove_amount", _amount)
	_material.set_shader_parameter("grove_stretch", grove_stretch())
	_material.set_shader_parameter("deep_shade", deep_shade())
	_blink_wait -= delta
	_blink_left = maxf(0.0, _blink_left - delta)
	if _blink_wait <= 0.0:
		_blink_left = 0.18
		_blink_wait = _rng.randf_range(8.0, 15.0)
	_eyes.visible = tree.is_mature and not tree.is_pine and _has_neighbour and _elder == null and _blink_left <= 0.0
	_eyes.modulate.a = sprite.self_modulate.a
	_bat.visible = tree.is_mature and tree.is_pine and _has_neighbour and _older_pines == 0
	_bat.modulate.a = sprite.self_modulate.a


func _find_neighbours() -> void:
	var clearing := tree.get_parent() as GardenClearing
	var info: Dictionary = TreeGroves.of(clearing).info(tree) if clearing != null else {}
	_neighbour_count = info.get("neighbours", 0)
	_has_neighbour = _neighbour_count > 0
	_push = info.get("push", Vector2.ZERO)
	_older_pines = info.get("older_pines", 0)
	_elder = info.get("elder", null)
	_grove_size = info.get("grove_size", 1)
	_openness = info.get("openness", 1.0)
	_shelter = info.get("shelter", 0.0)
	_depth_target = TreeGroves.depth_for(_grove_size)


func _choose_texture() -> Texture2D:
	if not tree.is_mature or _elder == null:
		return PINE_FULL if tree.is_pine else BROADLEAF_FULL
	# From the first grove on, a tree at the open edge reaches into the gap.
	var at_edge := _grove_size >= TreeGroves.FIRST_GROVE and _openness > 0.6
	if tree.is_pine:
		if _neighbour_count >= 3:
			# Plant order breaks ties without depending on which tree updated first.
			return [PINE_GROVE, PINE_FULL_YOUNG, PINE_YOUNG][_older_pines % 3]
		if at_edge:
			return PINE_WIND
		return [PINE_WIND, PINE_YOUNG, PINE_FULL_YOUNG][posmod(hash(str(tree.global_position)), 3)]
	if _neighbour_count >= 3:
		return BROADLEAF_GROVE
	if at_edge:
		return BROADLEAF_OPEN
	return BROADLEAF_OPEN if posmod(hash(tree.global_position), 2) == 1 else BROADLEAF_YOUNG


## Width and height of the crown relative to its artwork. Interior pines grow
## into tall, slender pillars; broadleaf crowns widen to interlock. The local
## elder stays tallest.
func grove_stretch() -> Vector2:
	var inside := _depth * (0.35 + 0.65 * _shelter)
	var dominant := 0.06 * _depth if _elder == null else 0.0
	if tree.is_pine:
		return Vector2(1.0 - 0.08 * inside, 1.0 + 0.16 * inside + dominant)
	return Vector2(1.0 + 0.12 * inside + 0.05 * _depth * _openness, 1.0 + 0.06 * inside + dominant)


## How much of the grove's cool shade lies on the tree's lower foliage.
func deep_shade() -> float:
	return 0.4 * _depth * (0.3 + 0.7 * _shelter)


func _flipped_for(texture: Texture2D) -> bool:
	if not is_zero_approx(_push.x):
		if texture == BROADLEAF_OPEN:
			return _push.x < 0.0
		if texture == PINE_WIND:
			return _push.x > 0.0
	return posmod(hash(tree.global_position), 2) == 1


func set_lake_framed(enabled: bool) -> void:
	sprite.material = null if enabled else _material


func unadapted_transform() -> Transform2D:
	var growth := sprite.scale.y / base_scale.y
	return Transform2D(Vector2(base_scale.x * growth, 0), Vector2(0, base_scale.y * growth), base_position * growth)


func _draw_eyes() -> void:
	_eyes.draw_circle(Vector2(-4, 0), 2.4, Color("#f5e4a0"))
	_eyes.draw_circle(Vector2(4, 0), 2.4, Color("#f5e4a0"))


## Opacity of the soft pool of shade under the tree; sheltered trees pool more,
## open edges stay lighter. It is only drawn and changes nothing else.
func shadow_strength() -> float:
	return 0.34 * _depth * (0.3 + 0.7 * _shelter)


func _draw_ground() -> void:
	var shade := shadow_strength()
	if shade > 0.01:
		var size := Vector2(150.0 + 90.0 * _depth, 54.0 + 22.0 * _depth)
		_ground.draw_texture_rect(_shadow, Rect2(Vector2(0, 6) - size * 0.5, size), false, Color(0.05, 0.08, 0.12, shade))
	if _ground_amount <= 0.01 or _ground_end.length_squared() <= 0.01:
		return
	var center := _ground_end * 0.5
	var angle := _ground_end.angle()
	var size := Vector2(_ground_end.length() * 0.5 + 38.0, 23.0)
	var points := PackedVector2Array()
	for index in range(32):
		var phase := TAU * index / 32.0
		points.append(center + (Vector2(cos(phase), sin(phase)) * size).rotated(angle))
	_ground.draw_colored_polygon(points, Color(0.35, 0.49, 0.35, 0.6 * _ground_amount))
	for index in range(3):
		var spot := _ground_end * ((index + 1.0) / 4.0) + Vector2(0, 10 + index % 2 * 5)
		_ground.draw_texture_rect(FERN, Rect2(spot - Vector2(11, 18), Vector2(22, 18)), false, Color(1, 1, 1, _ground_amount))
