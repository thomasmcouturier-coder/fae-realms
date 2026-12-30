class_name Undergrowth
extends Node2D
## Growth around the roots of one tree. How far it has spread comes from the tree, and
## what grows in each place follows from the flowers that the tree can reach.

enum Kind { FERN, LILY }

class Sprout:
	var spot: Vector2
	var size: float
	var mirrored: bool
	## How far the growth has to spread before this place is reached, from 0 to 1.
	var threshold: float
	var chance: float
	var kind: Kind
	var wanted: Kind
	var presence: float = 1.0
	var tint: Color = Color.WHITE

class Vine:
	var climbed: float = 0.0
	var is_fed: bool = false
	var bloom_color: Color = Color.WHITE


## Grows where it is dark.
@export var fern_texture: Texture2D
## Grows where the light of a flower reaches.
@export var lily_texture: Texture2D
@export var leaf_texture: Texture2D
@export var bloom_texture: Texture2D
## Half the width and height of the ground that the growth can cover.
@export var extent: Vector2 = Vector2(128, 44)
## Distance between neighbouring sprouts.
@export var spacing: float = 25.0
## How far the light of a flower helps lily of the valley to grow.
@export var light_reach: float = 135.0

## Drawn before the tree's sprite, for sprouts that belong behind the trunk.
@export var _behind: Node2D

const CHANGE_TIME: float = 4.0
const CLIMB_TIME: float = 20.0
const VINE_HEIGHT: float = 112.0
const LEAF_STEP: int = 5

var spread: float = 0.0
var sprouts: Array[Sprout] = []
var vines: Array[Vine] = []
var _is_seeded: bool = false
var _time: float = 0.0


func _ready() -> void:
	_behind.draw.connect(_draw_sprouts.bind(_behind, true))


## Tells the growth which flowers are near, which of them the tree feeds, and where water is.
func sense(near: Array[SacredPlant], fed: Array[SacredPlant], is_water: Callable) -> void:
	var is_first := not _is_seeded
	if is_first:
		_scatter(is_water)
	for sprout in sprouts:
		var light := 0.0
		var color := Color.WHITE
		for flower in near:
			var reaching := 1.0 - to_global(sprout.spot).distance_to(flower.global_position) / light_reach
			if reaching > light:
				light = reaching
				color = flower.light_color
		sprout.wanted = Kind.LILY if sprout.chance < light * 1.6 else Kind.FERN
		if sprout.wanted == Kind.LILY:
			sprout.tint = Color.WHITE.lerp(color, 0.3)
		if is_first:
			sprout.kind = sprout.wanted
	while vines.size() < fed.size():
		vines.append(Vine.new())
	for index in range(vines.size()):
		vines[index].is_fed = index < fed.size()
		if vines[index].is_fed:
			vines[index].bloom_color = fed[index].light_color.lightened(0.25)
		if is_first:
			vines[index].climbed = 1.0


func count(kind: Kind) -> int:
	return sprouts.filter(func(sprout: Sprout) -> bool: return sprout.wanted == kind and sprout.threshold < spread).size()


func _scatter(is_water: Callable) -> void:
	_is_seeded = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(global_position)
	for attempt in range(400):
		var direction := Vector2.from_angle(rng.randf() * TAU)
		var distance := sqrt(rng.randf_range(0.12, 1.0))
		var spot := direction * distance * extent + Vector2(0, 6)
		# Keep the trunk itself visible.
		if absf(spot.x) < 34.0 and spot.y < 26.0:
			continue
		# The ground is seen at an angle, so distances up and down look shorter.
		if sprouts.any(func(other: Sprout) -> bool: return ((other.spot - spot) * Vector2(1.0, 1.9)).length() < spacing):
			continue
		if is_water.call(to_global(spot)):
			continue
		var sprout := Sprout.new()
		sprout.spot = spot
		sprout.size = rng.randf_range(0.75, 1.15) * lerpf(1.1, 0.8, distance)
		sprout.mirrored = rng.randf() < 0.5
		sprout.threshold = 0.75 * (distance - 0.34) / 0.66 * rng.randf_range(0.6, 1.0)
		sprout.chance = rng.randf()
		sprouts.append(sprout)
	sprouts.sort_custom(func(a: Sprout, b: Sprout) -> bool: return a.spot.y < b.spot.y)


