class_name FieldGuide
extends Control
## Real GUI controls intercept presses, including the spaces between buttons.
## The ink is drawn together in local coordinates, independently of the domain.

signal observe
signal plant
signal book
signal tend
signal task_requested(task: Task)
signal confirm
signal cancel
signal fold
signal filter_requested(kind: String)

const INK := Color("163633")
const GOLD := Color("e5c587")
const IVORY := Color("fff1ca")
const QUIET := Color("8ea89a")
const NAMES := {"red": "Red flower", "broadleaf": "Broadleaf", "moonbell": "Moonbell"}
const BAR := Rect2(0, 0, 370, 46)
const DRAWER := Rect2(0, -99, 370, 92)
const NOTE := Rect2(-38, -76, 408, 69)
const BOOK := Rect2(-36, -354, 406, 347)
const PAGE_SIZE := 4
enum Tool { NEUTRAL, OBSERVE, PLANT, TEND, BOOK }
enum Task { AWAKEN, TRANSPLANT, COMPOST }
const TASKS := ["Awaken", "Transplant", "Compost"]

var collapsed := false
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
var _species: Dictionary[String, Button] = {}
var _tasks: Array[Button] = []
var _confirm := Button.new()
var _cancel := Button.new()
var _tool := Tool.NEUTRAL
var _task := Task.AWAKEN
var _review := false
var _filter := ""
var _text := ""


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
	var starts := [7, 110, 209, 276, 341, 368]
	for i in 5:
		var button := Button.new()
		_button(_bar, button, Rect2(starts[i], 3, starts[i+1] - starts[i], 40))
		button.disabled = i == 3
		_buttons.append(button)
	_buttons[0].pressed.connect(observe.emit)
	_buttons[1].pressed.connect(plant.emit)
	_buttons[2].pressed.connect(tend.emit)
	_buttons[3].pressed.connect(book.emit)
	_buttons[4].pressed.connect(fold.emit)
	_button(self, _tab, Rect2(376, -28, 12, 74))
	_tab.pressed.connect(fold.emit)
	for kind: String in NAMES:
		var button := Button.new()
		_button(_drawer, button, Rect2(0, 28, 110, 56))
		button.pressed.connect(filter_requested.emit.bind(kind))
		_species[kind] = button
	for i in TASKS.size():
		var button := Button.new()
		_button(_drawer, button, Rect2(12 + i * 116, 43, 114, 37))
		button.pressed.connect(task_requested.emit.bind(i))
		_tasks.append(button)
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


func show_state(tool: Tool, kind: String, available: Array[String], known: Array[String],
		reading: String, task: Task, confirming: bool, review: bool) -> void:
	_entries.clear()
	for key in known:
		if Botany.NAMES.has(key):
			_entries.append(key)
	_buttons[3].disabled = _entries.is_empty()
	_book.visible = tool == Tool.BOOK and not collapsed
	_turn_page(0 if _tool == tool else -_page)
	_tool = tool
	var choosing := tool == Tool.PLANT
	var tending := tool == Tool.TEND
	_filter = kind
	_task = task
	_review = review
	_text = reading
	_bar.visible = not collapsed
	_tab.visible = collapsed
	_drawer.visible = (choosing or tending) and not collapsed
	_note.visible = not collapsed and not _book.visible and not choosing and not tending and not _text.is_empty()
	for button in _tasks:
		button.visible = tending and not confirming
	_cancel.visible = confirming
	_confirm.visible = confirming
	var count := 0
	for key in _species:
		var button := _species[key]
		button.visible = choosing and (key in available or key in known)
		button.disabled = key not in available
		if button.visible:
			count += 1
	var x := (DRAWER.size.x - 116 * count) / 2.0
	for button in _species.values():
		if button.visible:
			button.position.x = x + 3
			x += 116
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


func _draw_tend() -> void:
	_paper(DRAWER)
	if _confirm.visible:
		var lines := _text.split("\n")
		_label(Vector2(0, -77), lines[0], BAR.size.x, GOLD, 15)
		_label(Vector2(0, -59), lines[1], BAR.size.x, IVORY, 14)
		_task_button(_cancel, "Keep")
		_task_button(_confirm, "Review changes" if _review else "Confirm compost", false, not _review)
	else:
		_label(Vector2(0, -70), _text, BAR.size.x, GOLD, 15)
		for i in _tasks.size():
			_task_button(_tasks[i], TASKS[i], _task == i)


