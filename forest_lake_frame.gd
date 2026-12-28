extends Node2D
## An opaque, low-growing shoreline form for a tree that would hide the water.

var tree: SanctuaryTree
var pond_center: Vector2


func contains_spot(spot: Vector2) -> bool:
	return to_local(spot).length() < 42.0


func _curve(start: Vector2, control: Vector2, end: Vector2, width: float, color: Color) -> void:
	var previous := start
	for index in range(1, 13):
		var t := index / 12.0
		var next := start.lerp(control, t).lerp(control.lerp(end, t), t)
		draw_line(previous, next, color, width * (1.0 - 0.8 * t), true)
		previous = next


func _draw() -> void:
	var growth := clampf(tree.get_node("TreeSprite").scale.x / 0.6, 0.25, 1.0)
	var water_bottom := to_local(pond_center).y + 68.0
	var top := maxf(-48.0 * growth, water_bottom)
	var bark := Color(0.30, 0.27, 0.21)
	var wood := Color(0.47, 0.39, 0.28)
	var moss := Color(0.46, 0.57, 0.32)
	var ground := PackedVector2Array()
	for index in range(32):
		var angle := TAU * index / 32.0
		var wobble := 1.0 + 0.12 * sin(index * 2.7)
		ground.append(Vector2(cos(angle) * 62.0, sin(angle) * 13.0) * growth * wobble + Vector2(0, 7))
	draw_colored_polygon(ground, Color(0.25, 0.36, 0.25, 0.65))
	var trunk_top := Vector2(-7.0 * growth, top)
	_curve(Vector2.ZERO, Vector2(8, top * 0.4), trunk_top, 24.0 * growth, bark)
	_curve(Vector2(-4, 0), Vector2(2, top * 0.4), trunk_top + Vector2(-3, 0), 9.0 * growth, wood)
	for index in range(7):
		var side := -1.0 if index % 2 == 0 else 1.0
		var length := (36.0 + index * 6.0) * growth
		var end := Vector2(side * length, -9.0 + index * 5.0)
		var control := Vector2(side * length * 0.50, -19.0 + index * 5.0)
		_curve(Vector2(0, -3), control, end, (25.0 - index) * growth, bark)
		_curve(Vector2(0, -4), control + Vector2(0, -2), end, (10.0 - index * 0.7) * growth, wood)
		_curve(Vector2(0, -5), control + Vector2(0, -3), end + Vector2(0, -2), 4.0 * growth, moss)
		if index > 1:
			var fork := control.lerp(end, 0.45)
			_curve(fork, fork + Vector2(side * 13.0, -7.0) * growth, fork + Vector2(side * 27.0, -5.0) * growth, 5.0 * growth, bark)
	for index in range(7):
		var x := (index - 3) * 7.0 * growth
		draw_circle(Vector2(x, -5 + absf(x) * 0.13), (4.0 + index % 3) * growth, moss)
	if tree.is_pine:
		for side in [-1.0, 1.0]:
			for index in range(3):
				var start := trunk_top + Vector2(0, index * 5.0 * growth)
				var end := start + Vector2(side * (18.0 + index * 5.0), 12.0 + index * 2.0) * growth
				_curve(start, start + Vector2(side * 13, 1) * growth, end, 5.0 * growth, Color(0.28, 0.43, 0.32))
	if tree.is_awake:
		draw_circle(trunk_top, 6.0 + 5.0 * tree.charge, Color(0.84, 0.80, 1.0, 0.35 + 0.35 * tree.charge))
