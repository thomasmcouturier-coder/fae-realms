class_name ReflectionProxy
extends Node2D
## A purely visual chase, clipped by BankWater. No source, circuit or dew references.

const WATER_LIGHT := preload("res://src/reflection/spirit.gdshader")
const FRAME := Vector2(112, 72)
const SCALE := 4
var resident_id: StringName = &""
var facing := 1
var leap := 0.0
var awake := 0.0
var _time := 0.0
var _anchor := Vector2.ZERO
var _start := 0.0
var _ink: KiaraPose
var _spirit: Sprite2D
var _light := ShaderMaterial.new()


func _ready() -> void:
	# BankWater draws its sky below us and its surface glints, pads and ripples above.
	show_behind_parent = true
	hide()


func _make_spirit() -> void:
	var layer := SubViewport.new()
	layer.size = Vector2i(FRAME * SCALE)
	layer.transparent_bg = true
	layer.disable_3d = true
	layer.gui_disable_input = true
	layer.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(layer)
	_ink = KiaraPose.new()
	_ink.position = FRAME * SCALE * 0.5
	_ink.scale = Vector2.ONE * SCALE
	_ink.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.add_child(_ink)
	_spirit = Sprite2D.new()
	_spirit.texture = layer.get_texture()
	_spirit.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_spirit.scale = Vector2.ONE / SCALE
	_light.shader = WATER_LIGHT
	_light.set_shader_parameter(&"supersample", float(SCALE))
	_spirit.material = _light
	add_child(_spirit)


func bind(id: StringName, surface: Vector2) -> void:
	if id == resident_id:
		return
	resident_id = id
	visible = id == GardenSanctuary.KIARA
	if visible and _ink == null:
		_make_spirit()
	_start = _time
	_anchor = (surface / PondBank.BOUNDS.size - Vector2(0.5, 0.5)) * Vector2(38, 8)


func present(time: float) -> void:
	_time = time
	if not visible:
		return
	var t := (time - _start) / 3.4
	var phase := fposmod(t, 1.0)
	facing = 1 if floori(t) % 2 == 0 else -1
	awake = smoothstep(0.11, 0.32, phase) * (1 - smoothstep(0.78, 0.97, phase))
	var flight := clampf((phase - 0.32) / 0.47, 0, 1)
	leap = 4 * flight * (1 - flight)
	# Stay in the deep basin throughout the arc, with space above both ears.
	position = _anchor + Vector2(facing * (48 - 96 * smoothstep(0, 1, flight)), 8 - 15 * leap)
	_ink.time = time
	_ink.awake = awake
	_ink.leap = leap
	_ink.queue_redraw()
	_ink.get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE
	_spirit.flip_h = facing < 0
	_spirit.rotation = facing * leap * (0.15 + (0.5 - flight) * 1.06)
	_light.set_shader_parameter(&"seconds", time)
	_light.set_shader_parameter(&"origin", position)
	_light.set_shader_parameter(&"pitch", _spirit.rotation)
	# Dissolve at the turn instead of snapping an opaque silhouette across the pond.
	modulate.a = smoothstep(0.0, 0.085, minf(phase, 1.0 - phase))
	queue_redraw()


func _draw() -> void:
	var reach := FaunaView.paw(&"left_front", 1, awake, leap)
	var star := reach + Vector2(-22 + 13 * leap, -17 + 13 * leap + 2 * sin(_time * 4))
	draw_set_transform(Vector2.ZERO, _spirit.rotation, Vector2(facing, 1))
	for i in 4:
		draw_circle(star, 10 - i * 2.5, Color(0.83, 1, 1, 0.07 * (i + 1)), true, -1, true)
	draw_circle(star, 6.5, Color("7364b85c"), true, -1, true)
	var points := PackedVector2Array()
	for i in 8:
		points.append(star + Vector2.from_angle(i * PI / 4) * (6.2 if i % 2 == 0 else 1.5))
	draw_colored_polygon(points, Color("fff3b9"))
	draw_circle(star, 1.7, Color.WHITE, true, -1, true)
	for i in 8:
		var age := fposmod(_time * 0.55 + i * 0.27, 1.0)
		var mote := Vector2(-24 + (i * 19) % 71 + 10 * age, 16 - 37 * age + sin(i * 2.4) * 7)
		draw_circle(mote, 0.55 + 0.6 * sin(PI * age), Color(0.74, 1, 1, sin(PI * age) * 0.89), true, -1, true)
