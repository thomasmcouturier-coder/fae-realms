class_name UndergrowthView
extends Node2D
## One inspectable patch. Its atlas sprites share the bank's wind material.

const GARDEN_SCALE := 1.18

var kind: String
var blueprint: BotanicalBlueprint
var accent: bool
var unfurl: float
var radius: float
var _width: float
var _mirror: float
var _previous: int
var _steps: int
var roots := PackedVector3Array()
var _stamps: Array[Sprite2D] = []
var _scales := PackedVector2Array()


func setup(cluster: GardenModel.Cluster, ground: GardenGround = null) -> void:
	kind = cluster.kind
	position = cluster.water_anchor if cluster.water_anchor.is_finite() else cluster.position
	use_parent_material = true
	var phase := (cluster.variation_seed % 991) * 0.41
	_mirror = -1.0 if (cluster.variation_seed & 64) != 0 else 1.0
	accent = cluster.accent
	_width = GARDEN_SCALE * (29.0 + 2 * sin(phase))
	# A dim or crowded weave still grows its saved ground cover. Older
	# patches predate matrix keys, so recover their art without changing v2.
	var art := cluster.matrix_kind if kind == Botany.CARPET else kind
	if art.is_empty():
		art = Botany.matrix_kind(cluster.zone, position, cluster.variation_seed)
	blueprint = BotanicalBlueprint.lookup(art)
	assert(blueprint != null, "Unregistered ground flora: " + art)
	if Botany.is_pad(kind):
		_width = 34.0
	elif blueprint.sprite != null:
		y_sort_enabled = true
		if not accent:
			_width *= 0.86
		roots = PackedVector3Array([Vector3(0, 0, 1)]) if kind == Botany.ROSE else Botany.rhizomes(cluster.variation_seed, position, ground)
		for i in roots.size():
			var root := roots[i]
			var point := Vector2(root.x, root.y)
			var side := _mirror if i % 2 == 0 else -_mirror
			var factor := root.z * _width / 30.0
			if accent:
				_stamp(cluster.zone, point + Vector2(-6 * side, -2), 16, 12, side, factor)
			_stamp("shadow", point + Vector2.UP, 33, 10, 1, factor)
			_stamp(art, point, 34, 34, side, factor)
			if accent:
				_stamp(cluster.zone, point + Vector2(4 * side, 2), 13, 8, -side, factor)
	sync_growth(cluster.growth_steps, true)
	present(1.0)


func _stamp(key: String, point: Vector2, width: float, height: float, side: float, factor: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = BotanicalAtlas.tile(key)
	sprite.use_parent_material = true
	sprite.position = point
	sprite.flip_h = side < 0
	var size := sprite.texture.get_size()
	if key != "shadow":
		sprite.offset.y = -0.41 * size.y
	_stamps.append(sprite)
	_scales.append(Vector2(width, height) * factor / size)
	add_child(sprite)


func _draw() -> void:
	if Botany.is_pad(kind):
		draw_texture_rect(blueprint.sprite, Rect2(-18, -20, 36, 36), false)
	elif blueprint != null and _stamps.is_empty():
		BotanicalPainter.new(self, blueprint).paint()


func sync_growth(steps: int, snap: bool) -> void:
	_previous = steps if snap else _steps
	_steps = steps
	radius = GroundCarpet.radius(steps)


func present(fraction: float) -> void:
	var age := lerpf(_previous, _steps, fraction)
	unfurl = 0.2 + 0.8 * smoothstep(0, Botany.UNFURL_STEPS, age)
	if _stamps.is_empty():
		scale = Vector2(_mirror, 1) * (_width / 30.0) * unfurl
	for i in _stamps.size():
		_stamps[i].scale = _scales[i] * unfurl


func hit_at(local: Vector2) -> bool:
	if Botany.is_pad(kind):
		return (local / Vector2(18, 11)).length() <= maxf(unfurl, 0.5)
	var reach := clampf(radius * 0.45, 7, 15)
	if local.length_squared() <= reach * reach:
		return true
	if blueprint == null:
		return false
	var size_factor := _width / 30.0 * unfurl
	if blueprint.sprite != null:
		var box := BotanicalPainter.STUDY.grow(-2.0)
		for root in roots:
			if box.has_point((local - Vector2(root.x, root.y)) / (size_factor * root.z)):
				return true
		return roots.is_empty() and box.has_point(local / size_factor)
	return absf(local.x) < maxf(7, (blueprint.spread + 2) * size_factor) and local.y <= 0 \
		and local.y >= -(blueprint.height + 5) * size_factor
