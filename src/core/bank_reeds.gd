extends Node2D
## Static detail above the water and below every plant. Follow the closed pond edge.

# Fraction around the rim from the west tip and height in pixels. Keep the
# northwest planting strip open. Low clumps leave breaks between taller reeds.
const SEDGES := [
	Vector2(0.022, 9), Vector2(0.217, 6), Vector2(0.367, 20), Vector2(0.45, 8),
	Vector2(0.539, 16), Vector2(0.625, 5), Vector2(0.694, 18), Vector2(0.936, 22)
]

var _shore := Curve2D.new()


func set_shore(vertices: PackedVector2Array) -> void:
	_shore.clear_points()
	for vertex in vertices:
		_shore.add_point(vertex)
	_shore.add_point(vertices[0])
	queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 319
	var length := _shore.get_baked_length()
	var distance := 6.0
	while distance < length:
		var edge := _shore.sample_baked(distance)
		var tangent := _shore.sample_baked(distance + 1) - _shore.sample_baked(distance - 1)
		var outward := tangent.normalized().orthogonal()
		_litter(edge + outward * rng.randf_range(2, 15), rng)
		if rng.randf() < 0.32:
			_tuft(edge + outward * 5, rng.randf_range(4, 8), rng)
		distance += rng.randf_range(15, 31)

	for clump: Vector2 in SEDGES:
		var p := _shore.sample_baked(clump.x * length)
		_tuft(p, clump.y, rng)
		if clump.y > 10:
			_tuft(p + Vector2(8, 2), clump.y * 0.54, rng)
		for i in rng.randi_range(2, 4):
			var at := p + Vector2((i - 1) * 6, rng.randf_range(-1, 2))
			_stone(at, rng.randf_range(3, 6.2), rng)


func _tuft(at: Vector2, height: float, rng: RandomNumberGenerator) -> void:
	var lean := rng.randf_range(-0.25, 0.25)
	for i in range(-3, 4):
		var h := height * rng.randf_range(0.74, 1.2)
		var foot := at + Vector2(i * h * 0.07, 0)
		var tip := foot + Vector2((i * 0.21 + lean) * h, -h * (1 - absf(i) * 0.15))
		var bend := foot.lerp(tip, 0.56) + Vector2(-i * h * 0.025, -h * 0.09)
		var blade := PackedVector2Array([foot, bend, tip])
		draw_polyline(blade, Color("283e31"), 2.4 if height > 12 else 1.6, true)
		var green := Color("89af58") if i % 2 else Color("c7cb78")
		draw_polyline(blade, green, 1.1 if height > 12 else 0.7, true)
		if height > 17 and i == -1:
			draw_line(tip, tip + Vector2(-1, -5), Color("473036"), 4.2, true)
			draw_line(tip, tip + Vector2(-1, -5), Color("c87647"), 2, true)


func _stone(at: Vector2, r: float, rng: RandomNumberGenerator) -> void:
	var rock := Color("586768").lerp(Color("aaa58b"), rng.randf())
	draw_set_transform(at, rng.randf_range(-0.25, 0.25), Vector2(1, rng.randf_range(0.58, 0.87)))
	var facet := PackedVector2Array([Vector2(-r, 0), Vector2(-0.65, -0.76) * r,
		Vector2(0.2, -0.95) * r, Vector2(0.87, -0.52) * r, Vector2(r, r * 0.27),
		Vector2(0.43, 0.75) * r, Vector2(-0.7, 0.67) * r, Vector2(-r, 0)])
	draw_circle(Vector2(0, 1.5), r + 0.65, Color("242b2f70"), true, -1, true)
	draw_colored_polygon(facet, rock)
	draw_colored_polygon(PackedVector2Array([facet[0], facet[3], facet[4], facet[5], facet[6]]),
		Color("1f2b4057"))
	draw_polyline(facet, Color("303736"), 1.2, true)
	if r > 5.0:
		draw_texture_rect_region(UndergrowthView.ATLAS, Rect2(-r * 1.8, -r * 2.4, r * 3.6, r * 3.6),
			UndergrowthView.region(UndergrowthView.STONE))
	elif r > 4.0:
		draw_circle(Vector2(-0.28, -0.54) * r, 2.1, Color("879a4d"), true, -1, true)
		draw_circle(Vector2(0.22, -0.64) * r, 1.6, Color("94a852"), true, -1, true)
	draw_line(facet[1], facet[2], Color("d8d68c"), 1.1, true)
	draw_set_transform(Vector2.ZERO)


func _litter(at: Vector2, rng: RandomNumberGenerator) -> void:
	var tip := at + Vector2(rng.randf_range(4, 8), rng.randf_range(-4, 4))
	var side := at.direction_to(tip).orthogonal() * 1.9
	var middle := at.lerp(tip, 0.46)
	var tint := Color("907042").lerp(Color("dda85e"), rng.randf())
	draw_line(at + Vector2.DOWN, tip + Vector2.DOWN, Color("40342b97"), 2.5, true)
	draw_colored_polygon(PackedVector2Array([at, middle + side, tip, middle - side]), tint)
	draw_line(at, middle, Color("815032"), 0.8, true)
