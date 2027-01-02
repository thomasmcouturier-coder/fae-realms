class_name BankWater
extends Polygon2D
## This polygon clips both the reflected sky and the painted proxies to playable water.

const SKY := preload("res://src/reflection/bank_sky.gdshader")
const NIGHT_SPREAD := 1.35
var kiara := ReflectionProxy.new()
var _depth := Node2D.new()
var _sky := ShaderMaterial.new()
var _stars: Array[Vector3] = []
var _trees: Array[Dictionary] = []
var _nights: Dictionary[String, Vector2] = {}
var _crescent := ""
var _night_sky := GradientTexture2D.new()
var _time := 0.0
var _touch := Vector2.INF
var _ripple := -1.0
const STAR_SECONDS := 1.8
var _returns: Array[Vector3] = []
var _iris_marks := PackedVector2Array()
@onready var pads: Node2D = $Pads
@onready var _shallows: Node2D = $Shallows/Canvas/Paint
@onready var _surface: Node2D = $Reflection


func _ready() -> void:
	# Children hold garden-space anchors while the polygon clips their pads.
	pads.transform = transform.affine_inverse()
	_sky.shader = SKY
	material = _sky
	_shallows.draw.connect(_draw_shallows)
	_surface.draw.connect(_draw_surface)
	# Keep the night wash behind the chase and the ripples in front.
	_depth.show_behind_parent = true
	_depth.draw.connect(_draw_depth)
	_surface.add_child(_depth)
	_surface.add_child(kiara)
	var dusk := Gradient.new()
	dusk.offsets = PackedFloat32Array([0.0, 0.32, 0.56, 0.76, 0.9, 1.0])
	dusk.colors = PackedColorArray([Color("202345"), Color("323564f5"),
		Color("544c8dc0"), Color("6964aa63"), Color("7776bb1c"), Color("7776bb00")])
	_night_sky.gradient = dusk
	_night_sky.fill = GradientTexture2D.FILL_RADIAL
	_night_sky.fill_from = Vector2(0.5, 0.5)
	_night_sky.fill_to = Vector2(1, 0.5)


func sync(plants: Array[GardenModel.Plant], sources: Array[GardenModel.Source],
		contacts: Dictionary[String, Vector2], trees: Array[Dictionary], nacreous := false) -> void:
	_sky.set_shader_parameter(&"u_nacreous_strength", 1.0 if nacreous else 0.0)
	_stars.clear()
	_nights.clear()
	for plant in plants:
		if plant.kind in ["broadleaf", "pine"] or not plant.lifecycle.is_mature():
			continue
		if plant.kind == "red" and contacts.has(plant.id):
			_nights[plant.id] = contacts[plant.id]
		# Round the rectangular garden map into the open centre of this pond.
		var p := plant.position / PondBank.BOUNDS.size * 2.0 - Vector2.ONE
		var spot := p * Vector2(sqrt(1.0 - p.y*p.y*0.5), sqrt(1.0 - p.x*p.x*0.5)) * Vector2(137, 33)
		_stars.append(Vector3(spot.x, spot.y, plant.charge))
	_crescent = ""
	for source in sources:
		if source.kind == "moonbell" and _nights.has(source.owner_id):
			_crescent = source.owner_id
			break
	_trees.clear()
	for tree in trees:
		if tree.distance < 135.0:
			_trees.append(tree)


# A short-lived reflection only. Never store energy or unbounded star history.
func receive_seed(shore: Vector2, started: float) -> void:
	if _returns.size() >= 12:
		_returns.pop_front()
	var p := transform.affine_inverse() * shore
	_returns.append(Vector3(p.x, p.y, started))


func present(time: float, pointer := Vector2.INF) -> void:
	_time = time
	kiara.present(time)
	for i in range(_returns.size() - 1, -1, -1):
		if time - _returns[i].z >= STAR_SECONDS:
			_returns.remove_at(i)
	if not pointer.is_finite():
		_touch = Vector2.INF
	elif not _touch.is_finite() or (_time - _ripple > 0.12 and _touch.distance_to(pointer) > 5):
		_touch = pointer
		_ripple = time
	_sky.set_shader_parameter("seconds", time)
	_depth.queue_redraw()
	_surface.queue_redraw()


