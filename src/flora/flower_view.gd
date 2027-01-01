class_name FlowerView
extends Node2D

const RED := preload("res://art/flora/red.png")
const PETALS := preload("res://art/flora/petals.png")
const MOONBELL := preload("res://art/flora/moonbell.png")

const MERGE_SECONDS := 0.42
const INK := Color("2b2630c4")
# Each shoot has its own node on the stem, bend and socket. Keep the flower art upright.
enum Shoot { SPUR, PENDANT, NEST, SPIRE, LEAF, BASAL }
const FORMS := [
	# A flowering spur on the upper stem.
	{"at": Vector2(28, -27), "tilt": 0.19, "size": Vector2(0.94, 1.13),
		"from": Vector2(-3, -22), "bend": Vector2(13, -30)},
	# A hooked stalk over the left leaf, suspending the cup by its outer lip.
	{"at": Vector2(-32, -22), "tilt": -0.24, "size": Vector2(1.04, 0.90),
		"from": Vector2(-4, -24), "bend": Vector2(-25, -47)},
	# Nestled against a low curled leaf.
	{"at": Vector2(-21, -17), "tilt": 0.14, "size": Vector2(1.08, 0.90),
		"from": Vector2(-3, -18), "bend": Vector2(-5, -5)},
	# A tall, narrow head on a rising shoot.
	{"at": Vector2(-29, -35), "tilt": -0.10, "size": Vector2(0.92, 1.18),
		"from": Vector2(-2, -12), "bend": Vector2(-15, -3)},
	# The starter's short fork follows the illustrated leaf.
	{"at": Vector2(25, -22), "tilt": 0.0, "size": Vector2.ONE,
		"from": Vector2(-1, -13), "bend": Vector2(4, -7)},
	# A broad head just above the roots.
	{"at": Vector2(20, -16), "tilt": -0.16, "size": Vector2(1.09, 0.88),
		"from": Vector2(0, -5), "bend": Vector2(4, -3)},
]

# Same Shoot order as the lotus forms. A pendant hangs from the tip of
# the arch. Other stems meet the calyx below the open, paper-thin husk.
const HUSKS := [
	{"at": Vector2(41, -28), "tilt": 0.14, "size": Vector2(1, 0.96),
		"from": Vector2(-3, -16), "bend": Vector2(16, -3)},
	{"at": Vector2(-35, -24), "tilt": -0.12, "size": Vector2(-1, 1.06),
		"from": Vector2(-4, -29), "bend": Vector2(-15, -55)},
	{"at": Vector2(40, -15), "tilt": 0.19, "size": Vector2(0.98, 0.94),
		"from": Vector2(-1, -10), "bend": Vector2(10, -1)},
	{"at": Vector2(-35, -46), "tilt": -0.23, "size": Vector2(-1, 1.1),
		"from": Vector2(-4, -19), "bend": Vector2(-18, -14)},
	{"at": Vector2(46, -43), "tilt": 0.09, "size": Vector2(1.04, 1),
		"from": Vector2(-4, -37), "bend": Vector2(2, -82)},
	{"at": Vector2(-38, -17), "tilt": 0.12, "size": Vector2(-1.04, 0.96),
		"from": Vector2(-1, -7), "bend": Vector2(-18, -1)},
]

var _shoot: Shoot
var _pod := Transform2D.IDENTITY
var is_moonbell := false
var _phase := 0.0
var _previous := Vector3.ZERO
var _current := Vector3.ZERO
var _stem := Transform2D.IDENTITY
var shown_charge := 0.0
var shown_dew := 0.0
var _merge_start := -INF
var _merge_age := INF
var contact := Vector2.INF

# The renderer can turn the whole socket inward, including while it is empty.
var socket_edge := Vector2.INF
## The local origin is shared by the painted socket, the seed and its unlifted hit.
var socket_pose := Transform2D.IDENTITY


func sync(plant: GardenModel.Plant, snap: bool, shore: Vector2) -> void:
	contact = shore - plant.position
	is_moonbell = plant.kind == "moonbell"
	var forms := HUSKS if is_moonbell else FORMS
	_shoot = (plant.variation_seed % forms.size()) as Shoot
	var form: Dictionary = forms[_shoot]
	_pod = Transform2D(form.tilt, form.size, 0, form.at)
	_phase = (plant.variation_seed % 127) * 0.37
	_previous = _current
	_current = Vector3(plant.lifecycle.growth_steps, plant.charge, plant.condensation / CircuitSolver.DEW_THRESHOLD)
	# A physical bead replaces the two halves on the committing step.
	if _current.z == 0:
		_previous.z = 0
	if snap:
		_previous = _current
		shown_dew = _current.z
	if snap or _current.z == 0:
		_merge_start = -INF


