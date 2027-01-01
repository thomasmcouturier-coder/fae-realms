extends Node2D
## Two low recovery cups and a raised fork for the clearing's pine sapling.

var has_pine := false:
	set(value):
		if value != has_pine:
			has_pine = value
			queue_redraw()


func attachment(kind: String) -> Vector2:
	if kind == "pine":
		return Vector2(0, -46)
	return Vector2(-16, -17) if kind == "red" else Vector2(16, -20)


func hit_at(point: Vector2) -> bool:
	return absf(point.x) <= 43 and absf(point.y + 4.0 + 0.009 * point.x * point.x) < 12


func _draw() -> void:
	# A diffuse patch of shade, with a tighter shadow where each cup meets the soil.
	draw_set_transform(Vector2(0, 5), 0, Vector2(1, 0.24))
	for radius in range(62, 23, -3):
		draw_circle(Vector2.ZERO, radius, Color("0c202516"), true, -1, true)
	for side: int in [-1, 1]:
		draw_set_transform(Vector2(side * 19, 5), 0, Vector2(1, 0.25))
		for radius in range(26, 8, -3):
			draw_circle(Vector2.ZERO, radius, Color("0c181e20"), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	if has_pine:
		var fork := PackedVector2Array([Vector2(-4, 0), Vector2(2, -12), Vector2(-2, -25), Vector2(0, -34)])
		draw_polyline(fork, Color("2b332e"), 10, true)
		draw_polyline(fork, Color("725846"), 7, true)
		draw_polyline(fork, Color("ae8963"), 2, true)
		draw_arc(Vector2(0, -42), 12, 0.34, PI - 0.34, 16, Color("43312b"), 5, true)
		draw_arc(Vector2(0, -42), 12, 0.34, PI - 0.34, 16, Color("c2a873"), 1.8, true)
		_draw_tuft(Vector2(-5, -25), -1)
	for side: int in [-1, 1]:
		var arc := PackedVector2Array()
		for i in 15:
			var t := i / 14.0
			arc.append(Vector2(side * (2 + 35 * t), -12 + 14 * sin(t * PI) - 6 * t))
		for layer in [[13, "302d32"], [10, "604e49"], [5, "887564"]]:
			draw_polyline(arc, Color(layer[1]), layer[0], true)
		for i in 8:
			var pos := arc[i+3] + Vector2(0, -5)
			draw_circle(pos, 3.6, Color("344f42"), true, -1, true)
			var tuft := pos + Vector2(0, -1.2 - 0.6 * sin(i * 2.3 + side))
			draw_circle(tuft, 2.4, Color("637b5a") if i % 2 else Color("536d50"), true, -1, true)
		var end := Vector2(side * 36, -17)
		draw_line(end, Vector2(side * 47, 6), Color("51413e"), 4, true)
		draw_line(end, Vector2(side * 41, -23), Color("687f60"), 3, true)
		_draw_tuft(Vector2(side * 46, 8), side)


func _draw_tuft(base: Vector2, side: int) -> void:
	# Foreground blades cross the end of the wood, leaving both cups clear.
	for i in 7:
		var lean := i - 3
		var root := base + Vector2(lean * 2, cos(i * 2.4))
		var height := 5 + (i * 5 + side + 1) % 7
		var tip := root + Vector2(lean * 1.6 + side, -height)
		var bend := root.lerp(tip, 0.45) + Vector2(1.6, 0)
		var blade := PackedVector2Array([root - Vector2(2, 0), tip, bend, root + Vector2(2, 0)])
		draw_colored_polygon(blade, Color("365443") if i % 2 else Color("4c694c"))
		draw_line(tip, bend, Color("788f66"), 1, true)
