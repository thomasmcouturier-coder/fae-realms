class_name ReflectionProxy
extends Node2D
## A purely visual chase, clipped by BankWater. No source, circuit or dew references.

var resident_id: StringName = &""
var facing := 1
var leap := 0.0
var awake := 0.0
var _time := 0.0
var _anchor := Vector2.ZERO
var _start := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	modulate = Color(1.03, 1.16, 1.28, 0.94)
	hide()


func bind(id: StringName, surface: Vector2) -> void:
	if id == resident_id:
		return
	resident_id = id
	visible = id == GardenSanctuary.KIARA
	_start = _time
	_anchor = (surface / PondBank.BOUNDS.size - Vector2(0.5, 0.5)) * Vector2(72, 13)


func present(time: float) -> void:
	_time = time
	if not visible:
		return
	var t := (time - _start) / 3.4
	var phase := fposmod(t, 1.0)
	facing = 1 if floori(t) % 2 == 0 else -1
	awake = smoothstep(0.13, 0.35, phase) * (1 - smoothstep(0.76, 0.97, phase))
	var flight := clampf((phase - 0.35) / 0.41, 0, 1)
	leap = 4 * flight * (1 - flight)
	position = _anchor + Vector2(facing * (41 - 82 * flight), 10 - 30 * leap)
	queue_redraw()


# One fur strip along a jointed centreline. Shared normals keep both edges
# continuous around the hock and the tip tapers independently of the haunch.
func _fur(path: PackedVector2Array, width: float, tip_width: float) -> void:
	var sheet := FaunaView.ART.get_size()
	var top := 348.0 / sheet.y
	var bottom := 374.0 / sheet.y
	var previous := Vector2.ZERO
	var last := path.size() - 1
	for i in path.size():
		var across := path[maxi(0, i - 1)].direction_to(path[mini(i + 1, last)]).orthogonal()
		across *= lerpf(width, tip_width, float(i) / last)
		if i > 0:
			var a := path[i - 1]
			var b := path[i]
			var u := (310.0 + 94.0 * (i - 1) / last) / sheet.x
			var v := (310.0 + 94.0 * i / last) / sheet.x
			draw_primitive(PackedVector2Array([a - previous, b - across, b + across, a + previous]),
				PackedColorArray([Color.WHITE]), PackedVector2Array([Vector2(u, top), Vector2(v, top),
					Vector2(v, bottom), Vector2(u, bottom)]), FaunaView.ART)
		previous = across


func _draw() -> void:
	# The star stays just ahead of the reaching forepaw. Turn the complete rig.
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing * 0.89, 0.81))
	var star := FaunaView.paw(&"left_front", 1, awake, leap) + Vector2(-12 + 10 * leap, -6 + 3 * sin(_time * 4))
	for i in 4:
		draw_circle(star + Vector2.RIGHT * i * 6, 5.0 - i, Color("a8f4ff41"), true, -1, true)
	draw_line(star + Vector2.UP * 5, star + Vector2.DOWN * 5, Color("fff4b2"), 1.6, true)
	draw_line(star + Vector2.LEFT * 4, star + Vector2.RIGHT * 4, Color.WHITE, 1.5, true)
	if awake <= 0.04:
		FaunaView.draw_curl(self, _time)
		return
	var hip := Vector2(9 + 3 * leap, 4 - 6 * leap)
	var shoulder := Vector2(-7 - 4 * leap, 4 - 5 * awake - 3 * leap)
	var tail := PackedVector2Array()
	var tip := Vector2(-7 + awake * 36 + 13 * leap, 14 - 23 * awake + sin(_time * 4) * 5)
	for i in 21:
		tail.append(hip.bezier_interpolate(hip + Vector2(17, -5),
			Vector2(19 + 14 * leap, 23 - awake * 48), tip, i / 20.0))
	_fur(tail, 3.2, 0.85)
	for limb in FaunaView.PAWS:
		var foot := FaunaView.paw(limb, 1, awake, leap)
		var front := String(limb).ends_with("front")
		var root := shoulder if front else hip
		var joint := root.lerp(foot, 0.52) + Vector2(3 if front else -4, 4 * leap)
		var leg := PackedVector2Array([root, root.lerp(joint, 0.78), joint, joint.lerp(foot, 0.24), foot])
		_fur(leg, 3.5 if front else 4.4, 1.95)
		FaunaView.draw_paw(self, limb, foot)
	# Stretch through the spine while the ankles trail the hips. Keep the
	# face round and lift the chin towards the little star.
	var torso := Rect2(shoulder.x - 7, hip.y - 12 - awake * 2, hip.x - shoulder.x + 15, 23 - leap * 4)
	draw_texture_rect_region(FaunaView.ART, torso, FaunaView.FLANK)
	var head := shoulder + Vector2(-6 - leap * 2, -2 - awake * 5)
	draw_texture_rect_region(FaunaView.ART, Rect2(head - Vector2(13, 13), Vector2(26, 26)), FaunaView.HEAD)
	if awake < 0.45:
		var fade := 1.0 - smoothstep(0.04, 0.45, awake)
		draw_texture_rect_region(FaunaView.ART, Rect2(-30, -20, 60, 40), FaunaView.CURL, Color(Color.WHITE, fade))
