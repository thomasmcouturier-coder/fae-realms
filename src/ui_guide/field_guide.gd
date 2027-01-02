class_name FieldGuide
extends Control
## Real GUI controls intercept presses, including the spaces between buttons.
## The ink is drawn together in local coordinates, independently of the domain.

signal action(tool: Tool)
signal confirm
signal cancel
signal fold

const INK := Color("163633")
const GOLD := Color("e5c587")
const IVORY := Color("fff1ca")
const QUIET := Color("8ea89a")
const NAMES := {"red": "Burgundy flower", "broadleaf": "Broadleaf", "pine": "Pine", "moonbell": "Moonbell"}
const MYTHIC_NOTES := {
	Botany.ROSE: "One white bloom in Kiara’s sanctuary",
	Botany.IRIS: "Iris ‘Star-Mirror’ · dew and paired blooms",
	Botany.WATERLILY: "Nymphaea ‘Opal-Nocturne’ · ice clouds or night",
	"nightrider": "Black Lily · paired blooms in night shade",
	"ghost_pipe": "Monotropa uniflora · connected pine roots",
	Botany.BERRY: "Ampelopsis elegans · two loops in old wood",
}
const BAR := Rect2(0, 0, 370, 46)
const DRAWER := Rect2(0, -99, 370, 92)
const NOTE := Rect2(-38, -76, 408, 69)
const CARD := Vector2(334, 66)
const BOOK := Rect2(-36, -354, 406, 347)
const PAGE_SIZE := 4
enum Tool { NEUTRAL, MOVE, COMPOST, BOOK }
const LABELS := ["Move", "Compost", "Book"]

var collapsed := false
var chronicle: ChronicleView
var _font := SystemFont.new()
var _book := Panel.new()
var _page := 0
var _entries: Array[String] = []
var _back := Button.new()
var _next := Button.new()
var _bar := Panel.new()
var _drawer := Panel.new()
var _note := Panel.new()
var _tab := Button.new()
var _buttons: Array[Button] = []
var _card := false
var _walk_bounds := Rect2()
var _confirm := Button.new()
var _cancel := Button.new()
var _tool := Tool.NEUTRAL
var _review := false
var _text := ""


func enable_chronicle() -> void:
	chronicle = ChronicleView.new()
	chronicle.name = "Chronicle"
	chronicle.position = -position
	add_child(chronicle)


func _ready() -> void:
	_font.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	_panel(_book, BOOK)
	_button(_book, _back, Rect2(15, 301, 95, 34))
	_button(_book, _next, Rect2(296, 301, 95, 34))
	_back.pressed.connect(_turn_page.bind(-1))
	_next.pressed.connect(_turn_page.bind(1))
	_panel(_bar, BAR)
	_panel(_drawer, DRAWER)
	_panel(_note, NOTE)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var starts := [7, 116, 241, 335, 368]
	for i in 4:
		var button := Button.new()
		_button(_bar, button, Rect2(starts[i], 3, starts[i+1] - starts[i], 40))
		_buttons.append(button)
		if i < LABELS.size():
			button.pressed.connect(action.emit.bind(i + 1))
		else:
			button.pressed.connect(fold.emit)
	_button(self, _tab, Rect2(376, -28, 12, 74))
	_tab.pressed.connect(fold.emit)
	_button(_drawer, _cancel, Rect2(16, 49, 110, 33))
	_button(_drawer, _confirm, Rect2(145, 49, 209, 33))
	_cancel.pressed.connect(cancel.emit)
	_confirm.pressed.connect(confirm.emit)


func _panel(panel: Panel, rect: Rect2) -> void:
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.position = rect.position
	panel.size = rect.size
	add_child(panel)


func _button(panel: Control, button: Button, rect: Rect2) -> void:
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.position = rect.position
	button.size = rect.size
	button.mouse_entered.connect(queue_redraw)
	button.mouse_exited.connect(queue_redraw)
	panel.add_child(button)


