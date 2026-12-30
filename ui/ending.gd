extends CanvasLayer
## The garden's closing moment, the pressed-flower book and the postcard.

const Drizzelknot := preload("res://creatures/drizzelknot.gd")
const INK := Color(0.24, 0.2, 0.18)
const PAGES := [
	[ResourcePickup.ResourceType.FLOWER_SEED, "Red flower", "Likes company. Three make a circle.", preload("res://placeholder_art/red_flower.svg")],
	[ResourcePickup.ResourceType.MOON_SEED, "Moonbell", "Sends its light far, even round a lake.", preload("res://placeholder_art/moonbell.svg")],
	[ResourcePickup.ResourceType.WOODLAND_SEED, "Woodland flower", "Born of water and the shade of trees.", preload("res://placeholder_art/woodland_flower.svg")],
]

const PLANT_NAMES := {
	ResourcePickup.ResourceType.FLOWER_SEED: "A red flower",
	ResourcePickup.ResourceType.MOON_SEED: "A moonbell",
	ResourcePickup.ResourceType.WOODLAND_SEED: "A woodland flower",
	ResourcePickup.ResourceType.TREE_SAPLING: "An old tree",
	ResourcePickup.ResourceType.PINE_SAPLING: "A pine",
}

var _picking: Label
var clearing: Node2D
## The kinds of flower that have ever grown here.
var found: Array = []
var _sheet: Control
var _storm_art: Node2D


func _ready() -> void:
	layer = 3


func record(flowers: Array) -> void:
	for flower: SacredPlant in flowers:
		var type: int = flower.seed_type
		if not type in found:
			found.append(type)


func is_open() -> bool:
	return _sheet != null


func close() -> void:
	if _sheet != null:
		remove_child(_sheet)
		_sheet.queue_free()
		_sheet = null
		_storm_art = null


func show_moment() -> void:
	var box := _open_sheet("The garden has answered")
	var words := _label("A little storm has made its home among your flowers,\nand the lanternwings have come back to see.", 16)
	box.add_child(words)
	var buttons := _row(box)
	_button(buttons, "Open the book", show_book)
	_button(buttons, "Make a postcard", choose_postcard)
	_button(buttons, "Keep gardening", close)
	_sheet.modulate = Color(1.6, 1.45, 1.0, 0.0)
	create_tween().tween_property(_sheet, "modulate", Color.WHITE, 2.0)


func show_book() -> void:
	var box := _open_sheet("Pressed flowers")
	var pages := _row(box)
	for page: Array in PAGES:
		var known: bool = page[0] in found
		var leaf := _leaf(pages)
		var picture := TextureRect.new()
		picture.custom_minimum_size = Vector2(150, 130)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture = page[3]
		picture.modulate = Color(0.95, 0.88, 0.8) if known else Color(0.5, 0.45, 0.4, 0.15)
		leaf.add_child(picture)
		leaf.add_child(_label(page[1] if known else "?", 17))
		leaf.add_child(_label(page[2] if known else "An empty page.", 12))
	var storms: Array = clearing._lanternwings.storms
	var last := _leaf(pages)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(150, 130)
	last.add_child(frame)
	if not storms.is_empty():
		_storm_art = Drizzelknot.new()
		_storm_art.parents = storms[0].parents
		_storm_art.position = Vector2(92, 160)
		_storm_art.scale = Vector2.ONE * 1.2
		frame.add_child(_storm_art)
	last.add_child(_label("Drizzelknot" if not storms.is_empty() else "?", 17))
	last.add_child(_label("A pocket storm, child of three lanternwings." if not storms.is_empty() else "The last page is still empty.", 12))
	var buttons := _row(box)
	_button(buttons, "Make a postcard", choose_postcard)
	_button(buttons, "Close", close)


func choose_postcard() -> void:
	var box := _open_sheet("What should your postcard show?")
	var buttons := _row(box)
	_button(buttons, "The whole forest", make_postcard)
	_button(buttons, "The pond", func() -> void: make_postcard(_pond_area(), "By the pond"))
	_button(buttons, "One plant", _start_picking)
	_button(_row(box), "Not now", close)


func _start_picking() -> void:
	close()
	_picking = Label.new()
	_picking.text = "Click a plant for your postcard. Right-click to cancel."
	_picking.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picking.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_picking.offset_top = 16.0
	_picking.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_picking)


