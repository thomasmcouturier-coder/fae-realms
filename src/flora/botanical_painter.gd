class_name BotanicalPainter
extends RefCounted
## A short-lived brush for a retained CanvasItem drawing, shared with Book.
const Stem := BotanicalBlueprint.Stem
const Foliage := BotanicalBlueprint.Foliage
const Crown := BotanicalBlueprint.Crown
const Detail := BotanicalBlueprint.Detail
# Leave the transparent margin outside the old 30 px illustration box.
const STUDY := Rect2(-17, -31, 34, 34)
const INK := Color("3b3532")
const LIGHT := Color("fff5ce")
var pen: CanvasItem
var b: BotanicalBlueprint


func _init(canvas: CanvasItem, blueprint: BotanicalBlueprint) -> void:
	pen = canvas
	b = blueprint


func paint() -> void:
	if b.sprite != null:
		pen.draw_texture_rect(b.sprite, STUDY, false)
		return
	_oval(Vector2.ZERO, Vector2(b.spread * 0.85, 1.9), Color("23362d65"), false)
	var tips := _stems()
	_foliage()
	for tip in tips:
		_crown(tip)


func _stroke(points: PackedVector2Array, color: Color, width: float) -> void:
	pen.draw_polyline(points, INK, width + 1.4, true)
	pen.draw_polyline(points, color, width, true)


func _shape(points: PackedVector2Array, color: Color, edge := 0.85) -> void:
	pen.draw_colored_polygon(points, color)
	if edge > 0:
		points.append(points[0])
		pen.draw_polyline(points, INK, edge, true)


func _oval(at: Vector2, radius: Vector2, color: Color, border := true) -> void:
	var points := PackedVector2Array()
	for i in 12:
		points.append(at + Vector2.from_angle(TAU * i / 12) * radius)
	_shape(points, color, 0.82 if border else 0.0)


func _dot(at: Vector2, r: float, color: Color) -> void:
	pen.draw_circle(at, r + 0.55, INK, true, -1, true)
	pen.draw_circle(at, r, color, true, -1, true)
	pen.draw_circle(at - Vector2.ONE * r * 0.32, r * 0.36, color.lerp(LIGHT, 0.58), true, -1, true)


func _blade(at: Vector2, tip: Vector2, width: float, color: Color, ribs := false) -> void:
	var side := at.direction_to(tip).orthogonal() * width
	var mid := at.lerp(tip, 0.55)
	var points := PackedVector2Array([at, at.lerp(mid, 0.56) + side * 0.78, mid + side,
		mid.lerp(tip, 0.6) + side * 0.6, tip, mid.lerp(tip, 0.6) - side * 0.72,
		mid - side, at.lerp(mid, 0.52) - side * 0.7])
	_shape(points, color)
	var highlight := color.lerp(LIGHT, 0.52)
	pen.draw_line(at, at.lerp(tip, 0.9), highlight, 0.72, true)
	if ribs:
		for sign_x in [-1, 1]:
			pen.draw_polyline([at, mid + side * 0.62 * sign_x, tip], highlight, 0.55, true)


func _stems() -> PackedVector2Array:
	var tips := PackedVector2Array()
	if b.stem == Stem.NONE:
		if b.crown == Crown.CAP_CLUSTER:
			tips.append(Vector2(1, -b.height * 0.6))
		return tips
	if b.stem == Stem.ARCHING_STEM:
		var arch := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			arch.append(Vector2.ZERO.bezier_interpolate(Vector2(-9, -b.height),
				Vector2(4, -b.height * 1.22), Vector2(10, -b.height * 0.67), t))
		_stroke(arch, b.leaf, 1.15)
		for i in b.count:
			tips.append(arch[12 - i * 2 - floori(i / 2.0)])
		return tips
	for i in b.count:
		var side := 0.0 if b.count == 1 else (2.0 * i / (b.count - 1) - 1)
		var top := Vector2(side * b.spread * 0.72, -b.height * (1.0 - 0.25 * absf(side)) + (i % 2))
		var foot := Vector2(side * 3.5, 0)
		var path := PackedVector2Array([foot, foot.lerp(top, 0.54) + Vector2(-1, 0), top])
		if b.stem == Stem.NODDING_STEM:
			var bend := -1 if side < 0 else 1
			top += Vector2(3 * bend, 2)
			path.append(top)
		_stroke(path, b.leaf, 2.6 if b.foliage == Foliage.NONE else 1.2)
		tips.append(top)
	return tips