func present(time: float, fraction: float) -> void:
	var shown := _previous.lerp(_current, fraction)
	shown_charge = shown.y
	if _approach(shown_dew) < 0.95 and _approach(shown.z) >= 0.95:
		_merge_start = time
	_merge_age = time - _merge_start
	shown_dew = shown.z
	var growth := lerpf(0.24, 1.0, shown.x / PlantLifecycle.MATURITY_STEPS)
	var lean := 0.033 * sin(_phase + time * 1.6) + 0.038 * cos(_phase)
	_stem = Transform2D(lean, Vector2.ONE * growth, 0.0, Vector2.ZERO)
	socket_pose = _stem * _pod
	if socket_edge.is_finite():
		socket_pose.origin = socket_edge * growth
	queue_redraw()


func in_socket(kind: String) -> bool:
	return kind == ("moonbell" if is_moonbell else "red")


func attachment(kind: String) -> Vector2:
	if in_socket(kind):
		return socket_pose.origin
	return _stem * resting_offset(kind)


func resting_offset(kind: String) -> Vector2:
	if kind == "dew":
		if is_moonbell:
			return Vector2(12, -13) if _pod.origin.x < 0 else Vector2(-13, -19)
		# Leave room for the bud and bead hit circles plus the 3 px hover margin.
		return Vector2(13, -14) if _pod.origin.x < 0 else Vector2(-10, -13)
	if kind == "moonbell" and not is_moonbell:
		return Vector2(32, -36) if _pod.origin.x < 0 else Vector2(-28, -36)
	return _pod.origin


func hit_at(point: Vector2) -> bool:
	var local := _stem.affine_inverse() * point
	var head := Vector2(9, -40) if is_moonbell else Vector2(4, -44)
	return point.length() <= 10.0 or local.distance_to(head) <= 20.0 or (
		absf(local.x) <= 8.0 and local.y >= -42.0 and local.y <= 0.0
	)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 16, Color("19363365"))
	if contact.is_finite():
		draw_set_transform(Vector2.ZERO)
		_draw_runner()
	draw_set_transform_matrix(_stem)
	if is_moonbell:
		_draw_bell()
	else:
		var rect := Rect2(-19, -62, 44, 62)
		draw_texture_rect(RED, rect, false)
		draw_texture_rect(PETALS, rect, false, Color(1.28, 1.38, 1.05, 0.7 * shown_charge))
		_draw_socket()
	if shown_dew > 0 and contact.is_finite():
		draw_set_transform(Vector2.ZERO)
		_draw_condensation()


func _draw_runner() -> void:
	var side := contact.orthogonal().normalized()
	var bend := contact * 0.53 + side * 3
	var runner := PackedVector2Array([Vector2.ZERO, bend, contact])
	draw_polyline(runner, Color("314336"), 3.0, true)
	draw_polyline(runner, Color("9bc895"), 1.4, true)
	_leaf(contact, side * 8 - contact.normalized() * 5)
	_leaf(contact, -side * 7 - contact.normalized() * 4)


func _approach(progress: float) -> float:
	return smoothstep(0.23, 0.77, progress)


# Both pieces are crops of the physical bead. Only committed discharge moves them.
func _draw_condensation() -> void:
	var leaf := attachment("dew")
	var meeting := contact.lerp(leaf, 0.5) + Vector2(signf(leaf.x) * 12, -4)
	var approach := _approach(shown_dew)
	var settle := smoothstep(0.77, 1.0, shown_dew)
	var joined := meeting.lerp(leaf, settle)
	var top := leaf.lerp(joined, approach)
	var bottom := contact.lerp(joined, approach)
	# A single ripple as the halves meet. Simulated progress owns the drop,
	# cosmetic time only fades the light.
	if _merge_age < MERGE_SECONDS:
		var phase := _merge_age / MERGE_SECONDS
		var radius := 7.0 + 10.0 * phase
		var light := Color(0.82, 1.0, 0.94, 0.82 * sin(PI * phase))
		draw_arc(meeting, radius, -2.7, 0.2, 24, light, 1.2, true)
		draw_arc(meeting, radius, 0.65, 2.78, 20, light, 1.2, true)
	var texture: Texture2D = FloraRenderer.MATERIALS["dew"]
	var size := texture.get_size()
	var width: float = FloraRenderer.WIDTHS["dew"]
	var scale_factor := (width / size.x) * smoothstep(0.0, 0.58, shown_dew)
	var half := Vector2(size.x, size.y * 0.6)
	var glow := smoothstep(0.0, 0.6, shown_dew) * (1.0 - settle)
	var lower := Vector2(0, size.y - half.y)
	for point: Vector2 in [top, bottom]:
		draw_circle(point, 10, Color(0.60, 0.93, 1, 0.14 * glow), true, -1, true)
	# Overlap the two crops at the waist. Round the cut edges while apart.
	draw_texture_rect_region(texture, Rect2(top - size * 0.5 * scale_factor, half * scale_factor),
		Rect2(Vector2.ZERO, half))
	draw_texture_rect_region(texture, Rect2(bottom + (lower - size * 0.5) * scale_factor, half * scale_factor),
		Rect2(lower, half))
	var gap := top.distance_to(bottom)
	if gap > 3:
		var rim := size.y * 0.1 * scale_factor
		var radius := size.x * 0.39 * scale_factor
		for edge: Vector2 in [top + Vector2.DOWN * rim, bottom + Vector2.UP * rim]:
			draw_set_transform(edge, 0, Vector2(1, 0.48))
			draw_circle(Vector2.ZERO, radius, Color("695da1"), true, -1, true)
			draw_circle(Vector2.ZERO, radius * 0.79, Color("a1efff"), true, -1, true)
			draw_circle(Vector2.LEFT * radius * 0.43, radius * 0.25, Color.WHITE, true, -1, true)


