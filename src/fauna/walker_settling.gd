class_name WalkerSettling
extends RefCounted
## Stable band, row and column order. Variation breaks equal scores.

const REACH := 48
const FRINGE := 144
const SPACING := 6
const SEPARATION := 24
const BAND_COST := 5
const NEIGHBOUR_COST := 48
const OPEN_LIMIT := 3
const OPEN_RADIUS := 64.0
const ESTABLISHED := 8
const STEP_REACH := 112.0
const SPOKES := 12


static func choose(origin: Vector2, variation: int, ground: GardenGround,
		graph: CircuitGraph, charge: PackedFloat64Array, available: Callable, pull: Vector2,
		patches: Botany.GroundIndex, reserved: PackedVector2Array,
		reachable := Callable()) -> Vector2:
	if not reachable.is_valid():
		reachable = available
	var tied := PackedVector2Array()
	var best := -INF
	var inner := -1
	var canopy := pull.is_finite()
	var sheltered := false
	var local := patches.near(origin, FRINGE + 0.001)
	# A young bed fills locally. In established soil, alternate new centres
	# with peripheral growth, using a stable seed choice even after reload.
	if local.size() >= ESTABLISHED:
		var frontier := _extend(origin, variation, ground, graph, reachable, patches, reserved,
			local, hash([variation, origin]) % 2 == 0)
		if frontier.is_finite():
			return frontier
	var spread := not canopy and (local.size() + reserved.size() >= OPEN_LIMIT
		or patches.near(origin, FRINGE + OPEN_RADIUS).size() + reserved.size() >= OPEN_LIMIT)
	for radius in range(REACH, FRINGE + 1, SEPARATION):
		var band := float(radius - REACH) / SEPARATION
		var travel := BAND_COST * band
		var open := false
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
					# Keep the original shore and voltage ranking until every
					# available point in a band has at least three neighbours.
					var excess := 0
					if spread:
						var count := patches.near(spot, OPEN_RADIUS).size()
						for point in reserved:
							if spot.distance_squared_to(point) < OPEN_RADIUS * OPEN_RADIUS:
								count += 1
						excess = maxi(0, count - OPEN_LIMIT + 1)
					open = open or excess == 0
					score = graph.flower_potential_at(ground, spot, charge) - band - excess * 10
					if CircuitGraph.contact_at(ground, spot).is_finite():
						score += 3
				if score > best:
					tied.clear()
					best = score
				if score == best:
					tied.append(spot)
		if open:
			break
		inner = radius * radius
	if not tied.is_empty():
		return tied[variation % tied.size()]
	if local.is_empty():
		return Vector2.INF
	return _extend(origin, variation, ground, graph, reachable, patches, reserved, local, false)


## Traverse only existing dry beds. A walker may route around the pond
## to reach a connected edge. Its actual trip still sweeps every segment.
static func connected(origin: Vector2, ground: GardenGround, patches: Botany.GroundIndex,
		local: Array[Botany.Patch]) -> Array[Botany.Patch]:
	var bed: Array[Botany.Patch] = []
	var seen := {}
	for patch in local:
		if not Botany.is_pad(patch.kind) and not ground.crosses_water(origin, patch.position):
			bed.append(patch)
			seen[patch] = true
	var cursor := 0
	while cursor < bed.size():
		var anchor := bed[cursor].position
		cursor += 1
		for other in patches.near(anchor, STEP_REACH):
			if seen.has(other) or Botany.is_pad(other.kind) or ground.crosses_water(anchor, other.position):
				continue
			seen[other] = true
			bed.append(other)
	return bed


static func _extend(origin: Vector2, variation: int, ground: GardenGround, graph: CircuitGraph,
		available: Callable, patches: Botany.GroundIndex, reserved: PackedVector2Array,
		local: Array[Botany.Patch], enrich: bool) -> Vector2:
	var bed := connected(origin, ground, patches, local)
	var best := -INF
	var tied := PackedVector2Array()
	var bounds := ground.bounds()
	# Offset the spokes so the frontier doesn't repeat a regular lattice.
	var phase := float(variation % 97) * TAU / (97 * SPOKES)
	var radius := 42.0 if enrich else 88.0
	for anchor in bed:
		if enrich and not anchor.accent:
			continue
		for i in SPOKES:
			var offset := anchor.position - origin + Vector2.from_angle(phase + i * TAU / SPOKES) * radius
			var spot := origin + offset.snapped(Vector2.ONE * SPACING)
			var travel := origin.distance_to(spot)
			if travel <= REACH or not ground.on_floor(spot):
				continue
			var density := _density(spot, patches, reserved)
			# Reserve a full focal gap for pioneers. Enrichment remains on
			# the edge of one or two hosts, avoiding their thickest side.
			if (not enrich and density > 1) or (enrich and density > 6):
				continue
			var score := -float(density * 5) - floorf(travel / 56.0)
			if not bounds.grow(-70).has_point(spot):
				score -= 8.0
			if not enrich and graph.has_needles(ground, spot):
				score += 3.0
			if score < best or ground.crosses_water(anchor.position, spot) or not available.call(spot):
				continue
			if score > best:
				best = score
				tied.clear()
			tied.append(spot)
	return Vector2.INF if tied.is_empty() else tied[variation % tied.size()]


## If there is no room for another footprint, grow from a reachable root
## on this donor's grid. This is a new shoot of that root, not a new centre.
static func share_root(origin: Vector2, variation: int, patches: Botany.GroundIndex, reachable: Callable) -> Vector2:
	var local := patches.near(origin, FRINGE + 0.001)
	for i in local.size():
		var patch := local[(variation + i) % local.size()]
		var offset := patch.position - origin
		if Botany.is_pad(patch.kind) or offset.length() < SEPARATION:
			continue
		if offset.distance_to(offset.snapped(Vector2.ONE * SPACING)) > 0.001:
			continue
		if reachable.call(patch.position):
			return patch.position
	return Vector2.INF


static func _density(spot: Vector2, patches: Botany.GroundIndex, reserved: PackedVector2Array) -> int:
	var density := 0
	for patch in patches.near(spot, Botany.ACCENT_DISTANCE):
		density += 2 if patch.accent else 1
	for point in reserved:
		if spot.distance_squared_to(point) < Botany.ACCENT_DISTANCE * Botany.ACCENT_DISTANCE:
			density += 2
	return density
