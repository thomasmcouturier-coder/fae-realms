extends Node2D
## The old store site has two bare root cups until a lineage needs recovery.


func attachment(kind: String) -> Vector2:
	return Vector2(-16, -17) if kind == "red" else Vector2(16, -20)


func hit_at(point: Vector2) -> bool:
	return absf(point.x) <= 43 and absf(point.y + 4.0 + 0.009 * point.x * point.x) < 12


func _draw() -> void:
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(1, 0.26))
	for radius in range(57, 32, -3):
		draw_circle(Vector2.ZERO, radius, Color("0d222919"), true, -1, true)
	for side: int in [-1, 1]:
		draw_set_transform(Vector2(side * 26, 4), 0, Vector2(1, 0.20))
		draw_circle(Vector2.ZERO, 24, Color("111e2655"), true, -1, true)
		draw_set_transform(Vector2.ZERO)
		var arc := PackedVector2Array()
		for i in 15:
			var t := i / 14.0
			arc.append(Vector2(side * (2 + 35 * t), -12 + 14 * sin(t * PI) - 6 * t))
		for layer in [[13, "2d2831"], [10, "835845"], [5, "aa7850"]]:
			draw_polyline(arc, Color(layer[1]), layer[0], true)
		for i in 8:
			var pos := arc[i+3] + Vector2(0, -5)
			draw_circle(pos, 3.7, Color("416441"))
			draw_circle(pos + Vector2(0, -1.7), 2.5, Color("a9ba60"))
		var end := Vector2(side * 36, -17)
		draw_line(end, Vector2(side * 47, 6), Color("503636"), 4, true)
		draw_line(end, Vector2(side * 41, -23), Color("a5bd6c"), 3, true)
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
		draw_colored_polygon(blade, Color("385c40") if i % 2 else Color("537443"))
		draw_line(tip, bend, Color("93ac60"), 1, true)