func _foliage() -> void:
	if b.foliage == Foliage.CUSHION:
		_cushion()
		return
	var free := b.stem == Stem.NONE
	var height := b.height if free else minf(b.height * 0.56, 10.5)
	var count := b.count if free else 5
	for i in count:
		var x := 2.0 * i / (count - 1) - 1
		var tip := Vector2(x * b.spread, -height * (1.0 - 0.57 * absf(x)) + (i % 2))
		var green := b.leaf.lerp(LIGHT, 0.095 * (i % 3))
		match b.foliage:
			Foliage.NONE:
				return
			Foliage.GRASS_TUFT:
				_blade(Vector2(2 * x, 0), tip, 1.1, green)
			Foliage.ROSETTE:
				if b.detail == Detail.RUFFLED:
					_ruffle(tip * 0.76, green)
				else:
					_blade(Vector2.ZERO, tip, 3.6 if free else 2.1, green, free)
			Foliage.TRIFOIL:
				var center := tip * 0.7
				_stroke([Vector2.ZERO, center], green, 0.75)
				for j in 3:
					_oval(center + Vector2.from_angle(j * TAU / 3 + i) * 2.3, Vector2(2.6, 2), green)
				_dot(center, 0.65, b.petal)
			Foliage.ROUND_PAD:
				var at := tip * 0.64
				_oval(at, Vector2(4.7, 3.2), green)
				pen.draw_line(at, at + Vector2(-3, -2), green.lerp(LIGHT, 0.64), 1, true)
			Foliage.HEART_MARBLED:
				var at := tip * 0.72
				_shape([at + Vector2(-4, 0), at + Vector2(-2.5, -3), at,
					at + Vector2(2.5, -3), at + Vector2(4, 0), at + Vector2(0, 5)], green)
				pen.draw_polyline([at + Vector2(-2, 0), at + Vector2(0, 2),
					at + Vector2(2, 0)], Color("bed0b9"), 1.2, true)
			Foliage.COILED_FIDDLEHEAD:
				var coil := PackedVector2Array([Vector2(2 * x, 0), tip + Vector2(-3, 3)])
				for j in 18:
					coil.append(tip + Vector2.from_angle(PI + j * 0.43) * (3.3 - j * 0.16))
				_stroke(coil, green, 1.55)
			Foliage.FRACTAL_FERN:
				_frond(tip, green)
			Foliage.CLUBMOSS:
				_branch(Vector2(2 * x, 0), tip, green, 2)


func _cushion() -> void:
	var lift := b.height * 0.38
	_oval(Vector2(0, -lift), Vector2(b.spread, lift), b.leaf.darkened(0.25))
	for j in b.count:
		var angle := j * 2.4
		var at := Vector2(cos(angle) * b.spread * 0.6, -lift * (1.25 + 0.54 * sin(angle)))
		var tuft := b.leaf.lerp(LIGHT, 0.07 * (j % 4))
		_oval(at, Vector2(3.85, 2.4), tuft, false)
		if b.detail == Detail.SPORING and j % 2 == 1:
			var end := at + Vector2(sin(angle) * 2, -5)
			pen.draw_line(at, end, INK, 0.9, true)
			_dot(end, 0.78, b.petal)
		elif b.detail == Detail.WOOLLY:
			_oval(at + Vector2.UP, Vector2(2.5, 1.8), tuft.lerp(b.petal, j / 5.0), false)
		elif b.detail == Detail.VEINED:
			pen.draw_polyline([at - Vector2(3, 0), at + Vector2.UP, at + Vector2(2, 1)],
				b.petal, 0.85, true)
		pen.draw_circle(at - Vector2(1, 1.2), 0.74, tuft.lerp(LIGHT, 0.53), true, -1, true)


func _branch(start: Vector2, end: Vector2, leaf: Color, depth: int) -> void:
	var fork := start.lerp(end, 0.52)
	_stroke([start, fork], leaf, 1.1)
	if depth > 0:
		for side in [-1, 1]:
			_branch(fork, fork + (end - fork).rotated(side * 0.51), leaf.lerp(b.petal, 0.4), depth - 1)


func _ruffle(at: Vector2, leaf: Color) -> void:
	var lobes := PackedVector2Array()
	for j in 14:
		lobes.append(at + Vector2.from_angle(j * TAU / 14) * (3.2 + (j % 2) * 1.1))
	_shape(lobes, leaf)
	pen.draw_line(at, at + Vector2(1, -3), b.petal, 0.8, true)


