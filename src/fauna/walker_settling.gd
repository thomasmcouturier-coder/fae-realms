class_name WalkerSettling
extends RefCounted
## Each band has a fixed row-major tie order. Only search farther when local soil is full.

const REACH := 48
const FRINGE := 144
const SPACING := 6
const SEPARATION := 24


static func choose(origin: Vector2, variation: int, ground: GardenGround,
		graph: CircuitGraph, charge: PackedFloat64Array, available: Callable, pull: Vector2) -> Vector2:
	var tied := PackedVector2Array()
	var inner := -1
	for radius in range(REACH, FRINGE + 1, SEPARATION):
		var best := -INF
		for y in range(-radius, radius + 1, SPACING):
			for x in range(-radius, radius + 1, SPACING):
				var square := x * x + y * y
				if square > radius * radius or square <= inner:
					continue
				var spot := origin + Vector2(x, y)
				if not available.call(spot):
					continue
				var score: float
				if pull.is_finite():
					# Prefer dry patches towards the nearest awakened trunk.
					score = -floorf(spot.distance_to(pull) / SPACING)
					if CircuitGraph.root_can_link(ground, spot, pull):
						score += 100
				else:
					score = graph.flower_potential_at(ground, spot, charge)
					if CircuitGraph.contact_at(ground, spot).is_finite():
						score += 3
				if score > best:
					tied.clear()
					best = score
				if score == best:
					tied.append(spot)
		if not tied.is_empty():
			return tied[variation % tied.size()]
		inner = radius * radius
	return Vector2.INF
