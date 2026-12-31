extends Node2D
## Static reeds and stones sit above the water and below the garden's plants.


func _draw() -> void:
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
