extends RefCounted

const WIDTH_IN_GROVE: float = 0.75
const LEAN_IN_GROVE: float = deg_to_rad(6.0)

var tree: SanctuaryTree
var sprite: Sprite2D
var base_scale: Vector2
var base_position: Vector2
var _check_left: float = 0.0
var _target_width: float = 1.0
var _target_lean: float = 0.0
var _width: float = 1.0
var _lean: float = 0.0


func _init(owner: SanctuaryTree, tree_sprite: Sprite2D) -> void:
	tree = owner
	sprite = tree_sprite
	base_scale = sprite.scale
	base_position = sprite.position


func advance(delta: float) -> void:
	if not tree.is_mature or tree.is_pine:
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = 0.5
		var elder := _older_neighbour()
		_target_width = WIDTH_IN_GROVE if elder != null else 1.0
		_target_lean = LEAN_IN_GROVE * signf(tree.global_position.x - elder.global_position.x) if elder != null else 0.0
	_width = move_toward(_width, _target_width, (1.0 - WIDTH_IN_GROVE) * delta * 0.4)
	_lean = move_toward(_lean, _target_lean, LEAN_IN_GROVE * delta * 0.4)
	sprite.scale.x = base_scale.x * _width
	sprite.rotation = _lean
	sprite.position = base_position.rotated(_lean)


func _older_neighbour() -> SanctuaryTree:
	var clearing := tree.get_parent() as GardenClearing
	if clearing == null:
		return null
	for lifecycle in clearing._lifecycles:
		if lifecycle.plant == tree:
			break
		var other := lifecycle.plant as SanctuaryTree
		if not is_instance_valid(other) or other.is_queued_for_deletion() or not other.is_mature or other.is_pine:
			continue
		if tree.global_position.distance_squared_to(other.global_position) <= tree.shade_radius * tree.shade_radius:
			return other
	return null


func unadapted_transform() -> Transform2D:
	var growth := sprite.scale.y / base_scale.y
	return Transform2D(Vector2(base_scale.x * growth, 0), Vector2(0, base_scale.y * growth), base_position * growth)