func _draw_bell() -> void:
	draw_texture_rect(MOONBELL, Rect2(-18, -59, 49, 59), false)
	if _pod.origin.x < 0:
		_leaf(Vector2(-1, -5), Vector2(24, -5))
	var heel := Vector2(-3.5, 12)
	var tip := Vector2(5.7, -19)
	var form: Dictionary = HUSKS[_shoot]
	var hanging := _shoot in [Shoot.PENDANT, Shoot.LEAF] and not socket_edge.is_finite()
	var base := _stem.affine_inverse() * (socket_pose * (tip if hanging else heel))
	var side := signf(base.x)
	var bend: Vector2 = Vector2(side * 12, -4) if socket_edge.is_finite() else form.bend
	var turn := base + (Vector2(-side * 8, -17) if hanging else Vector2(-side * 9, 9))
	var stem := _curve(form.from, bend, turn, base)
	draw_polyline(stem, INK, 2.8, true)
	draw_polyline(stem, Color("a3bc80"), 1.4, true)
	_leaf(stem[5], Vector2(side * 7, 7 if hanging else -8))
	if _shoot in [Shoot.LEAF, Shoot.SPIRE]:
		_leaf(stem[8], Vector2(-side * 9, -3))
	draw_set_transform_matrix(socket_pose)
	# Two papery ribs meet above the curled sprout. Daylight shows through.
	var left := _curve(heel, Vector2(-14, 5), Vector2(-11, -7), Vector2(-6, -12))
	left.append_array(_curve(left[-1], Vector2(-2, -16), Vector2(3, -16), tip).slice(1))
	var right := _curve(heel, Vector2(2, 9), Vector2(10, 9), Vector2(10.6, 0))
	right.append_array(_curve(right[-1], Vector2(11, -7), Vector2(5.8, -11), tip).slice(1))
	draw_polyline(left, INK, 2.6, true)
	draw_polyline(right, INK, 2.6, true)
	draw_polyline(left, Color("fff0bc"), 1.35, true)
	draw_polyline(right, Color("daba80"), 1.45, true)
	draw_polyline(right.slice(6, 15), Color("fff0cc"), 0.9, true)
	if not hanging:
		draw_line(tip, tip + Vector2(2.7, -2.4), Color("f8e7aa"), 1.1, true)
	_leaf(heel + Vector2(-1, 1), Vector2(5, -5))


static func _curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array()
	for i in 13:
		path.append(a.bezier_interpolate(b, c, d, i / 12.0))
	return path


func _draw_shoot() -> void:
	var form: Dictionary = FORMS[_shoot]
	var start: Vector2 = form.from
	var bend: Vector2 = form.bend
	var hanging := _shoot == Shoot.PENDANT and not socket_edge.is_finite()
	var joint := Vector2(-10, 3) if hanging else Vector2(-2, 12.8)
	var base := _stem.affine_inverse() * (socket_pose * joint)
	var turn := base + Vector2(-signf(base.x) * 5, 5)
	if hanging:
		turn = base + Vector2(-6, -15)
	elif _shoot == Shoot.SPUR:
		turn = base + Vector2(-6, -7)
	elif _shoot == Shoot.BASAL:
		turn = base + Vector2(-7, 1)
	var fork := PackedVector2Array()
	for i in 17:
		fork.append(start.bezier_interpolate(bend, turn, base, i / 16.0))
	draw_polyline(fork, Color("2b2630ce"), 2.8, true)
	draw_polyline(fork, Color("90a974"), 1.4, true)
	match _shoot:
		Shoot.SPUR:
			_leaf(fork[10], Vector2(-2, -9))
			_leaf(fork[11], Vector2(-6, 7))
		Shoot.PENDANT:
			_leaf(fork[8], Vector2(-6, -8))
		Shoot.NEST:
			_leaf(fork[7], Vector2(-13, 4))
		Shoot.SPIRE:
			_leaf(fork[10], Vector2(-14, -4))
			_leaf(fork[12], Vector2(5, -11))
		Shoot.LEAF:
			_leaf(fork[3], Vector2(8, -5))
		Shoot.BASAL:
			_leaf(fork[5], Vector2(10, -7))
			_leaf(fork[10], Vector2(-6, -4))