func _frond(tip: Vector2, green: Color) -> void:
	var curve := PackedVector2Array([Vector2.ZERO])
	for j in range(1, 9):
		var t := j / 8.0
		curve.append(Vector2(tip.x * t, tip.y * t - 2.4 * sin(t * PI)))
	_stroke(curve, green, 0.9)
	for j in range(2, 8):
		var axis := curve[j].direction_to(curve[j + 1])
		var length := 3.6 - 0.25 * j
		for side in [-1, 1]:
			var end := curve[j] + axis.rotated(side * 0.98) * length
			if b.detail == Detail.FAN:
				_oval(end, Vector2(1.65, 1.28), green.lerp(b.petal, 0.52))
			else:
				var color := b.petal.lerp(green, j / 11.0)
				pen.draw_line(curve[j], end, INK, 2.0, true)
				pen.draw_line(curve[j], end, color, 1.15, true)
				if b.detail == Detail.PINNATE:
					for s in [-1, 1]:
						var fork := curve[j].lerp(end, 0.54)
						pen.draw_line(fork, end + axis * s * 0.9, color, 0.72, true)
	_dot(tip, 1.0, b.petal)


func _crown(tip: Vector2) -> void:
	match b.crown:
		Crown.SPIKE, Crown.PLUME:
			if b.detail == Detail.REED:
				_blade(tip + Vector2.DOWN * 7, tip + Vector2.UP * 2, 1.7, b.petal)
				return
			for j in 7:
				var width := (2.7 if b.crown == Crown.PLUME else 1.5) * (1.0 - j * 0.115)
				var base := tip + Vector2(0, 7.5 - j * 1.4)
				for side in [-1, 1]:
					var point := base + Vector2(side * width, -1.7 + side * 0.44)
					pen.draw_line(base, point, INK, 2.1, true)
					pen.draw_line(base, point, b.petal.lerp(LIGHT, j * 0.05), 1.25, true)
					if b.crown == Crown.PLUME:
						pen.draw_circle(point, 1.1, b.petal.lerp(LIGHT, 0.24), true, -1, true)
		Crown.NODDING_CUP:
			if b.foliage == Foliage.HEART_MARBLED:
				for side in [-1, 0, 1]:
					_blade(tip + Vector2.DOWN * 2, tip + Vector2(side * 3, -6 + abs(side)), 1.65, b.petal)
			elif b.foliage == Foliage.NONE:
				_oval(tip + Vector2.DOWN, Vector2(2.5, 3.6), b.petal)
				_oval(tip + Vector2.DOWN * 3, Vector2(1.8, 1), b.leaf.darkened(0.25))
			else:
				_oval(tip + Vector2(-2, 1), Vector2(4, 4.4), b.petal.darkened(0.18))
				_oval(tip + Vector2(1, -1.2), Vector2(4.5, 3.5), b.petal.lightened(0.28))
				_oval(tip + Vector2(2, 2), Vector2(4.8, 4.5), b.petal)
				_dot(tip + Vector2(3, 4), 1.7, Color("512943"))
		Crown.FLAT_UMBEL:
			var spread := 1.0 if b.height < 12 else 1.9
			for i in range(-2, 3):
				var at := tip + Vector2(i * spread, abs(i) - 2)
				_dot(at, spread, b.petal.lerp(LIGHT, 0.16 * abs(i)))
		Crown.ARCHING_BELLS:
			var at := tip + Vector2.DOWN * 3
			_oval(at, Vector2(2.3, 2.8), b.petal)
			pen.draw_line(at + Vector2(-1, -1), at + Vector2(-1, 2), LIGHT, 0.75, true)
			_shape([at + Vector2(-2, 0), at + Vector2(-3, 3), at + Vector2(3, 3),
				at + Vector2(2, 0)], b.petal, 0.0)
			pen.draw_line(at + Vector2(-3, 3), at + Vector2(3, 3), INK, 0.85, true)
		Crown.STAR_BLOOM:
			if b.count == 1:
				for j in 6:
					var axis := Vector2.from_angle(j * TAU / 6 + 0.23)
					_blade(tip, tip + axis * 7.4, 2.5, b.petal)
			else:
				for j in 5:
					var axis := Vector2.from_angle(j * TAU / 5)
					_dot(tip + axis * 2.6, 1.65, b.petal)
			_dot(tip, 1.3, Color("edba54"))
		Crown.PUFF:
			_dot(tip, 3.5, b.petal)
			for j in 6:
				pen.draw_circle(tip + Vector2.from_angle(j * TAU / 6) * 2.1, 1.45, LIGHT)
		Crown.CAP_CLUSTER:
			if b.stem == Stem.NONE:
				for offset: Vector2 in [Vector2(-3, -1), Vector2(1, -2), Vector2(3, 1)]:
					_dot(tip + offset, 2, b.petal)
			else:
				_oval(tip, Vector2(5, 3.7), b.petal)
				for dx in [-2, 1, 3]:
					pen.draw_circle(tip + Vector2(dx, -1.5 + dx % 2), 0.95, LIGHT, true, -1, true)