func _process(delta: float) -> void:
	_time += delta
	if spread <= 0.0:
		return
	for sprout in sprouts:
		# A sprout sinks back before another kind takes its place.
		var is_changing := sprout.kind != sprout.wanted
		sprout.presence = move_toward(sprout.presence, 0.0 if is_changing else 1.0, delta / CHANGE_TIME)
		if is_changing and sprout.presence <= 0.0:
			sprout.kind = sprout.wanted
	for vine in vines:
		vine.climbed = move_toward(vine.climbed, 1.0 if vine.is_fed else 0.0, delta / CLIMB_TIME)
	if Engine.get_process_frames() % 2 == 1:
		queue_redraw()
		_behind.queue_redraw()


func _draw() -> void:
	for index in range(vines.size()):
		_draw_vine(vines[index], index)
	_draw_sprouts(self, false)


func _draw_sprouts(canvas: CanvasItem, is_behind: bool) -> void:
	for sprout in sprouts:
		if (sprout.spot.y < 0.0) != is_behind:
			continue
		var grown := sprout.presence * smoothstep(sprout.threshold, sprout.threshold + 0.25, spread)
		var texture := lily_texture if sprout.kind == Kind.LILY else fern_texture
		if grown <= 0.0 or texture == null:
			continue
		var width := (27.0 if sprout.kind == Kind.LILY else 44.0) * sprout.size
		var size := Vector2(width, width * texture.get_height() / texture.get_width())
		var sway := 0.035 * sin(_time * 0.8 + sprout.spot.x * 0.05)
		canvas.draw_set_transform(sprout.spot, sway, Vector2(-grown if sprout.mirrored else grown, grown))
		var tint := sprout.tint if sprout.kind == Kind.LILY else Color.WHITE.darkened(0.15 * sprout.chance)
		canvas.draw_texture_rect(texture, Rect2(Vector2(-size.x * 0.5, -size.y), size), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)


## Winds around the trunk. Only the parts on the front of the trunk are visible.
func _draw_vine(vine: Vine, index: int) -> void:
	var height := VINE_HEIGHT * vine.climbed * spread
	if height < 4.0:
		return
	var stem := PackedVector2Array()
	for step in range(int(height / 2.0) + 1):
		var up := step * 2.0
		var angle := index * TAU / 3.0 + up * 0.055
		var is_front := cos(angle) > -0.15
		if is_front:
			stem.append(_trunk_point(up, sin(angle)))
		if (not is_front or step == int(height / 2.0)) and stem.size() > 1:
			draw_polyline(stem, Color(0.25, 0.42, 0.32), 2.0, true)
		if not is_front:
			stem.clear()
	for step in range(1, int(height / 2.0) + 1, LEAF_STEP):
		var up := step * 2.0
		var angle := index * TAU / 3.0 + up * 0.055
		if cos(angle) <= -0.15:
			continue
		var number := step / LEAF_STEP
		var grown := smoothstep(0.0, 14.0, height - up)
		var is_bloom := number % 4 == 3
		var texture := bloom_texture if is_bloom else leaf_texture
		if texture == null:
			continue
		var side := 1.0 if number % 2 == 0 else -1.0
		draw_set_transform(_trunk_point(up, sin(angle)), side * 1.1 + 0.06 * sin(_time * 0.7 + up), Vector2.ONE * grown)
		var size := Vector2.ONE * (8.0 if is_bloom else 11.0)
		draw_texture_rect(texture, Rect2(Vector2(-size.x * 0.5, -size.y), size), false, vine.bloom_color if is_bloom else Color.WHITE)
	draw_set_transform(Vector2.ZERO)


## A place on the bark, from the left edge (-1) to the right edge (1) of the trunk.
func _trunk_point(up: float, across: float) -> Vector2:
	var half_width := 15.0 + 22.0 * exp(-up / 22.0)
	var center := 12.0 * smoothstep(10.0, 65.0, up)
	return Vector2(center + across * half_width, 4.0 - up)