func _turn_page(delta: int) -> void:
	var last := maxi(0, ceili(float(_entries.size()) / PAGE_SIZE) - 1)
	_page = clampi(_page + delta, 0, last)
	_back.disabled = _page == 0
	_next.disabled = _page == last
	queue_redraw()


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
		draw_texture_rect_region(UndergrowthView.ATLAS, Rect2(at + Vector2(0, 3), Vector2(54, 54)),
			UndergrowthView.illustration(kind))
		var lines := Botany.reading(kind).split("\n")
		draw_string(_font, at + Vector2(64, 25), lines[0], HORIZONTAL_ALIGNMENT_LEFT, 305, 17, IVORY)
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
			var active := (_tool == Tool.OBSERVE and i == 0) or (_tool == Tool.PLANT and i == 1)
			active = active or (_tool == Tool.TEND and i == 2) or (_tool == Tool.BOOK and i == 3)
			if active or (not button.disabled and button.is_hovered()):
				_box(rect, Color("37584b"), GOLD if active else Color("688171"), 9)
			var color := QUIET if button.disabled else IVORY
			var x := button.position.x
			match i:
				0:
					var eye := Vector2(x + 18, 23)
					draw_arc(eye + Vector2(0, 5), 10, -2.6, -0.54, 16, GOLD, 1.4, true)
					draw_arc(eye - Vector2(0, 5), 10, 0.54, 2.6, 16, GOLD, 1.4, true)
					draw_circle(eye, 3.1, GOLD, true, -1, true)
					_label(Vector2(x + 29, 29), "Observe", 65, color)
				1:
					_sprig(Vector2(x + 13, 33), 1, Color("c2d98c"))
					_label(Vector2(x + 27, 29), "Plant", 50, color)
					var dy := -3 if _tool == Tool.PLANT else 3
					draw_polyline(PackedVector2Array([Vector2(x + 79, 23 - dy),
						Vector2(x + 84, 23 + dy), Vector2(x + 89, 23 - dy)]), GOLD, 1.6, true)
				2, 3:
					_label(Vector2(x, 29), "Tend" if i == 2 else "Book", button.size.x, color)
				4:
					draw_polyline(PackedVector2Array([Vector2(x + 8, 17), Vector2(x + 14, 23),
						Vector2(x + 8, 29)]), GOLD, 1.6, true)
			if i in [1, 3]:
				draw_line(Vector2(x, 14), Vector2(x, 32), Color("758163"), 1, true)
	if _book.visible:
		_draw_book()
	elif _drawer.visible and _tool == Tool.TEND:
		_draw_tend()
	elif _drawer.visible:
		_paper(DRAWER)
		_label(Vector2(0, -75), "Seeds and saplings", BAR.size.x, GOLD, 15)
		for kind in _species:
			var button := _species[kind]
			if not button.visible:
				continue
			var rect := Rect2(DRAWER.position + button.position, button.size)
			if _filter == kind or (button.is_hovered() and not button.disabled):
				_box(rect, Color("37584b"), GOLD if _filter == kind else Color("688171"), 9)
			var texture: Texture2D = FloraRenderer.MATERIALS[kind]
			var dims := texture.get_size() * (28.0 / texture.get_height())
			var at := rect.get_center() - Vector2(0, 10)
			draw_texture_rect(texture, Rect2(at - dims / 2, dims), false,
				Color("b6cbb386") if button.disabled else Color.WHITE)
			_label(rect.position + Vector2(0, 49), NAMES[kind], rect.size.x,
				QUIET if button.disabled else IVORY, 15)
	if _note.visible:
		_paper(NOTE)
		var lines := _text.split("\n")
		var y := -36 if lines.size() == 1 else -47
		for line in lines:
			_label(Vector2(NOTE.position.x, y), line, NOTE.size.x, IVORY, 15)
			y += 21