func show_state(tool: Tool, known: Array[String], reading: String, confirming: bool,
		review: bool, inspect_at: Vector2, walk: WalkPreview = null) -> void:
	_entries.clear()
	for key in known:
		if Botany.NAMES.has(key) or key in [GardenModel.CLOUDS, GardenSanctuary.KIARA]:
			_entries.append(key)
	_buttons[2].disabled = _entries.is_empty()
	_book.visible = tool == Tool.BOOK and not collapsed
	_turn_page(0 if _tool == tool else -_page)
	_tool = tool
	_review = review
	_text = reading
	if chronicle != null:
		chronicle.new_button.visible = not collapsed
	_bar.visible = not collapsed
	_tab.visible = collapsed
	_drawer.visible = confirming and not collapsed
	_card = inspect_at.is_finite()
	_note.visible = not _book.visible and not confirming and not _text.is_empty() and (_card or not collapsed)
	_walk_bounds = Rect2()
	if walk != null and walk.target_position.is_finite():
		_walk_bounds = Rect2(walk.origin, Vector2.ZERO)
		for corner in walk.route:
			_walk_bounds = _walk_bounds.expand(corner)
		if walk.destination == WalkPreview.Destination.FLOWER:
			_walk_bounds = _walk_bounds.expand(walk.target_position + Vector2.UP * 48)
		_walk_bounds = _walk_bounds.grow(21)
	if _card:
		_note.size = CARD
		place_card(inspect_at)
	else:
		_note.position = NOTE.position
		_note.size = NOTE.size
	queue_redraw()


# Garden coordinates and guide coordinates share the bank's canvas transform.
# Keep the whole card away from the cursor and action bar, even at the corners.
func place_card(point: Vector2) -> void:
	if not _card or not point.is_finite():
		return
	var at := point + Vector2(25, -CARD.y - 16)
	if at.x + CARD.x > PondBank.BOUNDS.end.x - 8:
		at.x = point.x - CARD.x - 25
	if at.y < 8:
		at.y = point.y + 22
	# Keep the bends, destination halo and flower head visible together.
	if _walk_bounds.intersects(Rect2(at, CARD)):
		var other := Vector2(point.x - CARD.x - 25 if at.x > point.x else point.x + 25, at.y)
		var above := minf(point.y - 16, _walk_bounds.position.y - 5) - CARD.y
		var below := maxf(point.y + 22, _walk_bounds.end.y + 5)
		if PondBank.BOUNDS.grow(-8).encloses(Rect2(other, CARD)) and not _walk_bounds.intersects(Rect2(other, CARD)):
			at = other
		elif above >= 8:
			at.y = above
		elif below + CARD.y <= position.y - 8:
			at.y = below
	var local := at - position
	if _note.position != local:
		_note.position = local
		queue_redraw()


func _box(rect: Rect2, fill: Color, edge: Color, radius: int, shadow := false) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	if shadow:
		style.shadow_size = 5
		style.shadow_color = Color("0a192782")
		style.shadow_offset = Vector2(0, 3)
	draw_style_box(style, rect)


func _paper(rect: Rect2) -> void:
	_box(rect, Color("112d2df7"), Color("0e2329"), 15, true)
	_box(rect.grow(-2), Color("1f403a"), Color("c5ac76"), 13)
	_box(rect.grow(-5), Color("193733"), Color("496251"), 10)


func _label(at: Vector2, value: String, width: float, color: Color, font_size := 16) -> void:
	draw_string(_font, at, value, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)


func _leaf(at: Vector2, tip: Vector2, color: Color) -> void:
	var side := at.direction_to(tip).orthogonal() * 3.2
	var middle := at.lerp(tip, 0.48)
	draw_colored_polygon(PackedVector2Array([at, middle + side, tip, middle - side]), color)


