class_name BankWater
extends Polygon2D
## This polygon clips both the reflected sky and the painted proxies to playable water.

const SKY := preload("res://src/reflection/bank_sky.gdshader")
var _sky := ShaderMaterial.new()
var _stars: Array[Vector3] = []
var _trees: Array[Dictionary] = []
var _time := 0.0
var _touch := Vector2.INF
var _ripple := -1.0
@onready var _surface: Node2D = $Reflection


func _ready() -> void:
	_sky.shader = SKY
	material = _sky
	_surface.draw.connect(_draw_surface)


func sync(plants: Array[GardenModel.Plant], trees: Array[Dictionary]) -> void:
	_stars.clear()
	for plant in plants:
		if plant.kind == "broadleaf" or not plant.lifecycle.is_mature():
			continue
		# Round the rectangular garden map into the open centre of this pond.
		var p := plant.position / PondBank.BOUNDS.size * 2.0 - Vector2.ONE
		var spot := p * Vector2(sqrt(1.0 - p.y*p.y*0.5), sqrt(1.0 - p.x*p.x*0.5)) * Vector2(137, 33)
		_stars.append(Vector3(spot.x, spot.y, plant.charge))
	_trees.clear()
	for tree in trees:
		if tree.distance < 135.0:
			_trees.append(tree)


func present(time: float, pointer := Vector2.INF) -> void:
	_time = time
	if not pointer.is_finite():
		_touch = Vector2.INF
	elif not _touch.is_finite() or (_time - _ripple > 0.12 and _touch.distance_to(pointer) > 5):
		_touch = pointer
		_ripple = time
	_sky.set_shader_parameter("seconds", time)
	_surface.queue_redraw()


func _draw_surface() -> void:
	for tree in _trees:
		var anchor: Vector2 = transform.affine_inverse() * tree.anchor
		# Foreshorten into the basin. At the two pointed ends the nearest edge
		# normal alone would send most of the canopy outside the mask.
		var inward := -anchor.normalized()
		var direction: Vector2 = inward.lerp(tree.facing, 0.27).normalized()
		var depth: float = (22.0 + absf(inward.x) * 58.0) * tree.height
		var tip := anchor + direction * depth + Vector2(tree.lean * 0.4, sin(_time) * 0.8)
		var fork := anchor.lerp(tip, 0.62)
		_surface.draw_polyline(PackedVector2Array([anchor, fork, tip]), Color("31496d55"), 8, true)
		for side: int in [-1, 1]:
			_surface.draw_line(fork, tip + Vector2(side * 21 * tree.width, -5 * tree.height), Color("31496d55"), 3, true)
		var size := Vector2(85 * tree.width, 31 * tree.height)
		var extent := Vector2(-size.x if tree.flip_h else size.x, -size.y)
		_surface.draw_texture_rect(tree.silhouette, Rect2(tip - size * 0.5, extent), false, Color("647aa079"))
	for i in 4:
		var phase := fposmod(_time * 0.14 + i * 0.25, 1.0)
		_surface.draw_set_transform(Vector2(-100 + i * 60, 12 * sin(i * 4.0)), 0, Vector2(1, 0.28))
		_surface.draw_arc(Vector2.ZERO, phase * 38, 0, TAU, 42,
			Color(0.86, 0.95, 1.0, 0.4 * sin(phase * PI)), 1.2, true)
	_surface.draw_set_transform(Vector2.ZERO)
	var age := (_time - _ripple) / 0.85
	if _touch.is_finite() and age < 1.0:
		_surface.draw_set_transform(transform.affine_inverse() * _touch, 0, Vector2(1, 0.43))
		_surface.draw_arc(Vector2.ZERO, 5 + age * 23, 0, TAU, 36,
			Color(0.95, 1, 1, 0.72 * (1 - age)), 1.3, true)
		_surface.draw_set_transform(Vector2.ZERO)
	for pad: Vector2 in [Vector2(-56, 30), Vector2(-35, 33), Vector2(80, -19), Vector2(94, -12)]:
		_surface.draw_set_transform(pad, 0, Vector2(1, 0.46))
		_surface.draw_circle(Vector2.ZERO, 10, Color("344a58"))
		_surface.draw_circle(Vector2(0, -1), 8.5, Color("78a975"))
		_surface.draw_line(Vector2.ZERO, Vector2(8, -4), Color("435867"), 1.5, true)
	_surface.draw_set_transform(Vector2.ZERO)
	for star in _stars:
		var center := Vector2(star.x, star.y)
		var radius := 1.7 + star.z + 0.4 * sin(_time + star.x)
		_surface.draw_circle(center, radius * 2.3, Color("def7ff47"))
		_surface.draw_line(center - Vector2.RIGHT * radius, center + Vector2.RIGHT * radius, Color.WHITE, 1, true)
		_surface.draw_line(center - Vector2.UP * radius, center + Vector2.UP * radius, Color.WHITE, 1, true)
