class_name FlowerView
extends Node2D

const RED := preload("res://art/flora/red.png")
const PETALS := preload("res://art/flora/petals.png")
const MOONBELL := preload("res://art/flora/moonbell.png")

const INK := Color("2b2630c4")
const POD_OFFSETS := [Vector2(28, -27), Vector2(25, -22), Vector2(22, -18)]

var _facing := Vector2.ONE
var _pod := Vector2.ZERO
var _bell := false
var _phase := 0.0
var _previous := Vector2.ZERO
var _current := Vector2.ZERO
var _stem := Transform2D.IDENTITY
var shown_charge := 0.0

# The renderer can turn the whole socket inward, including while it is empty.
var socket_edge := Vector2.INF
## The local origin is shared by the painted socket, the seed and its unlifted hit.
var socket_pose := Transform2D.IDENTITY


func sync(plant: GardenModel.Plant, snap: bool) -> void:
	_bell = plant.kind == "moonbell"
	# Mirror the whole red shoot so the bud and dew always sit opposite the socket.
	_facing = Vector2(-1, 1) if not _bell and plant.variation_seed % 4 < 2 else Vector2.ONE
	_pod = POD_OFFSETS[plant.variation_seed % POD_OFFSETS.size()]
	_phase = (plant.variation_seed % 127) * 0.37
	_previous = _current
	_current = Vector2(plant.lifecycle.growth_steps, plant.charge)
	if snap:
		_previous = _current


func present(time: float, fraction: float) -> void:
	var shown := _previous.lerp(_current, fraction)
	shown_charge = shown.y
	var growth := lerpf(0.24, 1.0, shown.x / PlantLifecycle.MATURITY_STEPS)
	var lean := 0.033 * sin(_phase + time * 1.6) + 0.038 * cos(_phase)
	_stem = Transform2D(lean, _facing * growth, 0.0, Vector2.ZERO)
	if not _bell:
		socket_pose = _stem.translated_local(_pod)
		if socket_edge.is_finite():
			socket_pose.origin = socket_edge * growth
	queue_redraw()


func attachment(kind: String) -> Vector2:
	if kind == "red":
		return socket_pose.origin
	return _stem * _offset(kind)


func resting_offset(kind: String) -> Vector2:
	return _facing * _offset(kind)


func _offset(kind: String) -> Vector2:
	if kind == "dew":
		return Vector2(-13, -19)
	if kind == "moonbell" and not _bell:
		return Vector2(-21, -36)
	return Vector2(27, -22) if _bell else _pod


func hit_at(point: Vector2) -> bool:
	var local := _stem.affine_inverse() * point
	var head := Vector2(9, -40) if _bell else Vector2(4, -44)
	return point.length() <= 10.0 or local.distance_to(head) <= 20.0 or (
		absf(local.x) <= 8.0 and local.y >= -42.0 and local.y <= 0.0
	)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 16, Color("19363365"))
	draw_set_transform_matrix(_stem)
	if not _bell:
		var rect := Rect2(-19, -62, 44, 62)
		draw_texture_rect(RED, rect, false)
		draw_texture_rect(PETALS, rect, false, Color(1.28, 1.38, 1.05, 0.7 * shown_charge))
		_draw_socket()
		return
	draw_texture_rect(MOONBELL, Rect2(-18, -59, 49, 59), false)
	var base := Vector2(0, -8)
	var tip := Vector2(40, -17)
	var curve := PackedVector2Array([base, tip + Vector2(-24, 4), tip + Vector2(-14, 3),
		tip + Vector2(-6, 4), tip, tip + Vector2(-5, 8), tip + Vector2(-13, 12),
		tip + Vector2(-23, 12), base + Vector2(0, 3)])
	draw_colored_polygon(curve, Color("84b96b"))
	curve.append(base)
	draw_polyline(curve, Color("304136"), 1.5, true)
	draw_line(base, tip + Vector2(-6, 5), Color("465e3a"), 1.0, true)


func _draw_socket() -> void:
	# The lower edge of the illustrated leaf continues into a short, curved stalk.
	var base := _stem.affine_inverse() * socket_pose.origin + Vector2(-2, 12.8)
	var fork := PackedVector2Array()
	for i in 11:
		fork.append(Vector2(-1, -13).bezier_interpolate(Vector2(4, -7),
			base + Vector2(-5, 5), base, i * 0.1))
	draw_polyline(fork, Color("2b2630ce"), 2.8, true)
	draw_polyline(fork, Color("90a974"), 1.4, true)
	var leaf := PackedVector2Array([Vector2(0, -13), Vector2(4, -14), Vector2(9, -15),
		Vector2(12, -19), Vector2(11, -14), Vector2(8, -10), Vector2(4, -10)])
	draw_colored_polygon(leaf, Color("779a6a"))
	draw_polyline(leaf.slice(3), Color("405442"), 0.9, true)
	draw_polyline(PackedVector2Array([Vector2(1, -12), Vector2(6, -12), Vector2(10, -15)]),
		Color("b3c88f"), 1.0, true)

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


# The empty cup and the lip in front of an occupied cup share one contour.
func draw_socket_front(canvas: Node2D, lifted: bool) -> void:
	# The attachment has already translated to the anchor. Only the lip tilts with the stalk.
	canvas.draw_set_transform_matrix(_stem)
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
