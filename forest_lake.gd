extends Node2D
## Trees shape a reversible woodland shore, without changing the pond or resources.

@export var pond: Area2D
@onready var _shore: Sprite2D = $Shore

const DEER: Texture2D = preload("res://placeholder_art/forest_deer.svg")
const BIRD: Texture2D = preload("res://placeholder_art/forest_bird.svg")

var _amount: float = 0.0
var _check_left: float = 0.0
var _target: float = 0.0
var _time: float = 0.0
var _mote: GradientTexture2D


func _ready() -> void:
	_mote = LightWeb.make_mote_texture()


func _process(delta: float) -> void:
	_time += delta
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = 0.5
		var trees: Array[SanctuaryTree] = []
		for node in get_tree().get_nodes_in_group("shade_trees"):
			if node is SanctuaryTree and not node.is_queued_for_deletion():
				trees.append(node)
		var near: Array[SanctuaryTree] = []
		for tree in trees:
			var relative := tree.global_position - pond.global_position
			var distance := (relative / Vector2(230.0, 100.0)).length()
			if distance >= 0.85 and distance <= 1.5:
				near.append(tree)
		for tree in trees:
			var relative := tree.global_position - pond.global_position
			var foreground := absf(relative.x) < 300.0 and relative.y > 35.0 and relative.y < 240.0
			tree.set_forest_presence(clampf(near.size() / 3.0, 0.0, 1.0) if tree in near else 0.0, foreground)
		_target = clampf((near.size() - 1.0) / 3.0, 0.0, 1.0)
	_amount = move_toward(_amount, _target, delta * 0.4)
	_shore.modulate.a = _amount
	queue_redraw()


func _draw() -> void:
	if _amount <= 0.01:
		return
	var ray_light := 0.055 * _amount * (0.9 + 0.1 * sin(_time * 0.25))
	for ray in [
		PackedVector2Array([Vector2(-125, -150), Vector2(-105, -150), Vector2(40, 15), Vector2(12, 15)]),
		PackedVector2Array([Vector2(-82, -145), Vector2(-72, -145), Vector2(70, 5), Vector2(54, 5)]),
	]:
		draw_colored_polygon(ray, Color(1.0, 0.96, 0.72, ray_light))
	for index in range(3):
		var center := Vector2(-80 + index * 75 + 22 * sin(_time * 0.12 + index * 1.4), -2 + index * 9)
		var size := Vector2(130 + index * 18, 30)
		draw_texture_rect(_mote, Rect2(center - size * 0.5, size), false, Color(0.78, 0.9, 0.89, 0.18 * _amount))
	var deer_phase := fposmod(_time, 38.0)
	var deer_appearance := smoothstep(3.0, 6.0, deer_phase) * (1.0 - smoothstep(13.0, 16.0, deer_phase))
	var wildlife := smoothstep(0.25, 0.65, _amount)
	draw_texture_rect(DEER, Rect2(-189, -71 + 1.5 * sin(_time), 38, 36), false, Color(1, 1, 1, wildlife * deer_appearance))
	var bird_phase := fposmod(_time + 8.0, 29.0)
	if bird_phase < 10.0:
		var flight := bird_phase / 10.0
		var bird_position := Vector2(lerpf(-195, 190, flight), -118 + 10 * sin(flight * TAU))
		var visible_amount := sin(PI * flight) * wildlife
		draw_texture_rect(BIRD, Rect2(bird_position, Vector2(30, 19)), false, Color(1, 1, 1, visible_amount))
