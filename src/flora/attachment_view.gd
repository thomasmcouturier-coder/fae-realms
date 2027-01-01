extends Node2D
## One attachment, drawn in its owner's local space. The face can lift out of a
## lotus socket without changing the depth of the plant or its other attachments.

var face := Sprite2D.new()
var _rest := Vector2.ZERO
var _radius: float
var _phase: float
var _time: float
var _turned := false
var _socket: FlowerView
var _bud := false
var _lifted := false
var _selected := false
var _sanctuary := false


func _init(texture: Texture2D, width: float, variation: int) -> void:
	face.texture = texture
	face.scale = Vector2.ONE * (width / texture.get_width())
	add_child(face)
	_radius = width * 0.5 + 4.0
	_phase = (variation % 251) * 0.39


func depth_root() -> Node2D:
	return self if _sanctuary else get_parent()


func place(offset: Vector2, turned: bool, kind: String) -> void:
	position = offset
	_sanctuary = kind == GardenSanctuary.SEED
	_turned = turned
	var flower := get_parent() as FlowerView
	_socket = flower if flower != null and flower.in_socket(kind) else null
	_bud = kind == "moonbell" and flower != null and not flower.is_moonbell
	face.position = Vector2.ZERO


func focus(time: float, lifted: bool, selected: bool) -> void:
	_time = time
	_lifted = lifted
	_selected = selected
	# At rest the socket lip crosses the base of the seed.
	face.show_behind_parent = _socket != null and not lifted
	face.position = _rest + (Vector2.UP * 3 if lifted else Vector2.ZERO)
	face.self_modulate = Color(1.12, 1.09, 1.01) if lifted else Color.WHITE
	queue_redraw()


func _draw() -> void:
	if _sanctuary:
		_draw_glimmer(face.position, _radius - 5)
		_draw_focus()
		return
	var start := -position
	if _bud:
		_draw_bud(start)
	elif _turned:
		draw_line(start, Vector2.ZERO, Color("354431"), 4, true)
		draw_line(start, Vector2.ZERO, Color("97b462"), 2, true)
	if _socket != null:
		_socket.draw_socket_front(self, _lifted)
	if _lifted and _socket == null and not _bud:
		var foot := Vector2.DOWN * 8
		var joint := Vector2(start.x, foot.y + 6) if get_parent() is FlowerView else start
		var branch := PackedVector2Array([joint, joint.lerp(foot, 0.5) + Vector2.DOWN * 2, foot])
		draw_polyline(branch, Color("534632aa"), 2.5, true)
		draw_polyline(branch, Color("ffe884d0"), 1.3, true)
	_draw_focus()


func _draw_focus() -> void:
	if not _lifted:
		return
	_draw_glimmer(face.position, _radius)
	if _selected:
		for side: int in [-1, 1]:
			var angle := side * PI / 2.0
			draw_arc(face.position, _radius + 1, angle - 1.22, angle + 1.22,
				24, Color("ffedac"), 1.3, true)


# Twin sepals support the violet seed. They leave with it when planted.
func _draw_bud(root: Vector2) -> void:
	var foot := Vector2(0, 8)
	var base := root if _turned else root + Vector2(-2, -16)
	var stem := PackedVector2Array()
	for i in 13:
		stem.append(base.bezier_interpolate(base + Vector2(-base.x * 0.45, -6),
			foot + Vector2(0, 7), foot, i / 12.0))
	draw_polyline(stem, Color("332c41"), 3.0, true)
	draw_polyline(stem, Color("ffe884" if _lifted else "98b68b"), 1.4, true)
	for i in 3:
		draw_circle(Vector2.ZERO, 13 - i * 2, Color("e2c6ff19"), true, -1, true)
	for side: int in [-1, 1]:
		var sepal := PackedVector2Array([foot, Vector2(side * 4, 3), Vector2(side * 9, -2),
			Vector2(side * 8, 4), Vector2(side * 5, 8), foot])
		draw_colored_polygon(sepal, Color("a699c6"))
		draw_polyline(sepal, Color("423853"), 1.1, true)
		draw_line(foot, Vector2(side * 7, 2), Color("ede7ff"), 1, true)


# Each attachment catches the light at a different time. Only the chosen one gets arcs.
func _draw_glimmer(center: Vector2, radius: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 2.3 + _phase)
	for i in 3:
		draw_circle(center, radius + 3 - i * 2, Color(1, 0.82, 0.32, 0.10), true, -1, true)
	var glint := center + Vector2(0.8, -0.74) * radius
	var gold := Color(1.0, 0.93, 0.61)
	var size := 2.5 + 1.8 * pulse
	draw_circle(glint, 3.5, Color(1.0, 0.77, 0.24, 0.26), true, -1, true)
	draw_line(glint - Vector2.UP * size, glint + Vector2.UP * size, gold, 1.4, true)
	draw_line(glint - Vector2.RIGHT * size * 0.76, glint + Vector2.RIGHT * size * 0.76, gold, 1.3, true)
	draw_circle(glint, 1.1, Color(1, 1, 0.9), true, -1, true)
	draw_circle(center - Vector2(0.85, -0.55) * radius, 1.3, gold, true, -1, true)