func _stop_picking() -> void:
	if _picking != null:
		_picking.queue_free()
		_picking = null


func _unhandled_input(event: InputEvent) -> void:
	if _picking == null or not event is InputEventMouseButton or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_stop_picking()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		var spot: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
		var chosen = clearing._gardening.plant_at(spot)
		if chosen != null:
			_stop_picking()
			make_postcard(_plant_area(chosen.sprite), PLANT_NAMES.get(chosen.resource_type, "From my garden"))


func _pond_area() -> Rect2:
	var shape: CollisionPolygon2D = clearing.pond.get_node("WaterShape")
	var area := Rect2(shape.to_global(shape.polygon[0]), Vector2.ZERO)
	for point in shape.polygon:
		area = area.expand(shape.to_global(point))
	return area.grow(60.0)


func _plant_area(sprite: Sprite2D) -> Rect2:
	var area: Rect2 = sprite.global_transform * sprite.get_rect()
	return area.grow(area.size.y * 0.25)


## Widens `area` to the shape of the screen, no closer than 4x and inside the garden.
func framed(area: Rect2) -> Rect2:
	var view := get_viewport().get_visible_rect().size
	var width := clampf(maxf(area.size.x, area.size.y * view.x / view.y), view.x / 4.0, view.x)
	var size := Vector2(width, width * view.y / view.x)
	var corner := (area.get_center() - size * 0.5).clamp(Vector2.ZERO, view - size)
	return Rect2(corner, size)


## Saves a picture of the garden, or of the given part of it. It is only ever
## written to this computer.
func make_postcard(area: Rect2 = Rect2(), words: String = "") -> void:
	close()
	_stop_picking()
	if words.is_empty():
		words = "From my garden" if clearing._lanternwings.storms.is_empty() else "The garden answered"
	var interface: CanvasLayer = clearing.get_node("Interface")
	interface.hide()
	clearing._preview.hide()
	var viewport := get_viewport()
	var usual := viewport.canvas_transform
	if area.has_area():
		var part := framed(area)
		var zoom := viewport.get_visible_rect().size.x / part.size.x
		viewport.canvas_transform = Transform2D(0.0, Vector2(zoom, zoom), 0.0, -part.position * zoom)
	var border := Control.new()
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.draw.connect(func() -> void:
		border.draw_rect(Rect2(Vector2.ZERO, border.size), Color(0.95, 0.91, 0.82), false, 36.0)
		border.draw_rect(Rect2(Vector2(360, border.size.y - 58), Vector2(border.size.x - 720, 58)), Color(0.95, 0.91, 0.82)))
	add_child(border)
	var title := _label(words, 26)
	title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	title.offset_top = -48.0
	border.add_child(title)
	var image: Image = null
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		image = get_viewport().get_texture().get_image()
	remove_child(border)
	border.queue_free()
	viewport.canvas_transform = usual
	interface.show()
	clearing._preview.show()
	var path := "user://postcard_%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	var saved := image != null and image.save_png(path) == OK
	var box := _open_sheet("Your postcard is ready" if saved else "The postcard could not be made")
	box.add_child(_label(ProjectSettings.globalize_path(path) if saved else "Nothing was saved. Your garden is unchanged.", 13))
	_button(_row(box), "Keep gardening", close)


func _process(delta: float) -> void:
	if _storm_art != null:
		_storm_art.age += delta
		_storm_art.queue_redraw()


## A paper sheet over a dimmed garden. Clicks do not reach the ground behind it.
func _open_sheet(heading: String) -> VBoxContainer:
	close()
	_sheet = ColorRect.new()
	_sheet.color = Color(0.03, 0.08, 0.09, 0.55)
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _paper(Color(0.95, 0.91, 0.82), 22))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	box.add_child(_label(heading, 26))
	return box


func _paper(color: Color, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	style.set_content_margin_all(margin)
	return style


func _leaf(row: HBoxContainer) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _paper(Color(0.99, 0.96, 0.89), 10))
	row.add_child(panel)
	var leaf := VBoxContainer.new()
	leaf.custom_minimum_size = Vector2(170, 0)
	panel.add_child(leaf)
	return leaf


func _row(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	return row


func _label(words: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(150 if font_size < 16 else 420 if font_size != 17 else 150, 0)
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _button(row: HBoxContainer, words: String, action: Callable) -> void:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size = Vector2(150, 40)
	button.pressed.connect(action)
	row.add_child(button)
