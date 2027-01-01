class_name ChronicleView
extends Control
## Only the visible panels intercept garden input.

signal new_garden

const OPEN := Rect2(18, 487, 468, 123)
const FOLDED := Rect2(18, 570, 163, 40)
const ROWS := 4
const GOLD := Color("e5c587")
const IVORY := Color("fff1ca")
const TINTS := {
	"kiara": Color("ffca73"),
	"bud": Color("dfbbff"), "dew": Color("aceaff"), "awake": Color("a3f3c6"),
	"walk": Color("ffe293"), "rare": Color("ffb7a2"), "mythic": Color("ffdf84"),
}
const TEXT := {
	"kiara": "Kiara curls up beside the white rose in a sunbeam.",
	"bud": "A shore bloom touches reflected night and buds a Moonbell.",
	"dew": "Opalescent night-dew gathers on the leaf.",
	"awake": "The broadleaf’s roots awaken and relay light.",
	"walk": "A ripe red seed unfolds its legs and sets out for light.",
	"awaken": "You wake another broadleaf with night-dew.",
}
const SUBJECTS := {"red": "Solar Burgundy", "moonbell": "Moonbell", "pine": "pine", "broadleaf": "broadleaf"}
const VERBS := {"plant": "planted", "move": "moved", "compost": "composted"}

var new_button := Button.new()
var folded := false
var _panel := Control.new()
var _toggle := Button.new()
var _older := Button.new()
var _newer := Button.new()
var _font := SystemFont.new()
var _book: GardenChronicle
var _revision := -1
var _offset := 0
var _idle := 0.0
var _notice := ""
var _remaining := 0.0
var _unread := false


static func tint(key: String) -> Color:
	return TINTS.get(key.get_slice("/", 0), Color("d7e6d4"))


static func line(key: String) -> String:
	if TEXT.has(key):
		return TEXT[key]
	var verb := key.get_slice("/", 0)
	var kind := key.get_slice("/", 1)
	if verb in ["rare", "mythic"]:
		return "First %s discovery · %s" % [verb.capitalize(), Botany.NAMES[kind]]
	return "You %s a %s." % [VERBS[verb], SUBJECTS[kind]]


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_font.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	add_child(_panel)
	_panel.draw.connect(_draw_panel)
	_panel.gui_input.connect(_scroll)
	_panel.mouse_force_pass_scroll_events = false
	_button(_panel, _toggle, Rect2(0, 0, 380, 38), "Fold or open the Chronicle")
	_button(_panel, _older, Rect2(386, 5, 35, 30), "Older entries")
	_button(_panel, _newer, Rect2(422, 5, 35, 30), "Newer entries")
	_button(self, new_button, Rect2(995, 18, 139, 37), "Start a new garden")
	new_button.pressed.connect(new_garden.emit)
	new_button.draw.connect(_draw_new)
	_toggle.pressed.connect(_fold)
	_older.pressed.connect(_turn.bind(ROWS))
	_newer.pressed.connect(_turn.bind(-ROWS))
	_layout()


func _button(parent: Control, button: Button, rect: Rect2, hint: String) -> void:
	button.focus_mode = FOCUS_NONE
	button.flat = true
	button.tooltip_text = hint
	button.position = rect.position
	button.size = rect.size
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	parent.add_child(button)
	button.mouse_entered.connect(parent.queue_redraw)
	button.mouse_exited.connect(parent.queue_redraw)


func _layout() -> void:
	var rect := FOLDED if folded else OPEN
	_panel.position = rect.position
	_panel.size = rect.size
	_toggle.size.x = rect.size.x if folded else 380.0
	_older.visible = not folded
	_newer.visible = not folded
	_turn(0)


func _fold() -> void:
	folded = not folded
	_unread = false
	_offset = 0
	_layout()