# A static layer below the moving reflections. The water polygon clips the
# outer half of each wash, including the notches in the northeast and southwest.
func _draw_shallows() -> void:
	var edge := polygon.duplicate()
	edge.append(edge[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 817
	for i in 12:
		var t := i / 11.0
		var color := Color("315e64").lerp(Color("c3a058"), t * t)
		color.a = 0.05 + t * 0.24
		_shallows.draw_polyline(edge, color, 42 - i * 3.4, true)
	_shallows.draw_polyline(edge, Color("403a378c"), 4.0, true)
	for i in polygon.size():
		var a := edge[i]
		var b := edge[i + 1]
		var inward := -a.direction_to(b).orthogonal()
		# Glints in the olive shelf follow the surface, even on a sloping bank.
		for j in ceili(a.distance_to(b) / 16.0):
			var p := a.lerp(b, rng.randf()) + inward * rng.randf_range(4.0, 14.0)
			var width := rng.randf_range(2.0, 8.0)
			var tint := Color("e8e6a789") if rng.randf() < 0.55 else Color("33595460")
			var glimmer := a.lerp(b, rng.randf()) + inward * rng.randf_range(2.0, 7.0)
			_shallows.draw_circle(glimmer, 2.2, Color("d6af6144"), true, -1, true)
			_shallows.draw_line(p, p + Vector2(width, 0), tint, 1.1, true)
			_shallows.draw_line(p + Vector2(-3, 1.6), p + Vector2(-1, 1.6), tint, 0.9, true)


# The same shoreline point that drains the flower anchors a little inverted shoot.
# Aim into the basin even at the narrow ends. Water clips all of this ink.
func _draw_night(anchor: Vector2, budding: bool) -> void:
	var inward := (-anchor * Vector2(0.23, 1)).normalized()
	var drift := sin(_time * 1.5 + anchor.x)
	var center := anchor + inward * (13.0 + 12.0 * absf(inward.x))
	# A south-bank flower rises in front of its own reflection.
	if anchor.y > 25:
		center.x += 24 if anchor.x < 0 else -24
	var extent := Vector2(78 + 2 * drift, 43) if budding else Vector2(60 + 3 * drift, 33)
	extent *= NIGHT_SPREAD
	var tint := Color.WHITE if budding else Color("ffffffb0")
	_depth.draw_texture_rect(_night_sky, Rect2(center - extent * 0.5, extent), false, tint)
	var tip := center + Vector2(drift, 0)
	var fork := anchor.lerp(tip, 0.56) + inward.orthogonal() * 2
	_depth.draw_polyline(PackedVector2Array([anchor, fork, tip]), Color("b9dfd9bc"), 1.4, true)
	for side: int in [-1, 1]:
		var across := inward.orthogonal() * side
		_depth.draw_colored_polygon(PackedVector2Array([fork, fork + across * 4 + inward * 4,
			fork + across * 9 + inward * 3, fork + across * 5]), Color("80b1c9b8"))
	# Keep one strong cue on the shoot carrying the first bud.
	if budding:
		_depth.draw_circle(tip, 9, Color("bf9fff26"), true, -1, true)
		_depth.draw_circle(tip, 5.7, Color("ffefbf"), true, -1, true)
		_depth.draw_circle(tip + Vector2(2.2, -1.6), 4.9, Color("323564"), true, -1, true)
	else:
		_depth.draw_circle(tip, 3, Color("c5dfff60"), true, -1, true)
		_depth.draw_circle(tip, 1.5, Color("fff1d6"), true, -1, true)
	for p: Vector2 in [Vector2(-16, 1), Vector2(12, -5), Vector2(18, 4), Vector2(-8, 7)]:
		var star := center + p + Vector2(0, 2 * sin(anchor.x + p.x))
		var r := 1.5 + 0.6 * sin(_time * 2 + star.x)
		_depth.draw_line(star - Vector2.UP * r, star + Vector2.UP * r, Color("ffefef"), 1, true)
		_depth.draw_line(star - Vector2.RIGHT * r, star + Vector2.RIGHT * r, Color("c1eaff"), 1, true)
	for i in 3:
		var glint := center + Vector2((i - 1) * 15 + drift * 2, 10 - abs(i - 1) * 2)
		_depth.draw_line(glint - Vector2(5, 0), glint + Vector2(4, 0), Color("bee8ff88"), 1, true)


func _draw_returns() -> void:
	for wave in _returns:
		var anchor := Vector2(wave.x, wave.y)
		var t := clampf((_time - wave.z) / STAR_SECONDS, 0, 1)
		var inward := (-anchor * Vector2(0.28, 1)).normalized()
		var center := anchor + inward * (2 + t * 17)
		var silver := Color(0.75, 0.97, 1.0, 0.85 * (1 - t))
		_surface.draw_set_transform(center, 0, Vector2(1, 0.48))
		_surface.draw_arc(Vector2.ZERO, 3 + 28 * t, 0, TAU, 36, silver, 1.5, true)
		_surface.draw_arc(Vector2.ZERO, 1 + 17 * t, 0, TAU, 28, Color(silver, silver.a * 0.65), 1, true)
		_surface.draw_set_transform(Vector2.ZERO)
		var r := (3 + 5 * sin(t * PI)) * (1 - t)
		_surface.draw_circle(center, 1.6 * r, Color(0.67, 0.8, 1.0, 0.18 * (1 - t)))
		_surface.draw_line(center - Vector2.UP * r, center + Vector2.UP * r, silver, 1.5, true)
		_surface.draw_line(center - Vector2.RIGHT * r, center + Vector2.RIGHT * r, silver, 1.5, true)


func clear_garden() -> void:
	kiara.bind(&"", Vector2.ZERO)
	_returns.clear()
	_iris_marks.clear()
	_touch = Vector2.INF
	_ripple = -1.0


func reflect_iris(shore: Vector2) -> void:
	_iris_marks.append(transform.affine_inverse() * shore)


func _draw_depth() -> void:
	for id in _nights:
		if id != _crescent:
			_draw_night(transform.affine_inverse() * _nights[id], false)
	if not _crescent.is_empty():
		_draw_night(transform.affine_inverse() * _nights[_crescent], true)
	for tree in _trees:
		var anchor: Vector2 = transform.affine_inverse() * tree.anchor
		# Foreshorten into the basin. At the two pointed ends the nearest edge
		# normal alone would send most of the canopy outside the mask.
		var inward := -anchor.normalized()
		var direction: Vector2 = inward.lerp(tree.facing, 0.27).normalized()
		var depth: float = (22.0 + absf(inward.x) * 58.0) * tree.height
		var tip := anchor + direction * depth + Vector2(tree.lean * 0.4, sin(_time) * 0.8)
		var fork := anchor.lerp(tip, 0.62)
		_depth.draw_polyline(PackedVector2Array([anchor, fork, tip]), Color("31496d55"), 8, true)
		for side: int in [-1, 1]:
			_depth.draw_line(fork, tip + Vector2(side * 21 * tree.width, -5 * tree.height), Color("31496d55"), 3, true)
		var size := Vector2(85 * tree.width, 31 * tree.height)
		var extent := Vector2(-size.x if tree.flip_h else size.x, -size.y)
		_depth.draw_texture_rect(tree.silhouette, Rect2(tip - size * 0.5, extent), false, Color("647aa079"))


func _draw_surface() -> void:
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
	for mark in _iris_marks:
		var inward := (-mark * Vector2(0.25, 1)).normalized()
		for i in 3:
			var center := mark + inward * (4 + 4 * i) + Vector2(sin(_time + i), 0)
			var span := Vector2(5 - i, 0)
			_surface.draw_line(center - span, center + span, Color("ffda8eb0"), 1.5, true)
	_draw_returns()
	for star in _stars:
		var center := Vector2(star.x, star.y)
		var radius := 1.7 + star.z + 0.4 * sin(_time + star.x)
		_surface.draw_circle(center, radius * 2.3, Color("def7ff47"))
		_surface.draw_line(center - Vector2.RIGHT * radius, center + Vector2.RIGHT * radius, Color.WHITE, 1, true)
		_surface.draw_line(center - Vector2.UP * radius, center + Vector2.UP * radius, Color.WHITE, 1, true)
