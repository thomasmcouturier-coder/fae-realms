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
var _ray_tree: SanctuaryTree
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
		for node in get_tree().get_nodes_in_group("garden_trees"):
			if node is SanctuaryTree and pond.get_parent().is_ancestor_of(node) and not node.is_queued_for_deletion():
				trees.append(node)
		_near_trees.clear()
		for tree in trees:
			tree.set_lake_framing(_overlaps_water(tree), pond.global_position)
			var relative := tree.global_position - pond.global_position
			var distance := (relative / Vector2(230.0, 100.0)).length()
			if tree.is_mature and distance >= 0.85 and distance <= 1.5:
				_near_trees.append(tree)
		_near_trees.sort_custom(func(a: SanctuaryTree, b: SanctuaryTree) -> bool:
			return a.global_position.y < b.global_position.y)
		for tree in trees:
			tree.set_forest_presence(clampf(_near_trees.size() / 3.0, 0.0, 1.0) if tree in _near_trees else 0.0)
		_ray_tree = _choose_ray_tree()
		_target = clampf((_near_trees.size() - 1.0) / 3.0, 0.0, 1.0)
	_amount = move_toward(_amount, _target, delta * 0.4)
	_shore.modulate.a = _amount
	_floor.modulate.a = _amount
	queue_redraw()
	_wildlife_layer.queue_redraw()


func _overlaps_water(tree: SanctuaryTree) -> bool:
	if tree.global_position.y <= pond.global_position.y:
		return false
	var sprite := tree.get_node("TreeSprite") as Sprite2D
	var rect := sprite.get_rect()
	var original: Transform2D = tree._shape.unadapted_transform()
	var top_left := pond.to_local(tree.to_global(original * rect.position))
	var bottom_right := pond.to_local(tree.to_global(original * rect.end))
	return Rect2(top_left, bottom_right - top_left).intersects(Rect2(-196, -60, 392, 120))


func _choose_ray_tree() -> SanctuaryTree:
	var chosen: SanctuaryTree
	var lowest := 2147483647
	for tree in _near_trees:
		if tree.lake_framed():
			continue
		var score := posmod(hash(tree.global_position), 2147483647)
		if score < lowest:
			lowest = score
			chosen = tree
	return chosen


func _draw() -> void:
	if _amount <= 0.01:
		return
	for tree in _near_trees:
		if is_instance_valid(tree) and not tree.is_queued_for_deletion() and not tree.lake_framed():
			_draw_overhang(tree)
	var ray_light := 0.12 * _amount * (0.9 + 0.1 * sin(_time * 0.25))
	var glow := Color(1.0, 0.94, 0.7, ray_light)
	var clear := Color(1.0, 0.94, 0.7, 0.0)
	for ray in _rays():
		draw_polygon(ray, PackedColorArray([glow, glow, clear, clear]))
	for index in range(3):
		var center := Vector2(-80 + index * 75 + 22 * sin(_time * 0.12 + index * 1.4), -2 + index * 9)
		var size := Vector2(130 + index * 18, 30)
		draw_texture_rect(_mote, Rect2(center - size * 0.5, size), false, Color(0.78, 0.9, 0.89, 0.18 * _amount))


## The sunrays falling through the forest onto the pond, in local coordinates.
func _rays() -> Array[PackedVector2Array]:
	var rays: Array[PackedVector2Array] = []
	if _amount <= 0.01 or not is_instance_valid(_ray_tree) or _ray_tree.is_queued_for_deletion():
		return rays
	var start := to_local(_ray_tree.global_position) + Vector2(12, -155)
	for index in range(4):
		var end := Vector2(-85.0 + index * 48.0, 12.0 + index * 5.0)
		rays.append(PackedVector2Array([start, start + Vector2(5, 0), end + Vector2(12, 0), end - Vector2(12, 0)]))
	return rays


## How much sun falls on any of these global spots: 0 is none, 1 is a full ray.
func sunlight_on(spots: Array[Vector2]) -> float:
	for ray in _rays():
		for spot in spots:
			if Geometry2D.is_point_in_polygon(to_local(spot), ray):
				return _amount
	return 0.0


## Points inside the rays near their ends over the water, not up in the canopy.
func sunlit_pond_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for ray in _rays():
		spots.append(to_global(ray[0].lerp((ray[2] + ray[3]) * 0.5, 0.9)))
	return spots


func _draw_overhang(tree: SanctuaryTree) -> void:
	var root := to_local(tree.global_position)
	var side := -1.0 if root.x < 0.0 else 1.0
	var start := root + Vector2(-side * 30.0, -135.0)
	start.y = minf(start.y, -85.0)
	var end := start + Vector2(-side * 105.0, 34.0)
	end.y = minf(end.y, -75.0)
	var control := start.lerp(end, 0.5) + Vector2(0, -18.0)
	var previous := start
	var bark := Color(0.31, 0.30, 0.23, _amount)
	var moss := Color(0.48, 0.61, 0.38, _amount)
	for index in range(1, 13):
		var t := index / 12.0
		var point := start.lerp(control, t).lerp(control.lerp(end, t), t)
		draw_line(previous, point, bark, 7.0 * (1.0 - 0.7 * t), true)
		draw_line(previous + Vector2(0, -2), point + Vector2(0, -2), moss, 2.0, true)
		if index % 2 == 0:
			var length := minf(24.0 + index % 3 * 4.0, -64.0 - point.y)
			if length > 0.0:
				var twig_end := point + Vector2(-side * 8.0, length)
				draw_line(point, twig_end, Color(0.26, 0.42, 0.31, _amount), 6.0, true)
				for needle in range(5):
					var leaf := point.lerp(twig_end, (needle + 1.0) / 6.0)
					var spread := 5.0 + 2.0 * sin((needle + index) * 1.3)
					for leaf_side in [-1.0, 1.0]:
						var tip := leaf + Vector2(leaf_side * spread, 5.0 + needle * 0.7)
						var shape := PackedVector2Array([leaf + Vector2(0, -2), tip, leaf + Vector2(0, 3)])
						draw_colored_polygon(shape, Color(0.36, 0.52, 0.35, _amount))
		previous = point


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
