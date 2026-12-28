class_name GroveGround
extends Node2D
## Grows moss and tiny blooms on the ground of settled groves.
## Everything is worked out from flower positions, so the same grove always looks the same.

enum Growth { MOSS, IVY, REED, BLOOM }

class Tuft:
	var spot: Vector2
	var size: float
	var delay: float
	var mirrored: bool
	var growth: Growth
	var color: Color


@export var moss_texture: Texture2D
@export var bloom_texture: Texture2D
## Creeps over the moss in the shade of grown trees.
@export var ivy_texture: Texture2D
## Stands along the far shore of the pond.
@export var reed_texture: Texture2D
## Distance between tufts. Higher values leave more bare ground.
@export var spacing: float = 9.0
## How far moss spreads outside a ring around the pond. Inside, it reaches the shore.
@export var ring_width: float = 16.0
## Seconds until the growth has spread from the flowers across the whole grove.
@export var spread_duration: float = 12.0

const TUFT_GROW_TIME: float = 3.0

var _tufts: Dictionary = {}


func add_grove(loop: LightWeb.LightLoop, is_water: Callable) -> void:
	var points := PackedVector2Array()
	for flower in loop.flowers:
		points.append(flower.global_position)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(points)

	var outline := points if loop.is_sigil else loop.path.get_baked_points()
	var margin := 0.0 if loop.is_sigil else ring_width
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	bounds = bounds.grow(margin)
	var attempts := int(bounds.get_area() / (spacing * spacing) * 6.0)
	var occupied: Dictionary = {}
	var tufts: Array[Tuft] = []
	var farthest := 1.0
	for attempt in range(attempts):
		var spot := bounds.position + Vector2(rng.randf(), rng.randf()) * bounds.size
		if _is_crowded(spot, occupied):
			continue
		if not Geometry2D.is_point_in_polygon(spot, outline):
			if margin == 0.0 or loop.path.get_closest_point(spot).distance_to(spot) > margin:
				continue
		if is_water.call(spot):
			continue
		occupied[Vector2i((spot / spacing).floor())] = spot
		var tuft := Tuft.new()
		tuft.spot = spot
		tuft.size = rng.randf_range(0.75, 1.2)
		tuft.mirrored = rng.randf() < 0.5
		tuft.growth = _choose_growth(spot, rng.randf(), is_water)
		tuft.color = Color.WHITE.darkened(rng.randf() * 0.12)
		tuft.delay = INF
		var nearest: SacredPlant
		for flower in loop.flowers:
			var distance := spot.distance_to(flower.global_position)
			if distance < tuft.delay:
				tuft.delay = distance
				nearest = flower
		if tuft.growth == Growth.BLOOM:
			tuft.color = nearest.light_color.lightened(0.3)
		farthest = maxf(farthest, tuft.delay)
		tufts.append(tuft)
	for tuft in tufts:
		tuft.delay = tuft.delay / farthest * maxf(0.0, spread_duration - TUFT_GROW_TIME)
	tufts.sort_custom(func(a: Tuft, b: Tuft) -> bool:
		if (a.growth == Growth.MOSS) != (b.growth == Growth.MOSS):
			return a.growth == Growth.MOSS
		return a.spot.y < b.spot.y)
	_tufts[loop] = tufts
	queue_redraw()


func _choose_growth(spot: Vector2, chance: float, is_water: Callable) -> Growth:
	if chance < 0.07:
		return Growth.BLOOM
	# The pond is drawn over this layer, so reeds only fit where water lies in front of them.
	if chance < 0.45 and is_water.call(spot + Vector2(0, 9)) and not is_water.call(spot - Vector2(0, 14)):
		return Growth.REED
	if chance < 0.2:
		for node in get_tree().get_nodes_in_group("shade_trees"):
			if node is SanctuaryTree and spot.distance_to(node.global_position) <= node.shade_radius:
				return Growth.IVY
	return Growth.MOSS


func remove_grove(loop: LightWeb.LightLoop) -> void:
	_tufts.erase(loop)
	queue_redraw()


func reshape_grove(loop: LightWeb.LightLoop, previous_path: Curve2D, is_water: Callable) -> void:
	var previous: Array = _tufts.get(loop, [])
	add_grove(loop, is_water)
	var candidates: Array = _tufts[loop]
	var old_outline := previous_path.get_baked_points()
	var new_outline := loop.path.get_baked_points()
	var kept: Array[Tuft] = []
	var occupied: Dictionary = {}
	for tuft in previous:
		if not Geometry2D.is_point_in_polygon(tuft.spot, new_outline) and loop.path.get_closest_point(tuft.spot).distance_to(tuft.spot) > ring_width:
			continue
		kept.append(tuft)
		occupied[Vector2i((tuft.spot / spacing).floor())] = tuft.spot
	for tuft in candidates:
		if Geometry2D.is_point_in_polygon(tuft.spot, old_outline) or previous_path.get_closest_point(tuft.spot).distance_to(tuft.spot) <= ring_width:
			continue
		if _is_crowded(tuft.spot, occupied):
			continue
		kept.append(tuft)
		occupied[Vector2i((tuft.spot / spacing).floor())] = tuft.spot
	kept.sort_custom(func(a: Tuft, b: Tuft) -> bool:
		if (a.growth == Growth.MOSS) != (b.growth == Growth.MOSS):
			return a.growth == Growth.MOSS
		return a.spot.y < b.spot.y)
	_tufts[loop] = kept
	queue_redraw()


func tuft_count(loop: LightWeb.LightLoop) -> int:
	return _tufts[loop].size() if _tufts.has(loop) else 0


## Only nearby cells of a coarse grid are checked, so large groves stay fast.
func _is_crowded(spot: Vector2, occupied: Dictionary) -> bool:
	var cell := Vector2i((spot / spacing).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			var other = occupied.get(cell + Vector2i(x, y))
			if other != null and spot.distance_squared_to(other) < spacing * spacing:
				return true
	return false


func _process(_delta: float) -> void:
	for loop in _tufts:
		if loop.age <= spread_duration + 1.0:
			queue_redraw()
			return


func _draw() -> void:
	for loop in _tufts:
		for tuft in _tufts[loop]:
			var grown := smoothstep(0.0, TUFT_GROW_TIME, loop.age - tuft.delay)
			if grown > 0.0:
				_draw_tuft(tuft, grown)


func _draw_tuft(tuft: Tuft, grown: float) -> void:
	var texture: Texture2D = [moss_texture, ivy_texture, reed_texture, bloom_texture][tuft.growth]
	if texture == null:
		return
	var width: float = [38.0, 40.0, 15.0, 9.0][tuft.growth] * tuft.size
	var size := Vector2(width, width * texture.get_height() / texture.get_width())
	draw_set_transform(tuft.spot, 0.0, Vector2(-grown if tuft.mirrored else grown, grown))
	draw_texture_rect(texture, Rect2(Vector2(-size.x * 0.5, -size.y), size), false, Color(tuft.color, (0.4 if tuft.growth == Growth.MOSS else 0.85) * grown))
	draw_set_transform(Vector2.ZERO)
