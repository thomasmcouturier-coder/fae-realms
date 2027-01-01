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
var _shoots: Array[Sprite2D] = []
var _base_scales := PackedVector2Array()
var _base_roots := PackedVector3Array()
var context: ClusterContext


func setup(cluster: GardenModel.Cluster, ground: GardenGround = null, host: UndergrowthView = null) -> void:
	kind = cluster.kind
	position = cluster.water_anchor if cluster.water_anchor.is_finite() else cluster.position
	use_parent_material = true
	var phase := (cluster.variation_seed % 991) * 0.41
	_mirror = -1.0 if (cluster.variation_seed & 64) != 0 else 1.0
	accent = cluster.accent
	_width = GARDEN_SCALE * (29.0 + 2 * sin(phase))
	var art := cluster.matrix_kind if kind == Botany.CARPET else kind
	var morph := hash([cluster.variation_seed, position])
	if cluster.wash_only or art.is_empty():
		# No detached contact shadow or fallback plate on a wash-only patch.
		hide()
		sync_growth(cluster.growth_steps, true)
		return
	if art == "clover_turf":
		art = "ribbon_sedge"
	blueprint = BotanicalBlueprint.lookup(art)
	assert(blueprint != null, "Unregistered ground flora: " + art)
	if Botany.is_pad(kind):
		_width = 34.0
	elif blueprint.sprite != null:
		y_sort_enabled = true
		if not accent:
			_width *= 0.82 + 0.16 * float(morph % 11) / 10
		if kind == Botany.ROSE:
			# A single spreading plate, rooted at the exact point the player chose.
			z_index = 3
			_width = 46.0
			roots = PackedVector3Array([Vector3(0, 0, 1)])
		else:
			roots = Botany.rhizomes(cluster.variation_seed, position, ground)
		_base_roots = roots.duplicate()
		for i in roots.size():
			var root := roots[i]
			var point := Vector2(root.x, root.y)
			var side := _mirror if i % 2 == 0 else -_mirror
			var factor := root.z * _width / 30.0
			if accent:
				_stamp(cluster.zone, point + Vector2(-6 * side, -2), 16, 12, side, factor)
				_stamp("shadow", point + Vector2.UP, 33, 10, 1, factor)
				_shoots.append(_stamp(art, point, 40, 40, side, factor))
				_stamp(cluster.zone, point + Vector2(4 * side, 2), 13, 8, -side, factor)
			else:
				var key := BotanicalAtlas.low_cover(art, cluster.zone, morph, i)
				var height := 36.0 if i == 0 else 20.0 + (morph >> (i * 3)) % 9
				# The incoming seed unfurls independently. Mix miniature shoots
				# of its host into the lower leaf layer around the mature crown.
				if host != null and host.accent and host.kind != Botany.ROSE and i % 2 == 0:
					key = host.kind
					height = 30.0 if i == 0 else 23.0
				_shoots.append(_stamp(key, point, height * (0.96 + 0.12 * cos(phase + i)), height, side, factor))
	sync_growth(cluster.growth_steps, true)
	present(1.0)


func _stamp(key: String, point: Vector2, width: float, height: float, side: float, factor: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = BotanicalAtlas.tile(key)
	if key in ["toadstools", "shadow"]:
		sprite.set_instance_shader_parameter(&"wind_response", 0.0)
	sprite.use_parent_material = true
	sprite.position = point
	sprite.flip_h = side < 0
	var size := sprite.texture.get_size()
	if key != "shadow":
		sprite.offset.y = -0.41 * size.y
	_stamps.append(sprite)
	_scales.append(Vector2(width, height) * factor / size)
	_base_scales.append(_scales[-1])
	add_child(sprite)
	return sprite


func adapt(layout: ClusterContext, ground: GardenGround) -> void:
	context = layout
	# Compatibility batches identical modulation. Apply open light per
	# instance so a shade gradient doesn't split every overlapping clump.
	var open_light := layout.tint / ClusterContext.SHADE
	for stamp in _stamps:
		stamp.self_modulate = ClusterContext.SHADE
		stamp.set_instance_shader_parameter(&"open_light", open_light)
	if kind == Botany.ROSE:
		_shoots[0].self_modulate = Color.WHITE
		_shoots[0].set_instance_shader_parameter(&"open_light", Color(1.2, 1.15, 1.08))
		return
	# Measure from the shoot group, including any inland shift at the shore.
	var center := Vector2.ZERO
	for root in _base_roots:
		center += Vector2(root.x, root.y)
	center /= _base_roots.size()
	for i in _shoots.size():
		var base := _base_roots[i]
		var offset := Vector2(base.x, base.y) - center
		var point := center + layout.spread(offset)
		if not ground.refusal(position + point, 2).is_empty():
			point = Vector2(base.x, base.y)
		var stem := _shoots[i]
		var index := stem.get_index()
		var delta := point - stem.position
		if accent:
			# The grass and shadow travel with the stem's foot.
			for j in [index - 2, index - 1, index + 1]:
				_stamps[j].position += delta
		stem.position = point
		roots[i] = Vector3(point.x, point.y, base.z)
		var posture := layout.shoot(offset.x)
		stem.rotation = posture.y
		_scales[index] = _base_scales[index] * Vector2(layout.width(offset.x), posture.x)
		stem.scale = _scales[index] * unfurl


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
		for stem in _shoots:
			var box := stem.get_rect()
			if box.grow(-box.size.x * 0.06).has_point(stem.transform.affine_inverse() * local):
				return true
		return false
	return absf(local.x) < maxf(7, (blueprint.spread + 2) * size_factor) and local.y <= 0 \
		and local.y >= -(blueprint.height + 5) * size_factor