func _leaf(start: Vector2, reach: Vector2) -> void:
	var vein := start + reach * 0.48
	var side := reach.orthogonal() * 0.29
	var leaf := PackedVector2Array([start, vein + side, start + reach,
		vein + reach * 0.17 - side * 0.8, vein - side * 0.65, start])
	draw_colored_polygon(leaf, Color("87a574"))
	draw_polyline(leaf, Color("405442"), 0.9, true)
	draw_line(start, vein + side * 0.3, Color("c2cf90"), 1.1, true)


func _draw_socket() -> void:
	_draw_shoot()
	draw_set_transform_matrix(socket_pose)
	var cup := PackedVector2Array([Vector2(-11.7, 2), Vector2(-10, -0.5),
		Vector2(-6, -1.6), Vector2(-1, -1), Vector2(6, -2), Vector2(9, -1.7),
		Vector2(11, 0), Vector2(11.3, 4), Vector2(9, 9.5), Vector2(7, 11.5),
		Vector2(3, 12), Vector2(-1, 14), Vector2(-5, 13.5), Vector2(-8, 11),
		Vector2(-11, 6), Vector2(-11.7, 2)])
	draw_colored_polygon(cup, Color("879355"))
	draw_polyline(cup, INK, 1.0, true)
	var bed := PackedVector2Array([Vector2(-10, 2), Vector2(-6, 0), Vector2(0, 0.6),
		Vector2(6, -0.5), Vector2(9.5, 1), Vector2(8, 4.5), Vector2(1, 7),
		Vector2(-6, 6), Vector2(-10, 2)])
	draw_colored_polygon(bed, Color("49333a"))
	draw_polyline(bed, Color("bbbf77"), 1.4, true)
	# Two shaded pores and a crease suggest a face under the single seed bed.
	for side in [-1, 1]:
		var pore := Vector2(side * 6, 7.5)
		draw_circle(pore, 2, Color("393a36"), true, -1, true)
		draw_line(pore + Vector2(-1, 2), pore + Vector2(1, 2), Color("b8c47c"), 0.9, true)
	draw_polyline(PackedVector2Array([Vector2(-3.6, 12), Vector2(-1.5, 10.4),
		Vector2(1, 10.2), Vector2(2.7, 11)]), Color("3a3635"), 1.35, true)
	_draw_rim(self, false)


# Overlay the red lip or highlight the open husk when the seed lifts.
func draw_socket_front(canvas: Node2D, lifted: bool) -> void:
	# The attachment has already translated to the anchor. Only the lip tilts with the stalk.
	var basis := socket_pose
	basis.origin = Vector2.ZERO
	canvas.draw_set_transform_matrix(basis)
	if is_moonbell:
		if lifted:
			canvas.draw_polyline(_curve(Vector2(-8, 6), Vector2(-3, 13), Vector2(5, 10),
				Vector2(8, 5)), Color("ffe884d0"), 1.3, true)
	else:
		_draw_rim(canvas, lifted)
	canvas.draw_set_transform(Vector2.ZERO)


static func _draw_rim(canvas: Node2D, lifted: bool) -> void:
	var rim := PackedVector2Array([Vector2(-9, 3), Vector2(-6, 4.5), Vector2(-2, 5.1),
		Vector2(2, 4.9), Vector2(6, 3.9), Vector2(9, 2)])
	if lifted:
		canvas.draw_polyline(rim, Color("ffe884d0"), 1.3, true)
		return
	var lip := rim + PackedVector2Array([Vector2(5, 6.5), Vector2(0, 8.2), Vector2(-5, 7.2)])
	canvas.draw_colored_polygon(lip, Color("aeba70"))
	canvas.draw_polyline(rim, INK, 1.0, true)
	canvas.draw_polyline(PackedVector2Array([Vector2(-8, 4.9), Vector2(-4, 6.4),
		Vector2(1, 6.6), Vector2(7, 4.6)]), Color("e1dd8d"), 1.0, true)
