class_name FaunaView
extends Node2D
## Surface resident. The anatomy is authored facing left. Mirror the whole pose,
## never the limb labels, so a marking travels with its paw through every turn.

const ART := preload("res://art/fauna/kiara.png")
const HEAD := Rect2(310, 0, 280, 290)
const CURL := Rect2(0, 0, 300, 200)
const RIBS := Rect2(154, 210, 150, 127)
const SLEEPING_HEAD := Rect2(0, 206, 147, 153)
const STRAW := Color("e6cd97")
const DOT := Color("edd29b")
const PAWS := [&"right_front", &"right_back", &"left_back", &"left_front"]
const TUCKED := [Vector2(-17, 12), Vector2(1, 10.4), Vector2(6, 10), Vector2(-11.8, 14.4)]
const EXTENDED := [Vector2(-30, 8), Vector2(36, 8), Vector2(26, 17), Vector2(-38, -5)]
const READY := [Vector2(-14, 15), Vector2(14, 14), Vector2(6, 16), Vector2(-22, 13)]
var resident_id: StringName = &""
var facing := 1
var _time := 0.0
var _retreat := -1.0
var _light := GradientTexture2D.new()


func _ready() -> void:
	var warmth := Gradient.new()
	warmth.offsets = PackedFloat32Array([0, 0.58, 1])
	warmth.colors = PackedColorArray([Color("ffe799bc"), Color("ffc75655"), Color("ffdc6800")])
	_light.gradient = warmth
	_light.fill = GradientTexture2D.FILL_RADIAL
	_light.fill_from = Vector2(0.5, 0.5)
	_light.fill_to = Vector2(1, 0.5)
	_light.width = 160
	_light.height = 100
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 2
	hide()


func sync(home: GardenSanctuary, rose: Vector2, ground: GardenGround) -> void:
	if home.resting:
		if resident_id == home.resident_id:
			return
		resident_id = home.resident_id
		position = rose
		# Curl beside the rose on the dry side of the bank, looking back at it.
		for offset: Vector2 in [Vector2(43, -9), Vector2(-43, -9), Vector2(31, 26), Vector2(-31, 26),
				Vector2(31, -36), Vector2(-31, -36)]:
			if ground.refusal(rose + offset, 22).is_empty():
				position += offset
				break
		facing = 1 if position.x >= rose.x else -1
		_retreat = -1
		modulate.a = 1
		show()
	elif not resident_id.is_empty():
		resident_id = &""
		_retreat = _time
	elif home.resident_id.is_empty():
		hide()


func present(time: float) -> void:
	_time = time
	if not visible:
		return
	if _retreat >= 0:
		modulate.a = 1 - smoothstep(0.0, 1.6, time - _retreat)
		if modulate.a <= 0:
			hide()
	queue_redraw()


func hit_at(point: Vector2) -> bool:
	return visible and resident_id == GardenSanctuary.KIARA and ((point - position) / Vector2(28, 18)).length_squared() <= 1


static func marking(limb: StringName) -> Color:
	match limb:
		&"left_front": return STRAW
		&"right_back": return DOT
	return Color.TRANSPARENT


static func paw(limb: StringName, direction: int, awake := 0.0, leap := 0.0) -> Vector2:
	var index := PAWS.find(limb)
	var foot: Vector2 = TUCKED[index].lerp(READY[index], awake)
	return foot.lerp(EXTENDED[index], leap) * Vector2(direction, 1)


static func draw_paw(canvas: Node2D, limb: StringName, foot: Vector2, curled := false) -> void:
	var pigment := marking(limb)
	if curled:
		if pigment == STRAW:
			canvas.draw_texture_rect_region(ART, Rect2(foot - Vector2(3.8, 2.6), Vector2(10, 5.2)),
				Rect2(310, 310, 50, 26))
		elif pigment == DOT:
			canvas.draw_texture_rect_region(ART, Rect2(foot - Vector2(3, 2.2), Vector2(6.6, 4.6)),
				Rect2(370, 310, 33, 23))
		return
	if pigment == STRAW:
		canvas.draw_texture_rect_region(ART, Rect2(foot - Vector2(4.3, 3.9), Vector2(10, 8.6)), Rect2(414, 306, 90, 80))
	else:
		var plate := Rect2(164, 359, 90, 70) if pigment == DOT else Rect2(505, 304, 90, 70)
		var width := -10.0 if limb in [&"right_back", &"left_back"] else 10.0
		canvas.draw_texture_rect_region(ART, Rect2(foot - Vector2(5, 3.9), Vector2(width, 7.8)), plate)


static func draw_curl(canvas: Node2D, time: float) -> void:
	canvas.draw_texture_rect_region(ART, Rect2(-30, -20, 60, 40), CURL)
	var rise := 0.45 + 0.42 * sin(time * 2.65)
	canvas.draw_texture_rect_region(ART, Rect2(-6.2, -20 - rise, 30, 25.4 + rise), RIBS)
	for limb in PAWS:
		draw_paw(canvas, limb, paw(limb, 1), true)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing, 1))
	draw_texture_rect(_light, Rect2(-79, -41, 148, 84), false)
	for i in 6:
		var x := -78.0 + i * 5
		draw_colored_polygon(PackedVector2Array([Vector2(x, -126), Vector2(x + 43, -126),
			Vector2(37 - i * 3, 11), Vector2(-42 + i * 3, 11)]), Color("fff7ab0e"))
	draw_set_transform(Vector2(1, 12), 0, Vector2(1, 0.34))
	draw_circle(Vector2.ZERO, 27, Color("39232177"), true, -1, true)
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing, 1))
	draw_curl(self, _time)
	for i in 7:
		var t := fposmod(0.23 * i + _time * 0.13, 1.0)
		var mote := Vector2(-32 + (i * 17) % 53 + 7 * sin(_time + i), 12 - 68 * t)
		draw_circle(mote, 1.25, Color(1, 0.92, 0.55, sin(PI * t)), true, -1, true)
