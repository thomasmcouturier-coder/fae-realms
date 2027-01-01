extends "res://src/flora/attachment_view.gd"
## A mobile seed is its own sorting root. Only the face bobs or lifts off the hit.

const CHARGED := preload("res://art/materials/charged.png")
const TUCKED := preload("res://art/materials/tucked.png")
const VISUAL_SCALE := 0.70  # Garden-space anchors, stride and picking stay unscaled.
const STRIDE := 14.0  # Garden pixels per complete left/right cycle.

var celebrating := false
var tucked := false
var _current: WalkerState
var _path := PackedVector2Array()
var _length := 0.0
var _start_distance := 0.0
var _previous_charge := 0.0
var _charge := 0.0
var shown_charge := 0.0
var _swing := Vector2.ZERO
var _step := 0.0
var _count: Label
var _shown_count := 1


func depth_root() -> Node2D:
	return self


func sync(state: WalkerState, charge: float, snap: bool) -> void:
	var previous := _current
	_current = state
	_previous_charge = _charge
	_charge = charge
	celebrating = state.glowing()
	tucked = state.dormant_steps > 0
	face.texture = TUCKED if tucked else CHARGED if celebrating else FloraRenderer.MATERIALS["red"]
	var width := 20.0 if tucked else 28.0 if celebrating else 22.0
	face.scale = Vector2(width, width * (0.82 if tucked else 1.0)) / face.texture.get_width()
	_path.clear()
	_length = 0.0
	_start_distance = state.trip_distance
	if snap or previous == null:
		_previous_charge = charge
		return
	_path.append(previous.position)
	# Preserve corners crossed by this step, including the final approach.
	# Arrival clears trip_distance and the remaining route in the model.
	var destination := previous.destination_id
	var shore_trip := state.activity == WalkerState.Activity.TO_POND and previous.activity == state.activity
	if shore_trip or not destination.is_empty() and (destination == state.destination_id
			or (state.activity == WalkerState.Activity.AT_SITE and destination == state.site_id)):
		_start_distance = previous.trip_distance
		var crossed := previous.route.size() - maxi(1, state.route.size())
		for i in crossed:
			_path.append(previous.route[i])
	else:
		_start_distance = 0.0
	_path.append(state.position)
	for i in range(1, _path.size()):
		_length += _path[i - 1].distance_to(_path[i])


func present(fraction: float) -> void:
	var distance := fraction * _length
	var remaining := distance
	position = _current.position
	var forward := Vector2.ZERO
	if _current.activity == WalkerState.Activity.WEAVING:
		forward = position.direction_to(_current.weave_target)
	elif not _current.route.is_empty():
		forward = position.direction_to(_current.route[0])
	for i in range(1, _path.size()):
		var start := _path[i - 1]
		var length := start.distance_to(_path[i])
		if remaining < length:
			position = start.move_toward(_path[i], remaining)
			forward = start.direction_to(_path[i])
			break
		remaining -= length
	shown_charge = lerpf(_previous_charge, _charge, fraction)
	var phase := TAU * (_start_distance + distance) / STRIDE
	var pond := _current.activity == WalkerState.Activity.TO_POND
	var walking := not tucked and (pond or _current.activity in [WalkerState.Activity.WALKING, WalkerState.Activity.WEAVING])
	var fade := 1.0
	if pond:
		fade = smoothstep(0, 18, position.distance_to(_current.route[-1]))
	scale = Vector2.ONE * VISUAL_SCALE * lerpf(0.35, 1.0, fade)
	var weight := 1.0 if walking else 0.0
	if weight == 0.0 and _length > 0:
		weight = 1.0 - fraction
	var rock := cos(phase) * weight
	_step = sin(phase) * weight
	# The planted foot sweeps backwards. Foreshorten travel into the bank.
	_swing = -forward * Vector2(3.5, 2.0) * rock
	_rest = Vector2(0, 6) if tucked else Vector2(0.6 * rock, -1.4 * absf(_step))
	face.position = _rest
	face.rotation = 0.085 * rock
	queue_redraw()


# The badge follows its walker. Only a group needs a label or any text layout.
func show_count(count: int, bounds: Rect2) -> void:
	if count < 2:
		if _shown_count > 1:
			_count.hide()
			_shown_count = 1
		return
	if _count == null:
		_count = Label.new()
		_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_count.add_theme_color_override(&"font_color", Color("fff1b6"))
		_count.add_theme_color_override(&"font_outline_color", Color("23332e"))
		_count.add_theme_constant_override(&"outline_size", 5)
		_count.add_theme_font_size_override(&"font_size", 14)
		add_child(_count)
	if count != _shown_count:
		_count.show()
		_count.text = "×%d" % count
		_shown_count = count
	var size := _count.get_combined_minimum_size()
	var corner := position - Vector2(size.x + 14, 28)
	if corner.x < bounds.position.x:
		corner.x = position.x + 14
	# Keep type at native size even as the walker shrinks at the shore.
	_count.scale = Vector2.ONE / scale
	_count.position = (corner.clamp(bounds.position, bounds.end - size).round() - position) / scale


func _draw() -> void:
	draw_set_transform(Vector2(0, 17), 0, Vector2(1, 0.28))
	draw_circle(Vector2.ZERO, 14, Color("172d3480"), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	var light := shown_charge / WalkerState.CAPACITY if celebrating else 0.0
	if light > 0:
		for i in 4:
			draw_circle(face.position, 21 - i * 2, Color(1, 0.78, 0.22, light * 0.18), true, -1, true)
		draw_arc(face.position + Vector2.DOWN * 1.5, 11.5, 0.1, PI - 0.1, 24,
			Color(1, 0.96, 0.65, light), 2, true)
	if celebrating:
		for side: int in [-1, 1]:
			var hand := face.position + Vector2(side * 13, -4)
			var tip := face.position + Vector2(side * 17, -13 - sin(_time * 4 + _phase))
			var arm := PackedVector2Array([hand, hand + Vector2(side * 2.8, -2.5), tip])
			# Keep the raised arm's inner stroke above one pixel at play scale.
			draw_polyline(arm, Color("3b3532"), 4.0, true)
			draw_polyline(arm, Color("b6c65b"), 1.8, true)
			draw_circle(tip, 5, Color("ffda5655"), true, -1, true)
			draw_circle(tip, 1.8, Color("fff1b6"), true, -1, true)
	if tucked:
		draw_set_transform(Vector2(0, 8), 0, Vector2(0.72, 0.49))
	# The outer and inner root on each side plant on opposite beats.
	for side: int in [-1, 1]:
		_root_leg(side, true, side * _step, side * _swing, light)
		_root_leg(side, false, -side * _step, -side * _swing, light)
	draw_set_transform(Vector2.ZERO)
	_draw_focus()


func _root_leg(side: int, outer: bool, beat: float, swing: Vector2, light: float) -> void:
	var hip := face.position + Vector2(side * (7 if outer else 3), 6)
	var knee := Vector2(side * (13 if outer else 6), (9 if outer else 13) - beat * 2) + swing * 0.6
	var foot := Vector2(side * (12 if outer else 4), (15 if outer else 19) - maxf(beat, 0) * 5) + swing
	var toe := foot + Vector2(side * 3, -1)
	var leg := PackedVector2Array([hip, knee, foot, toe])
	draw_polyline(leg, Color("402832"), 3.4, true)
	draw_polyline(leg, Color("c99259").lerp(Color("fff09c"), light), 1.6, true)
	draw_line(foot, toe, Color("ffe4a2"), 1.5, true)
