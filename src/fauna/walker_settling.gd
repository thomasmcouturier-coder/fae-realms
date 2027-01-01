class_name WalkerSettling
extends RefCounted
## Stable band, row and column order. Variation breaks equal scores.

const REACH := 48
const FRINGE := 144
const SPACING := 6
const SEPARATION := 24
const BAND_COST := 5
const NEIGHBOUR_COST := 48


static func choose(origin: Vector2, variation: int, ground: GardenGround,
		graph: CircuitGraph, charge: PackedFloat64Array, available: Callable, pull: Vector2,
		patches: Botany.GroundIndex, reserved: PackedVector2Array) -> Vector2:
	var tied := PackedVector2Array()
	var best := -INF
	var inner := -1
	var canopy := pull.is_finite()
	var sheltered := false
	for radius in range(REACH, FRINGE + 1, SEPARATION):
		var travel := float(BAND_COST) * (radius - REACH) / SEPARATION
		# A band can gain at most four grid steps towards the trunk. Stop
		# once even its nearest possible uncrowded point cannot compete.
		if sheltered and best > -travel - floorf(maxf(0, origin.distance_to(pull) - radius) / SPACING):
			break
		for y in range(-radius, radius + 1, SPACING):
			for x in range(-radius, radius + 1, SPACING):
				var square := x * x + y * y
				if square > radius * radius or square <= inner:
					continue
				var spot := origin + Vector2(x, y)
				var score: float
				if canopy:
					score = -travel - floorf(spot.distance_to(pull) / SPACING)
					if sheltered and score < best:
						continue
					score -= _density(spot, patches, reserved) * NEIGHBOUR_COST
					if (sheltered and score < best) or not available.call(spot):
						continue
					# Keep a fallback only until the first reachable sheltered spot.
					if CircuitGraph.root_can_link(ground, spot, pull):
						if not sheltered:
							best = -INF
							sheltered = true
					elif sheltered:
						continue
					if not CircuitGraph.contact_at(ground, spot).is_finite():
						score -= 0.5  # Shore breaks otherwise equal costs.
				else:
					if not available.call(spot):
						continue
					score = graph.flower_potential_at(ground, spot, charge)
					if CircuitGraph.contact_at(ground, spot).is_finite():
						score += 3
				if score > best:
					tied.clear()
					best = score
				if score == best:
					tied.append(spot)
		if not canopy and not tied.is_empty():
			break
		inner = radius * radius
	return Vector2.INF if tied.is_empty() else tied[variation % tied.size()]


static func _density(spot: Vector2, patches: Botany.GroundIndex, reserved: PackedVector2Array) -> int:
	var density := 0
	for patch in patches.near(spot, Botany.ACCENT_DISTANCE):
		density += 2 if patch.accent else 1
	for point in reserved:
		if spot.distance_squared_to(point) < Botany.ACCENT_DISTANCE * Botany.ACCENT_DISTANCE:
			density += 2
	return density
