class_name BankPreview
extends Node2D
## The root and footprint use garden units. A broken shoot predicts a future reach.

const REASONS := {
	&"outside_sanctuary": "Plant inside the golden triangle",
	&"water": "The roots need dry soil",
	&"occupied": "Roots need room",
	&"outside_bounds": "Beyond the clearing",
	&"over_capacity": "Too full of light",
}
const DARK := Color("253632")
const LIGHT := Color("f5f9bc")
const SHORE := Color("abffed")
const BLOCKED := Color("ffb18b")

var _point := Vector2.ZERO
var _kind := ""
var _reason: StringName
var _reach := Vector2.INF
var _marked := Vector2.INF
var _placing := false
var _dissipates := false


func present(input: BankInteraction) -> void:
	_marked = input.marked_root
	_placing = input.preview != null
	visible = _placing or _marked.is_finite()
	if _placing:
		_dissipates = input.preview.dissipates
		_point = input.pointer
		_kind = input.selected_kind
		_reason = input.preview.reason
		_reach = input.anticipated
	if visible:
		queue_redraw()


func _draw() -> void:
	if _marked.is_finite():
		var ring := PackedVector2Array()
		for i in 41:
			ring.append(_marked + Vector2.from_angle(i * TAU / 40) * Vector2(20, 9))
		draw_polyline(ring, DARK, 4, true)
		draw_polyline(ring, LIGHT, 1.8, true)
	if not _placing:
		return
	var valid := _reason.is_empty()
	var radius := GardenGround.radius(_kind)
	var color := SHORE if _reach.is_finite() else (LIGHT if valid else BLOCKED)
	var texture: Texture2D = FlowerView.RED
	var rect := Rect2(-12, -39, 28, 39)
	if _kind == GardenSanctuary.SEED:
		radius = GardenGround.FLOWER_RADIUS
		texture = BotanicalAtlas.tile(Botany.ROSE)
		rect = Rect2(-26, -47, 52, 52)
	elif _kind == "moonbell":
		texture = FlowerView.MOONBELL
		rect = Rect2(-12, -39, 32, 39)
	elif _kind in ["broadleaf", "pine"]:
		texture = PineView.SAPLING if _kind == "pine" else BroadleafView.SAPLING
		rect = Rect2(-18, -45, 36, 45)
	rect.position += _point
	draw_circle(_point, radius, Color(DARK, 0.24), true, -1, true)
	draw_texture_rect(texture, rect, false, Color(1, 1, 1, 0.76) if valid else Color(1, 0.63, 0.5, 0.46))
	var count := 1 if valid else 8
	for i in count:
		var start := TAU * i / count
		var end := start + TAU / count * (1.0 if valid else 0.68)
		draw_arc(_point, radius, start, end, 52, DARK, 3.6, true)
		draw_arc(_point, radius, start, end, 52, color, 1.8, true)
	if _reach.is_finite():
		_draw_shoot()
	draw_circle(_point, 4.0, DARK, true, -1, true)
	draw_circle(_point, 2.4, color, true, -1, true)
	if not valid or _dissipates:
		var text: String = REASONS.get(_reason, "It cannot take root here")
		if _dissipates:
			text = "Unfinished dew will evaporate"
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 18
		var at := _point + Vector2(-width / 2, radius + 8)
		if at.y > PondBank.BOUNDS.end.y - 32:
			at.y = _point.y - 76
		if _marked.is_finite() and Rect2(at, Vector2(width, 25)).grow(20).has_point(_marked):
			at.y = _marked.y + 24 if _marked.y < PondBank.BOUNDS.end.y - 56 else _marked.y - 92
		at.x = clampf(at.x, 4, PondBank.BOUNDS.end.x - width - 4)
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(10)
		box.bg_color = Color("2e302bf5")
		draw_style_box(box, Rect2(at, Vector2(width, 25)))
		draw_string(font, at + Vector2(0, 18), text, HORIZONTAL_ALIGNMENT_CENTER, width, 14, BLOCKED)


func _draw_shoot() -> void:
	var dir := _point.direction_to(_reach)
	var end := _reach - dir * 1.5
	var side := dir.orthogonal()
	for i in 3:
		var start := _point.lerp(end, i / 3.0)
		var tip := _point.lerp(end, (i + 0.68) / 3.0)
		draw_line(start, tip, DARK, 4, true)
		draw_line(start, tip, SHORE, 2, true)
	for signum: int in [-1, 1]:
		var across := side * signum
		var tip := end + across * 10 - dir * 7
		var leaf := PackedVector2Array([end, end + across * 3 - dir * 6, tip,
			end + across * 7 - dir, end])
		draw_colored_polygon(leaf, SHORE)
		draw_polyline(leaf, DARK, 1.5, true)
		draw_line(end, tip, Color("599887"), 1.0, true)