func _sprig(at: Vector2, side: int, color: Color) -> void:
	draw_line(at, at + Vector2(side * 6, -16), color, 1.3, true)
	_leaf(at + Vector2(side * 2, -6), at + Vector2(side * 12, -10), color)
	_leaf(at + Vector2(side * 3, -9), at + Vector2(-side * 4, -16), color)
	_leaf(at + Vector2(side * 5, -13), at + Vector2(side * 9, -22), color)


func _task_button(button: Button, caption: String, active := false, warning := false) -> void:
	var rect := Rect2(DRAWER.position + button.position, button.size)
	var edge := GOLD if active or button.is_hovered() else Color("688171")
	var fill := Color("37584b") if active or button.is_hovered() else INK
	_box(rect, Color("733f36") if warning else fill, edge, 9)
	_label(rect.get_center() + Vector2(-rect.size.x / 2, 5), caption, rect.size.x, IVORY, 15)


func _draw_confirmation() -> void:
	_paper(DRAWER)
	var lines := _text.split("\n")
	_label(Vector2(0, -77), lines[0], BAR.size.x, GOLD, 15)
	_label(Vector2(0, -59), lines[1], BAR.size.x, IVORY, 14)
	_task_button(_cancel, "Keep")
	_task_button(_confirm, "Review changes" if _review else "Confirm compost", false, not _review)


func _draw_note() -> void:
	var rect := _note.get_rect()
	var lines := _text.split("\n")
	if _card:
		_box(rect, Color("163330f2"), Color("bba778"), 12, true)
		var left := rect.position + Vector2(15, 25)
		draw_string(_font, left, lines[0], HORIZONTAL_ALIGNMENT_LEFT, CARD.x - 28, 16, GOLD)
		draw_string(_font, left + Vector2(0, 23), lines[1], HORIZONTAL_ALIGNMENT_LEFT, CARD.x - 28, 13, IVORY)
	else:
		_paper(rect)
		var y := -36 if lines.size() == 1 else -47
		for line in lines:
			_label(Vector2(rect.position.x, y), line, rect.size.x, IVORY, 15)
			y += 21


func _turn_page(delta: int) -> void:
	var last := maxi(0, ceili(float(_entries.size()) / PAGE_SIZE) - 1)
	_page = clampi(_page + delta, 0, last)
	_back.disabled = _page == 0
	_next.disabled = _page == last
	queue_redraw()


func _draw_clouds(at: Vector2) -> void:
	for i in 4:
		var stripe := PackedVector2Array()
		for x in 45:
			stripe.append(at + Vector2(6 + x, 23 + i * 5 + 4 * sin(x * 0.14 + i * 0.35)))
		var colour: Color = [Color("83cecd"), Color("fff2ca"), Color("e7abcc"), Color("adadee")][i]
		draw_polyline(stripe, colour, 4, true)
	draw_string(_font, at + Vector2(64, 19), "Mother-of-Pearl Clouds", HORIZONTAL_ALIGNMENT_LEFT, 305, 16, GOLD)
	draw_string(_font, at + Vector2(64, 37), "High above the dark wood, ice remembers the sun",
		HORIZONTAL_ALIGNMENT_LEFT, 305, 12, IVORY)
	draw_string(_font, at + Vector2(64, 52), "long after the roots have gone to sleep.",
		HORIZONTAL_ALIGNMENT_LEFT, 305, 12, IVORY)


