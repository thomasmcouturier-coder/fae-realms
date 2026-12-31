extends Node2D
## One attachment, drawn in its owner's local space. The face can lift out of a
## folded leaf without changing the depth of the plant or its other attachments.

var face := Sprite2D.new()
var _radius: float
var _phase: float
var _time: float
var _turned := false
var _on_bract := false
var _lifted := false
var _selected := false
var _marked := false


func _init(texture: Texture2D, width: float, variation: int) -> void:
	face.texture = texture
	face.scale = Vector2.ONE * (width / texture.get_width())
	add_child(face)
	_radius = width * 0.5 + 4.0
	_phase = (variation % 251) * 0.39


func place(offset: Vector2, turned: bool, kind: String) -> void:
	position = offset
	_turned = turned
	_on_bract = not turned and kind == "red" and get_parent() is FlowerView
	face.position = Vector2.ZERO


func focus(time: float, lifted: bool, selected: bool, marked: bool) -> void:
	_time = time
	_lifted = lifted
	_selected = selected
	_marked = marked
	# At rest the near fold crosses the base of the seed. Lift the face clear on focus.
	face.show_behind_parent = _on_bract and not lifted
	face.position = Vector2.UP * 3 if lifted else Vector2.ZERO
	face.self_modulate = Color(1.12, 1.09, 1.01) if lifted else Color.WHITE
	queue_redraw()


func _draw() -> void:
	var start := -position
	if _turned:
		draw_line(start, Vector2.ZERO, Color("354431"), 4, true)
		draw_line(start, Vector2.ZERO, Color("97b462"), 2, true)
	if _on_bract and not _lifted:
		var fold := PackedVector2Array([Vector2(-8, 0), Vector2(-3, 3), Vector2(4, 5),
			Vector2(7, 4), Vector2(4, 7), Vector2(-1, 9), Vector2(-6, 8), Vector2(-9, 5)])
		draw_colored_polygon(fold, Color("91ac7f"))
		draw_polyline(fold.slice(0, 4), Color("465f47"), 1, true)
		draw_line(Vector2(-6, 4), Vector2(1, 7), Color("b1c68e"), 1, true)
	if not _lifted and not _marked:
		return
	if _lifted and _on_bract:
		# Trace the fold under the lifted seed.
		var rim := PackedVector2Array([Vector2(-8, 4), Vector2(-3, 7), Vector2(2, 7), Vector2(7, 3)])
		draw_polyline(rim, Color("ffe884d0"), 1.3, true)
	elif _lifted:
		var foot := Vector2.DOWN * 8
		var joint := Vector2(start.x, foot.y + 6) if get_parent() is FlowerView else start
		var branch := PackedVector2Array([joint, joint.lerp(foot, 0.5) + Vector2.DOWN * 2, foot])
		draw_polyline(branch, Color("534632aa"), 2.5, true)
		draw_polyline(branch, Color("ffe884d0"), 1.3, true)
	_draw_glimmer(face.position, _radius)
	if _selected:
		for side: int in [-1, 1]:
			var angle := side * PI / 2.0
			draw_arc(face.position, _radius + 1, angle - 1.22, angle + 1.22,
				24, Color("ffedac"), 1.3, true)


# Each attachment catches the light at a different time. Only the chosen one gets arcs.
func _draw_glimmer(center: Vector2, radius: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 2.3 + _phase)
	var light := 1.0 if _lifted else 0.56 + 0.44 * pulse
	for i in 3:
		draw_circle(center, radius + 3 - i * 2, Color(1, 0.82, 0.32, light * 0.10), true, -1, true)
	var glint := center + Vector2(0.8, -0.74) * radius
	var gold := Color(1.0, 0.93, 0.61, light)
	var size := 2.5 + 1.8 * pulse
	draw_circle(glint, 3.5, Color(1.0, 0.77, 0.24, light * 0.26), true, -1, true)
	draw_line(glint - Vector2.UP * size, glint + Vector2.UP * size, gold, 1.4, true)
	draw_line(glint - Vector2.RIGHT * size * 0.76, glint + Vector2.RIGHT * size * 0.76, gold, 1.3, true)
	draw_circle(glint, 1.1, Color(1, 1, 0.9, light), true, -1, true)
	draw_circle(center - Vector2(0.85, -0.55) * radius, 1.3, gold, true, -1, true)
