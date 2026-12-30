## Draws a LightWeb: formation echoes, sigil stars, drifting motes and the charge layer.
## Contract:
## - Owned by one LightWeb as `_art`. It holds no garden state: it reads the web's threads,
##   loops, echoes, time, focus and exported look settings, and owns only drawing caches
##   (the mote texture, the charge colours and the detail level of the current frame).
## - draw() is called from LightWeb._draw and draw_charge() from the web's charge layer.
##   Every draw_* call goes to the web node or to the charge layer, never to a canvas of
##   its own, so z-order and output stay those of the web.
class_name LightWebArt
extends RefCounted

var web: LightWeb
var _mote_texture: GradientTexture2D
var _charge_colors: Gradient
var _detail: float = 1.0


func _init(light_web: LightWeb) -> void:
	web = light_web
	_mote_texture = LightWeb.make_mote_texture()
	_charge_colors = Gradient.new()
	_charge_colors.colors = PackedColorArray([SanctuaryTree.CHARGE_COLOR, SanctuaryTree.CHARGE_COLOR])


func draw() -> void:
	for echo in web._formation_echoes:
		_draw_formation_echo(echo)
	var total := 0.0
	for thread in web.threads:
		total += thread.path.get_baked_length()
	_detail = minf(1.0, LightWeb.FULL_DETAIL_LENGTH / maxf(total, 1.0))
	for loop in web.loops:
		if loop.is_sigil:
			_draw_sigil(loop)
	for thread in web.threads:
		if not thread.in_loop:
			_draw_breeze(thread.path, thread.colors, false, 0.75, 1.0, web)
	for loop in web.loops:
		_draw_breeze(loop.path, loop.colors, true, smoothstep(0.0, 2.0, loop.age), resting_level(loop), web)


func draw_charge() -> void:
	var canvas: CanvasItem = web._charge_layer
	for lead in web._flow.charge_leads:
		if is_instance_valid(lead[1]):
			_draw_breeze(lead[0], _charge_colors, false, lead[1].charge, 1.0, canvas)
	for thread in web.threads:
		var passing := minf(thread.a.charge, thread.b.charge)
		if passing > 0.02 and not thread.in_loop:
			_draw_breeze(thread.path, _charge_colors, false, passing, 1.0, canvas)
	for loop in web.loops:
		var passing := _average_charge(loop.members)
		if passing > 0.02:
			_draw_breeze(loop.path, _charge_colors, true, passing, resting_level(loop), canvas)


## A new pattern shines fully for a moment before it settles.
func resting_level(loop: LightWeb.LightLoop) -> float:
	return lerpf(1.0, web.resting_glow, smoothstep(6.0, 12.0, loop.age))


func glow_at(spot: Vector2, resting: float) -> float:
	if web.focus == null or not web.focus.is_valid():
		return 1.0
	var nearness := 1.0 - smoothstep(web.waking_distance * 0.4, web.waking_distance, spot.distance_to(web.focus.position()))
	return lerpf(resting, 1.0, nearness)


func _average_charge(flowers: Array[LightMember]) -> float:
	var sum := 0.0
	for flower in flowers:
		sum += flower.charge
	return sum / flowers.size()


func _draw_formation_echo(echo: Dictionary) -> void:
	var points: PackedVector2Array = echo["path"]
	if points.size() < 2:
		return
	var center := Vector2.ZERO
	for point in points:
		center += point
	center /= points.size()
	var glow := glow_at(center, web.resting_glow)
	var color: Color = echo["color"]
	web.draw_polyline(points, Color(color, 0.34 * glow), 1.4, echo["closed"])
	var star: PackedVector2Array = echo["star"]
	if not star.is_empty():
		web.draw_polyline(star, Color(color, 0.18 * glow), 1.2, true)
	var pentagram: PackedVector2Array = echo["pentagram"]
	if not pentagram.is_empty():
		web.draw_polyline(pentagram, Color(color, 0.16 * glow), 1.0, true)


