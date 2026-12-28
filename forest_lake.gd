extends Node2D
## A reversible shore dressing; the original pond and the player's trees remain.

@export var pond: Area2D
@onready var _shore: Sprite2D = $Shore

const TREE_SHADER: Shader = preload("res://forest_lake_tree.gdshader")

var _amount: float = 0.0
var _check_left: float = 0.0
var _target: float = 0.0
var _fade: ShaderMaterial
var _original_materials := {}


func _ready() -> void:
	_fade = ShaderMaterial.new()
	_fade.shader = TREE_SHADER


func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = 0.5
		var count := 0
		_fade.set_shader_parameter("pond_center", pond.global_position)
		for sprite in _original_materials.keys():
			if not is_instance_valid(sprite):
				_original_materials.erase(sprite)
		for node in get_tree().get_nodes_in_group("shade_trees"):
			if not node is SanctuaryTree or node.is_queued_for_deletion():
				continue
			var relative: Vector2 = node.global_position - pond.global_position
			var distance := (relative / Vector2(230.0, 100.0)).length()
			if distance >= 0.85 and distance <= 1.5:
				count += 1
			var sprite: Sprite2D = node.get_node("TreeSprite")
			if absf(relative.x) < 300.0 and relative.y > 35.0 and relative.y < 240.0:
				if not _original_materials.has(sprite):
					_original_materials[sprite] = sprite.material
				sprite.material = _fade
			elif _original_materials.has(sprite):
				sprite.material = _original_materials[sprite]
				_original_materials.erase(sprite)
		_target = clampf((count - 1.0) / 3.0, 0.0, 1.0)
	_amount = move_toward(_amount, _target, delta * 0.4)
	_shore.modulate.a = _amount
