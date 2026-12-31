extends Node2D
## Static surround. The pond covers the inner half of each brush stroke.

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
	# Cool grass fades into the clearing at the limit of a flower's reach.
	var outer := GardenGround.FLOWER_RADIUS + CircuitGraph.SHORE_REACH
	var edge := PackedVector2Array()
	var normals := PackedVector2Array()
	for i in range(1, _shore.size()):
		var a := _shore[i - 1]
		var b := _shore[i]
		var count := ceili(a.distance_to(b) / 2.5)
		for j in count:
			var p := a.lerp(b, float(j) / count)
			edge.append(p)
			normals.append(a.direction_to(b).orthogonal())
			if j % 3 == 0:
				draw_circle(p, outer, Color("26493b06"), true, -1, true)
				draw_circle(p, outer * 0.68, Color("46825a0a"), true, -1, true)
	# Stamp round-ended strokes so acute corners never sprout long mitres.
	_rim(10, Color("3948309c"))
	_rim(6, Color("514336"))
	_rim(4, Color("80593e"))
	draw_polyline(_shore, Color("362e32"), 2.6, true)
	for i in edge.size():
		var p := edge[i]
		var out := normals[i]
		var peat := p + out * rng.randf_range(1, 5)
		draw_line(peat, peat + Vector2(rng.randf_range(1, 4), 0), Color("db986964"), 1, true)
		# Low, intermittent shelves of moss with occasional sunlight on their tips.
		var patch := 0.5 + 0.26 * sin(i * 0.18) + 0.24 * cos(i * 0.39)
		var depth := 5.0 + patch * 3.0 + rng.randf_range(-1.0, 1.0)
		_moss(p + out * depth, patch, rng)
		if rng.randf() < 0.35:
			var fleck := p + out * rng.randf_range(11, outer - 2)
			draw_line(fleck, fleck + Vector2(2.5 + 1.5 * cos(i), 0), Color("c3d58032"), 1.1, true)


func _rim(radius: float, color: Color) -> void:
	for i in range(1, _shore.size()):
		draw_line(_shore[i - 1], _shore[i], color, 2 * radius, true)
		draw_circle(_shore[i], radius, color, true, -1, true)


func _moss(at: Vector2, patch: float, rng: RandomNumberGenerator) -> void:
	var size := rng.randf_range(1.0, 2.2) + patch * 2.9
	var leaf := Color("445538").lerp(Color("91ad57"), patch * rng.randf_range(0.55, 1))
	draw_set_transform(at, 0, Vector2(1.55, 0.72))
	draw_circle(Vector2.DOWN * 1.4, size + 0.5, Color("2f3b31ad"), true, -1, true)
	draw_circle(Vector2.ZERO, size, leaf, true, -1, true)
	draw_circle(Vector2(-0.5, -1.2), size * 0.69, leaf.lightened(0.12), true, -1, true)
	if rng.randf() < patch * 0.58:
		draw_circle(Vector2(-1, -1.8), 0.9, Color("d6cc72"), true, -1, true)
	draw_set_transform(Vector2.ZERO)
