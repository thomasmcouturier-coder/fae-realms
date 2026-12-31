extends Node2D
## Static surround. The earthen lip follows the actual bank, under the water mask.

const WOODS := preload("res://art/bank/woodland.png")
var _shore: PackedVector2Array


func set_shore(vertices: PackedVector2Array) -> void:
	_shore = vertices.duplicate()
	_shore.append(vertices[0])
	queue_redraw()


func _draw() -> void:
	draw_texture(WOODS, Vector2.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = 704
	draw_polyline(_shore, Color("483738"), 11, true)
	draw_polyline(_shore, Color("906950"), 8, true)
	var clumps: Array[Vector3] = []
	for i in range(1, _shore.size()):
		var a := _shore[i-1]
		var b := _shore[i]
		var normal := a.direction_to(b).orthogonal()
		var count := ceili(a.distance_to(b) * 0.54)
		for j in count:
			var spot := a.lerp(b, float(j) / count)
			var radius := rng.randf_range(2.7, 4.9)
			var turf := spot + normal * (radius + (3 if normal.y < -0.1 else 0))
			draw_circle(turf, radius + 1.0, Color("48553b"), true, -1, true)
			clumps.append(Vector3(turf.x, turf.y, radius))
	# Fill all clumps after outlining the whole rim, so adjacent strokes merge.
	for clump in clumps:
		var center := Vector2(clump.x, clump.y)
		draw_circle(center, clump.z + 0.5, Color("7b9a55"), true, -1, true)
		if rng.randf() < 0.17:
			draw_circle(center, 1.3, Color("b1ba65"), true, -1, true)
	# Keep the northwest contact strip free of reeds and stones.
	for spot: Vector2 in [Vector2(460, 383), Vector2(650, 424), Vector2(788, 390), Vector2(721, 320)]:
		for i in range(-3, 4):
			var base := spot + Vector2(i * 3, 0)
			var top := base + Vector2(i * 2.5, -16 - 8 * cos(i * 1.3))
			draw_line(base, top, Color("294639"), 3, true)
			draw_line(base, top, Color("a9bf68"), 1, true)
		for i in 4:
			var stone := spot + Vector2(i * 6 - 12, sin(i * 2.0) * 3)
			draw_circle(stone, 4, Color("374c48"))
			draw_circle(stone - Vector2(0, 1), 3, Color("879477"))