func _draw_book() -> void:
	_paper(BOOK)
	_label(BOOK.position + Vector2(0, 33), "Woodland discoveries", BOOK.size.x, GOLD, 21)
	for side: int in [-1, 1]:
		_sprig(BOOK.get_center() + Vector2(side * 135, -138), side, GOLD)
	for row in PAGE_SIZE:
		var i := _page * PAGE_SIZE + row
		if i >= _entries.size():
			break
		var kind := _entries[i]
		var at := BOOK.position + Vector2(18, 49 + row * 61)
		draw_line(at, at + Vector2(370, 0), Color("506d5c"))
		if kind == GardenSanctuary.KIARA:
			draw_texture_rect_region(FaunaView.ART, Rect2(at + Vector2(1, 3), Vector2(52, 54)), FaunaView.HEAD)
			draw_string(_font, at + Vector2(64, 24), "Kiara", HORIZONTAL_ALIGNMENT_LEFT, 305, 17, GOLD)
			draw_string(_font, at + Vector2(64, 44), "A pale gold paw reaches for a star in the pond.",
				HORIZONTAL_ALIGNMENT_LEFT, 305, 12, IVORY)
			continue
		if kind == GardenModel.CLOUDS:
			_draw_clouds(at)
			continue
		var blueprint := BotanicalBlueprint.lookup(kind)
		var study := blueprint.sprite if blueprint != null else BotanicalAtlas.tile(kind)
		if study != null:
			draw_texture_rect(study, Rect2(at + Vector2(0, 3), Vector2(54, 54)), false)
		else:
			draw_set_transform(at + Vector2(27, 51), 0, Vector2.ONE * 1.65)
			BotanicalPainter.new(self, blueprint).paint()
			draw_set_transform(Vector2.ZERO)
		var lines := Botany.reading(kind).split("\n")
		var tint := IVORY
		if blueprint != null:
			if blueprint.rarity_tier == &"mythic":
				tint = GOLD
				lines[1] = MYTHIC_NOTES[kind]
			elif blueprint.layer == &"matrix":
				tint = Color("c6dfab")
		draw_string(_font, at + Vector2(64, 25), lines[0], HORIZONTAL_ALIGNMENT_LEFT, 305, 17, tint)
		draw_string(_font, at + Vector2(64, 45), lines[1], HORIZONTAL_ALIGNMENT_LEFT, 305, 13, Color("bbd2bf"))
	for turn in [_back, _next]:
		var rect := Rect2(BOOK.position + turn.position, turn.size)
		var color := QUIET if turn.disabled else GOLD
		if not turn.disabled and turn.is_hovered():
			_box(rect, Color("37584b"), color, 9)
		_label(rect.position + Vector2(0, 22), "Previous" if turn == _back else "Next", rect.size.x, color, 15)
	_label(BOOK.position + Vector2(0, 323), "%d / %d" % [_page + 1,
		ceili(float(_entries.size()) / PAGE_SIZE)], BOOK.size.x, IVORY)


func _draw() -> void:
	if collapsed:
		var rect := _tab.get_rect()
		_box(rect, INK, GOLD, 6, true)
		var mid := rect.get_center()
		for y in [-21, 21]:
			draw_circle(mid + Vector2(0, y), 2.0, GOLD, true, -1, true)
		draw_polyline(PackedVector2Array([mid + Vector2(2, -6), mid - Vector2(2, 0),
			mid + Vector2(2, 6)]), IVORY, 1.6, true)
	else:
		_paper(BAR)
		for i in _buttons.size():
			var button := _buttons[i]
			var rect := button.get_rect().grow(-3)
			var active := i < LABELS.size() and _tool == i + 1
			if active or (not button.disabled and button.is_hovered()):
				_box(rect, Color("37584b"), GOLD if active else Color("688171"), 9)
			var x := button.position.x
			if i == 3:
				draw_polyline(PackedVector2Array([Vector2(x + 11, 17), Vector2(x + 17, 23),
					Vector2(x + 11, 29)]), GOLD, 1.6, true)
			else:
				if i == 0:
					_sprig(Vector2(x + 19, 33), 1, GOLD)
				var indent := 19 if i == 0 else 0
				_label(Vector2(x + indent, 29), LABELS[i], button.size.x - indent, QUIET if button.disabled else IVORY)
				draw_line(Vector2(x, 14), Vector2(x, 32), Color("758163"), 1, true)
	if _book.visible:
		_draw_book()
	elif _drawer.visible:
		_draw_confirmation()
	if _note.visible:
		_draw_note()