## Motes spiral around a slowly meandering path, with a few short wisps of wind among them.
func _draw_breeze(path: Curve2D, blend: Gradient, closed: bool, strength: float, resting: float, canvas: CanvasItem) -> void:
	var time := web._time
	var length := path.get_baked_length()

	# A very full garden drops the wisps and keeps a few motes on every thread.
	var wisps := maxi(1, roundi(length / 110.0)) if _detail > 0.5 else 0
	for index in range(wisps):
		var head := length * index / maxi(1, roundi(length / 110.0)) + time * web.light_speed * 1.3
		var side := 4.0 * sin(time * 0.6 + index * 2.4)
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for step in range(25):
			var travelled := head - step * 4.0
			# Do not join the end of an open path to its beginning.
			if not closed and floorf(travelled / length) != floorf(head / length):
				break
			var along := step / 24.0
			points.append(_breeze_point(path, travelled, length, closed, Vector2(0.0, side)))
			colors.append(Color(blend.sample(fposmod(travelled, length) / length), 0.2 * strength * glow_at(points[-1], resting) * sin(PI * along) * _end_fade(travelled, length, closed)))
		if points.size() > 1:
			canvas.draw_polyline_colors(points, colors, 1.5, true)

	for index in range(maxi(maxi(2, roundi(6.0 * _detail)), int(length * _detail / 10.0))):
		var chance := fposmod(index * 0.618034, 1.0)
		var other_chance := fposmod(index * 0.754878, 1.0)
		var travelled := chance * length + time * web.light_speed * (0.7 + 0.6 * other_chance)
		var angle := time * (0.8 + 0.7 * chance) + other_chance * TAU
		var radius := web.spiral_radius * (0.35 + 0.65 * other_chance)
		var spot := _breeze_point(path, travelled, length, closed, Vector2(sin(angle), cos(angle)) * radius)
		# The far side of the spiral is smaller and dimmer, and gusts pass along the path.
		var depth := 0.5 + 0.5 * sin(angle)
		var gust := 0.6 + 0.4 * sin(TAU * 2.0 * travelled / length - time * 0.9)
		var alpha := strength * glow_at(spot, resting) * gust * (0.4 + 0.6 * depth) * _end_fade(travelled, length, closed)
		var size := (6.0 + 6.0 * other_chance) * (0.7 + 0.3 * depth)
		canvas.draw_texture_rect(_mote_texture, Rect2(spot - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, Color(blend.sample(fposmod(travelled, length) / length), alpha))


func _breeze_point(path: Curve2D, travelled: float, length: float, closed: bool, offset: Vector2) -> Vector2:
	var place := path.sample_baked_with_rotation(fposmod(travelled, length))
	# Whole waves keep the meander seamless where a closed path meets itself.
	var waves := maxf(1.0, roundf(length / 120.0))
	var meander := 4.0 * sin(TAU * waves * travelled / length - web._time * 0.5)
	return place * ((offset + Vector2(0.0, meander)) * _end_fade(travelled, length, closed))


func _end_fade(travelled: float, length: float, closed: bool) -> float:
	return 1.0 if closed else sqrt(sin(PI * fposmod(travelled, length) / length))


## The formation star fades to a quiet five-point mark and tiny resting lights.
func _draw_sigil(loop: LightWeb.LightLoop) -> void:
	var time := web._time
	var a := loop.members[0].global_position
	var b := loop.members[1].global_position
	var c := loop.members[2].global_position
	var color := ((loop.members[0].light_color + loop.members[1].light_color + loop.members[2].light_color) / 3.0).lightened(0.4)
	# The largest circle inside the triangle, flattened to lie on the ground. It keeps
	# the star's shape even when the triangle itself is long and narrow.
	var sides := Vector3(b.distance_to(c), c.distance_to(a), a.distance_to(b))
	var perimeter := sides.x + sides.y + sides.z
	var center := (a * sides.x + b * sides.y + c * sides.z) / perimeter
	var radius := absf((b - a).cross(c - a)) / perimeter
	var axes := Vector2(radius, radius * 0.6) * smoothstep(0.0, 1.5, loop.age)

	var star := PackedVector2Array()
	for index in range(13):
		var angle := TAU * index / 12.0 + time * 0.04
		star.append(center + Vector2.from_angle(angle) * axes * (0.95 if index % 2 == 0 else 0.45))
	var line_strength := 1.0 - smoothstep(4.0, 9.0, loop.age)
	if line_strength > 0.0:
		web.draw_polyline(star, Color(color, 0.3 * line_strength), 1.5, true)

	var glow := glow_at(center, resting_level(loop))
	var points := PackedVector2Array()
	for index in range(5):
		var angle := TAU * index / 5.0 - PI * 0.5 + time * 0.04
		points.append(center + Vector2.from_angle(angle) * axes * 0.62)
	var pentagram := PackedVector2Array()
	for index in [0, 2, 4, 1, 3, 0]:
		pentagram.append(points[index])
	web.draw_polyline(pentagram, Color(color, 0.2 * glow), 1.1, true)

	for index in range(0, 12, 2):
		var twinkle := 0.5 + 0.5 * sin(time * (0.7 + 0.13 * index) + index * 2.4)
		var size := 9.0 + 4.0 * twinkle
		web.draw_texture_rect(_mote_texture, Rect2(star[index] - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, Color(color, glow * (0.3 + 0.5 * twinkle)))
