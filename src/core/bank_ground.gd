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