func _scroll(event: InputEvent) -> void:
	if not folded and event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_turn(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			_panel.accept_event()


func _turn(amount: int) -> void:
	var last := maxi(0, _book.entries.size() - ROWS) if _book != null else 0
	_offset = clampi(_offset + amount, 0, last)
	_older.disabled = _offset == last
	_newer.disabled = _offset == 0
	_idle = 0.0
	_panel.modulate.a = 1.0
	_panel.queue_redraw()


func refresh(book: GardenChronicle) -> void:
	if book == _book and _revision == book.revision:
		return
	if book != _book:
		folded = false
		_unread = false
		_layout()
	_book = book
	_revision = book.revision
	_unread = folded
	_offset = 0
	_turn(0)


func notice(message: String, permanent := false) -> void:
	_notice = message
	_remaining = INF if permanent else 6.0
	queue_redraw()


func _process(delta: float) -> void:
	_idle += delta
	if _panel.get_global_rect().has_point(get_global_mouse_position()):
		_idle = 0
	_panel.modulate.a = 1.0 if _unread else 1.0 - 0.28 * smoothstep(6.0, 9.0, _idle)
	if _remaining > 0:
		_remaining -= delta
		if _remaining <= 0:
			_notice = ""
			queue_redraw()


func _frame(canvas: Control, rect: Rect2, hovered := false) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("27483ff5") if hovered else Color("102d2beb")
	style.border_color = GOLD if hovered else Color("ac996b")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.shadow_size = 5
	style.shadow_color = Color("07182180")
	canvas.draw_style_box(style, rect)
	style.shadow_size = 0
	style.bg_color = Color.TRANSPARENT
	style.border_color = Color("587060ac")
	style.set_corner_radius_all(9)
	canvas.draw_style_box(style, rect.grow(-3))


func _draw_new() -> void:
	_frame(new_button, Rect2(Vector2.ZERO, new_button.size), new_button.is_hovered())
	new_button.draw_string(_font, Vector2(0, 24), "New garden", HORIZONTAL_ALIGNMENT_CENTER, 139, 16, IVORY)


func _draw() -> void:
	if not _notice.is_empty():
		var box := Rect2(353, 18, 446, 37)
		_frame(self, box)
		draw_string(_font, box.position + Vector2(0, 24), _notice, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 14, IVORY)


func _draw_panel() -> void:
	var width := _panel.size.x
	_frame(_panel, Rect2(Vector2.ZERO, _panel.size), _toggle.is_hovered())
	var gold := IVORY if _toggle.is_hovered() else GOLD
	_panel.draw_colored_polygon(PackedVector2Array([Vector2(19, 26), Vector2(21, 16),
		Vector2(34, 9), Vector2(31, 19), Vector2(25, 22), Vector2(28, 22)]), gold)
	_panel.draw_line(Vector2(16, 30), Vector2(30, 13), Color("779673"), 1.6, true)
	_panel.draw_string(_font, Vector2(41, 26), "Chronicle", HORIZONTAL_ALIGNMENT_LEFT, 96, 17, gold)
	var direction := -1 if folded else 1
	_panel.draw_polyline(PackedVector2Array([Vector2(130, 20 - direction * 2), Vector2(136, 20 + direction * 3),
		Vector2(142, 20 - direction * 2)]), gold, 1.7, true)
	if folded:
		if _unread:
			_panel.draw_circle(Vector2(width - 8, 7), 4.0, Color("fff292"), true, -1, true)
		return
	for button: Button in [_older, _newer]:
		var c := button.get_rect().get_center()
		var sign_y := -1 if button == _older else 1
		var color := Color("668476") if button.disabled else (IVORY if button.is_hovered() else GOLD)
		_panel.draw_polyline(PackedVector2Array([c + Vector2(-6, -sign_y * 3), c + Vector2(0, sign_y * 3),
			c + Vector2(6, -sign_y * 3)]), color, 1.8, true)
	_panel.draw_line(Vector2(16, 37), Vector2(width - 16, 37), Color("72856eaa"))
	if _book == null:
		return
	var count := _book.entries.size()
	if count == 0:
		_panel.draw_string(_font, Vector2(18, 66), "Choose the seed in the burgundy flower.",
			HORIZONTAL_ALIGNMENT_LEFT, 430, 15, IVORY)
		_panel.draw_string(_font, Vector2(18, 92), "Find dry soil where its roots can reach the pond.",
			HORIZONTAL_ALIGNMENT_LEFT, 430, 14, Color("bed7c1"))
		return
	var end := count - _offset
	var start := maxi(0, end - ROWS)
	_panel.draw_string(_font, Vector2(245, 25), "%d–%d of %d" % [start + 1, end, count],
		HORIZONTAL_ALIGNMENT_RIGHT, 135, 13, Color("b6ccae"))
	for index in range(start, end):
		var key := _book.entries[index]
		var ink := tint(key)
		var y := 55 + 19 * (index - start)
		_panel.draw_circle(Vector2(20, y - 5), 2.2, ink, true, -1, true)
		_panel.draw_string(_font, Vector2(30, y), line(key), HORIZONTAL_ALIGNMENT_LEFT, width - 44, 14, ink)
