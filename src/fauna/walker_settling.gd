class_name WalkerSettling
extends RefCounted
## Rank local soil against one stationary frame. Core checks the footprint,
## including roots already proposed for earlier seeds in the same step.

const REACH := 48
const SPACING := 6


static func choose(origin: Vector2, variation: int, ground: GardenGround,
		graph: CircuitGraph, charge: PackedFloat64Array, available: Callable) -> Vector2:
	var best := -INF
	var touches_shore := false
	var tied := PackedVector2Array()
	# Integer offsets keep the boundary exact and tie order independent of
	# trigonometric rounding, iteration over owners and the global RNG.
	for y in range(-REACH, REACH + 1, SPACING):
		for x in range(-REACH, REACH + 1, SPACING):
			if x * x + y * y > REACH * REACH:
				continue
			var spot := origin + Vector2(x, y)
			if not available.call(spot):
				continue
			var potential := graph.flower_potential_at(ground, spot, charge)
			if potential < best:
				continue
			var shore := CircuitGraph.contact_at(ground, spot).is_finite()
			if potential == best and touches_shore and not shore:
				continue
			if potential > best or shore != touches_shore:
				best = potential
				touches_shore = shore
				tied.clear()
			tied.append(spot)
	return Vector2.INF if tied.is_empty() else tied[variation % tied.size()]
