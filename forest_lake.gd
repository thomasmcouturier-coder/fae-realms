extends Node2D
## Trees shape a reversible woodland shore, without changing the pond or resources.

@export var pond: Area2D
@onready var _shore: Sprite2D = $Shore

const DEER: Texture2D = preload("res://placeholder_art/forest_deer.svg")
const BIRD: Texture2D = preload("res://placeholder_art/forest_bird.svg")
const FERN: Texture2D = preload("res://placeholder_art/curly_fern.svg")
const GROVE_FLOOR: Texture2D = preload("res://placeholder_art/forest_grove_floor.svg")

var _amount: float = 0.0
var _check_left: float = 0.0
var _target: float = 0.0
var _time: float = 0.0
var _mote: GradientTexture2D
var _near_trees: Array[SanctuaryTree] = []
var _wildlife_layer: Node2D
var _floor: Sprite2D


func _ready() -> void:
	_mote = LightWeb.make_mote_texture()
	_floor = Sprite2D.new()
	_floor.texture = GROVE_FLOOR
	_floor.z_index = -2
	_floor.modulate.a = 0.0
	add_child(_floor)
	_wildlife_layer = Node2D.new()
	_wildlife_layer.z_index = 1
	_wildlife_layer.draw.connect(_draw_wildlife)
	add_child(_wildlife_layer)


func _process(delta: float) -> void:
	_time += delta
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = 0.5
		var trees: Array[SanctuaryTree] = []
		for node in get_tree().get_nodes_in_group("shade_trees"):
			if node is SanctuaryTree and not node.is_queued_for_deletion():
				trees.append(node)
		_near_trees.clear()
		for tree in trees:
			var relative := tree.global_position - pond.global_position
			var distance := (relative / Vector2(230.0, 100.0)).length()
			if distance >= 0.85 and distance <= 1.5:
				_near_trees.append(tree)
		_near_trees.sort_custom(func(a: SanctuaryTree, b: SanctuaryTree) -> bool:
			return a.global_position.y < b.global_position.y)
		for tree in trees:
			tree.set_forest_presence(clampf(_near_trees.size() / 3.0, 0.0, 1.0) if tree in _near_trees else 0.0)
		_target = clampf((_near_trees.size() - 1.0) / 3.0, 0.0, 1.0)
	_amount = move_toward(_amount, _target, delta * 0.4)
	_shore.modulate.a = _amount
	_floor.modulate.a = _amount
	queue_redraw()
	_wildlife_layer.queue_redraw()


func _draw() -> void:
	if _amount <= 0.01:
		return
	var ray_light := 0.12 * _amount * (0.9 + 0.1 * sin(_time * 0.25))
	for index in range(mini(2, _near_trees.size())):
		var tree := _near_trees[index]
		if not is_instance_valid(tree) or tree.is_queued_for_deletion():
			continue
		var start := to_local(tree.global_position) + Vector2(12, -155)
		var end := start + Vector2(115, 200)
		var glow := Color(1.0, 0.94, 0.7, ray_light)
		var clear := Color(1.0, 0.94, 0.7, 0.0)
		draw_polygon(PackedVector2Array([start, start + Vector2(13, 0), end + Vector2(25, 0), end - Vector2(15, 0)]), PackedColorArray([glow, glow, clear, clear]))
	for index in range(3):
		var center := Vector2(-80 + index * 75 + 22 * sin(_time * 0.12 + index * 1.4), -2 + index * 9)
		var size := Vector2(130 + index * 18, 30)
		draw_texture_rect(_mote, Rect2(center - size * 0.5, size), false, Color(0.78, 0.9, 0.89, 0.18 * _amount))


func _wildlife_strength() -> float:
	return smoothstep(0.08, 0.3, _amount)


func _deer_visibility() -> float:
	var phase := fposmod(_time, 24.0)
	return _wildlife_strength() * smoothstep(0.0, 2.0, phase) * (1.0 - smoothstep(14.0, 17.0, phase))


func _bird_visibility() -> float:
	var phase := fposmod(_time, 18.0)
	return _wildlife_strength() * sin(PI * phase / 9.0) if phase < 9.0 else 0.0


func _draw_wildlife() -> void:
	if _near_trees.is_empty():
		return
	var tree := _near_trees[0]
	if not is_instance_valid(tree) or tree.is_queued_for_deletion():
		return
	var root := to_local(tree.global_position)
	var side := -1.0 if root.x < 0.0 else 1.0
	var deer_spot := root + Vector2(side * 65.0 - 24.0, -40.0 + 1.5 * sin(_time))
	var deer_color := Color(1, 1, 1, _deer_visibility())
	_wildlife_layer.draw_texture_rect(DEER, Rect2(deer_spot, Vector2(48, 46)), false, deer_color)
	_wildlife_layer.draw_texture_rect(FERN, Rect2(deer_spot + Vector2(-4, 27), Vector2(32, 24)), false, deer_color)
	_wildlife_layer.draw_texture_rect(FERN, Rect2(deer_spot + Vector2(22, 27), Vector2(32, 24)), false, deer_color)
	var flight := fposmod(_time, 18.0) / 9.0
	var bird_spot := root + Vector2(lerpf(-70, 70, flight), -185 + 12 * sin(flight * TAU))
	_wildlife_layer.draw_texture_rect(BIRD, Rect2(bird_spot, Vector2(38, 24)), false, Color(1, 1, 1, _bird_visibility()))
