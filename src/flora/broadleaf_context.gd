class_name BroadleafContext
extends RefCounted
## Structural facts only. No scene, model, clock or random generator is retained.

const NEIGHBOUR_RADIUS := 140.0
const SHORE_RADIUS := 55.0
const FORK_GROWTH := 0.14


# Sample straight up the page as well as towards the nearest bank. At either
# end of the pond a nearby tree can have dry moss behind its entire crown.
static func canopy_probe(root_position: Vector2, nearest_water_point: Vector2) -> Vector2:
	return root_position + Vector2.UP * (root_position.distance_to(nearest_water_point) + 18.0)


static func posture(root_position: Vector2, planting_order: int, variation_seed: int,
		nearest_water_point: Vector2, canopy_clearance: float, roots_by_order: Dictionary[int, Vector2]) -> Dictionary:
	var phase := (variation_seed % 251) * 0.39
	var form := sin((variation_seed % 997) * 2.4)
	var neighbour := _neighbour(root_position, planting_order, roots_by_order)
	var scale_factor := 1.0
	var space := 0.0
	if neighbour >= 0:
		var gap := root_position - roots_by_order[neighbour]
		var weight := 1.0 - smoothstep(64.0, NEIGHBOUR_RADIUS, gap.length())
		var away := gap.normalized()
		# A vertical pair can still split its crowns to opposite sides.
		var direction := signf(away.y) * 0.65
		if absf(away.x) > 0.1:
			direction = signf(away.x) * (0.6 + 0.4 * absf(away.x))
		if neighbour < planting_order:
			scale_factor = lerpf(0.88, 0.72, weight)
			space = direction * (0.6 + 0.4 * weight)
		else:
			space = direction * 0.45 * weight

	var facing := root_position.direction_to(nearest_water_point)
	var distance := root_position.distance_to(nearest_water_point)
	var shore := 1.0 - smoothstep(38.0, SHORE_RADIUS, distance)
	var opening := 1.0 - smoothstep(6.0, 64.0, canopy_clearance)
	# Only reduce the height of the fork and leaves where they would obscure water.
	var low := opening * clampf((231.0 - distance / scale_factor) / 162.0, 0, 1)
	var bias := clampf(0.5 * form + 0.8 * space - 0.64 * facing.x * shore, -1, 1)
	var lean := (7 * sin(phase) + 26 * space - 19 * facing.x * shore) * (1.0 - 0.66 * low)
	var side := 1.0 if bias + low * cos(phase) > 0 else -1.0
	# At full compression the two clusters still vary in reach, weight and height.
	var angle := (variation_seed % 1009) * 2.05
	var balance := low * sin(angle)
	var lift := low * cos(angle)
	var flip_h := balance < 0 if low > 0.5 else cos(phase) < 0
	var branch := maxf(low, smoothstep(0.25, 0.9, form))
	var length := (51 + 5 * sin(phase)) * (1.0 - 0.59 * low)
	var vines := Vector2(length * (1 - 0.2 * bias) - 4, length * (1 + 0.2 * bias) + 4)
	var pose := {
		"scale_factor": scale_factor, "branch_lean": lean, "branch_bias": bias,
		"crown_offset": Vector2(lean + side * (25 * low - 7 * balance) + 5 * space + 2 * form,
			-112 + 77 * low + 2 * form - 3 * lift),
		"crown_size": Vector2(0.98 + 0.04 * form - 0.43 * low + 0.11 * balance,
			1.0 - 0.035 * form - 0.70 * low + 0.05 * lift),
		"bough_offset": Vector2(-side * (49 - 9 * low - 8 * lift), 8 + 7 * branch - 5 * low + 6 * balance),
		"bough_span": (0.56 - 0.17 * low - 0.09 * balance) * branch,
		"vine_lengths": vines, "flip_h": flip_h,
		"root_spread": 1.0 + 0.10 * form + 0.52 * shore,
		"root_skew": 5 * form, "water_opening": shore, "low": low,
		"anchor": nearest_water_point, "facing": facing, "phase": phase,
	}
	# No nested containers or references, so a shallow freeze is sufficient.
	pose.make_read_only()
	return pose


# Prefer the nearest earlier planting. A local elder makes room without shrinking.
# Planting order breaks distance ties independently of the input iteration order.
static func _neighbour(root: Vector2, order: int, positions: Dictionary[int, Vector2]) -> int:
	var best := -1
	var closest := INF
	for other in positions:
		if other == order:
			continue
		var distance := root.distance_squared_to(positions[other])
		if distance > NEIGHBOUR_RADIUS * NEIGHBOUR_RADIUS:
			continue
		if best >= 0:
			var different_age_groups := (other < order) != (best < order)
			if different_age_groups and other > order:
				continue
			if not different_age_groups and (distance > closest or (distance == closest and other > best)):
				continue
		best = other
		closest = distance
	return best


## Growth samples a cached mature pose. Match the shoot's height at the fork.
static func scale_at(pose: Dictionary, growth_progress: float, full_height: float) -> float:
	var initial := minf(pose.scale_factor, (30 + 90 * FORK_GROWTH) / full_height)
	if growth_progress < FORK_GROWTH:
		return lerpf(0.13, initial, growth_progress / FORK_GROWTH)
	return lerpf(initial, pose.scale_factor, inverse_lerp(FORK_GROWTH, 1.0, growth_progress))
