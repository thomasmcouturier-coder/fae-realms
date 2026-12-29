extends RefCounted
## Draws a wing with a Clifford attractor, a small chaotic system: the same four
## starting numbers always give the same wing, and slightly different numbers give
## a visibly different one.

const SIZE: int = 32
const STEPS: int = 3600


## Only things the player shaped go in, so the same circle gives the same wings.
static func numbers(flower_type: int, links: Array, seeds: int, gift: int) -> Array:
	var light := Vector2.ZERO
	var reach := 0.0
	for link: Vector2 in links:
		var offset := link.snapped(Vector2(8, 8))
		light += offset.normalized()
		reach += offset.length() / 240.0
	return [
		-1.5 + 0.4 * sin(light.angle() + gift * 2.1),
		1.6 + 0.3 * cos(links.size() * 1.9 + reach * 3.0),
		-1.0 + 0.7 * sin(flower_type * 2.1 + gift * 1.3),
		0.7 + 0.6 * sin(seeds * 1.7 + light.length() * 2.0 + gift),
	]


static func color(wings: Array) -> Color:
	# Dew leans every wing towards the colours of dusk.
	return Color.from_hsv(fposmod(0.72 + 0.22 * sin(wings[0] * 5.0 + wings[2] * 3.0 + wings[3] * 2.0), 1.0), 0.45, 1.0)


static func texture(wings: Array) -> ImageTexture:
	var image: Image
	var a: float = wings[0]
	# Some numbers settle into a handful of dots, so nudge those until a wing appears.
	for attempt in range(6):
		image = _plot(a + attempt * 0.41, wings[1], wings[2], wings[3], color(wings))
		if _painted(image) >= 90:
			break
	return ImageTexture.create_from_image(_with_membrane(image, color(wings)))


## The dots of a wing as points between -1 and 1, for anything that inherits its shape.
static func points(wings: Array, count: int) -> PackedVector2Array:
	var found := PackedVector2Array()
	for attempt in range(6):
		var a: float = wings[0] + attempt * 0.41
		var b: float = wings[1]
		var c: float = wings[2]
		var d: float = wings[3]
		var point := Vector2(0.1, 0.1)
		var cells := {}
		found = PackedVector2Array()
		for step in range(count + 20):
			point = Vector2(sin(a * point.y) + c * cos(a * point.x), sin(b * point.x) + d * cos(b * point.y))
			if step >= 20:
				var spot := point / Vector2(1.0 + absf(c), 1.0 + absf(d))
				found.append(spot)
				cells[Vector2i(spot * 16.0)] = true
		if cells.size() >= mini(60, count / 4):
			break
	return found


## A thin skin spans the dots, so even a sparse pattern reads as a wing.
static func _with_membrane(image: Image, tint: Color) -> Image:
	for x in range(SIZE):
		var painted := range(SIZE).filter(func(y: int) -> bool: return image.get_pixel(x, y).a > 0.0)
		if painted.is_empty():
			continue
		for y in range(painted[0], painted[-1]):
			if image.get_pixel(x, y).a == 0.0:
				image.set_pixel(x, y, Color(tint, 0.3))
	return image


static func _plot(a: float, b: float, c: float, d: float, tint: Color) -> Image:
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var reach := Vector2(1.0 + absf(c), 1.0 + absf(d))
	var point := Vector2(0.1, 0.1)
	for step in range(STEPS):
		point = Vector2(sin(a * point.y) + c * cos(a * point.x), sin(b * point.x) + d * cos(b * point.y))
		if step < 20:
			continue
		var pixel := Vector2i(((point / reach) * 0.5 + Vector2(0.5, 0.5)) * (SIZE - 1))
		pixel = pixel.clamp(Vector2i.ZERO, Vector2i(SIZE - 1, SIZE - 1))
		# A faint membrane joins the dots into a wing.
		var alpha := maxf(image.get_pixelv(pixel).a, 0.3)
		image.set_pixelv(pixel, Color(tint.lerp(Color.WHITE, alpha - 0.3), minf(alpha + 0.16, 1.0)))
	return image


static func _painted(image: Image) -> int:
	var count := 0
	for x in range(SIZE):
		for y in range(SIZE):
			if image.get_pixel(x, y).a > 0.0:
				count += 1
	return count
