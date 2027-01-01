class_name GardenGround
extends RefCounted
## Fixed terrain for one clearing. All positions, including the pond, are in garden space.

const FLOWER_RADIUS := 12.0

var _bounds: Rect2
var _pond: PackedVector2Array
var _pond_bounds: Rect2
var _conifers: PackedVector2Array
var _floor: PackedVector2Array


func _init(bounds: Rect2, pond: PackedVector2Array, conifers := PackedVector2Array(),
		woodland_floor := PackedVector2Array()) -> void:
	_floor = woodland_floor.duplicate()
	_conifers = conifers.duplicate()
	if not bounds.is_finite() or not bounds.has_area() or pond.size() < 3:
		return
	for point in pond:
		if not point.is_finite():
			return
	if Geometry2D.triangulate_polygon(pond).is_empty():
		return
	_bounds = bounds
	_pond = pond.duplicate()
	_pond_bounds = Rect2(pond[0], Vector2.ZERO)
	for point in pond:
		_pond_bounds = _pond_bounds.expand(point)


func conifers() -> PackedVector2Array:
	return _conifers.duplicate()


func has_needles(spot: Vector2) -> bool:
	for tree in _conifers:
		if CircuitGraph.root_can_link(self, spot, tree):
			return true
	return false


## Frontier shoots need a foothold inside the woodland edge. The bounds
## for deliberate planting and historic gardens remain unchanged.
func on_floor(spot: Vector2) -> bool:
	return _bounds.has_point(spot) and (_floor.is_empty() or Geometry2D.is_point_in_polygon(spot, _floor))


func bounds() -> Rect2:
	return _bounds


static func radius(kind: String) -> float:
	match kind:
		"red", "moonbell":
			return FLOWER_RADIUS
		"broadleaf", "pine":
			return 32.0
		_:
			return 0.0


func refusal(spot: Vector2, footprint: float) -> StringName:
	if _pond.is_empty() or footprint <= 0.0 or not is_finite(footprint):
		return &"invalid_ground"
	if not spot.is_finite() or not _bounds.grow(-footprint).has_point(spot):
		return &"outside_bounds"
	if spot.distance_squared_to(nearest_water(spot)) <= footprint * footprint:
		return &"water"
	return &""


## A point inside the polygon is already at distance zero from water.
func nearest_water(spot: Vector2) -> Vector2:
	if _pond.is_empty() or not spot.is_finite():
		return Vector2.INF
	if Geometry2D.is_point_in_polygon(spot, _pond):
		return spot
	var closest := _pond[-1]
	var start := closest
	for end in _pond:
		var nearest := Geometry2D.get_closest_point_to_segment(spot, start, end)
		if spot.distance_squared_to(nearest) < spot.distance_squared_to(closest):
			closest = nearest
		start = end
	return closest


## Continue the dry approach into the polygon. Reject thin spits or reflex
## corners where a pad would straddle land. Keep the dry reservation separate.
func shallow_anchor(spot: Vector2) -> Vector2:
	var shore := CircuitGraph.contact_at(self, spot)
	if not shore.is_finite():
		return Vector2.INF
	var inward := spot.direction_to(shore)
	for turn: float in [0.0, PI / 4, -PI / 4, PI / 2, -PI / 2]:
		var pad := shore + inward.rotated(turn) * 18.0
		if not _bounds.has_point(pad) or not Geometry2D.is_point_in_polygon(pad, _pond):
			continue
		var clear := true
		var start := _pond[-1]
		for end in _pond:
			if pad.distance_to(Geometry2D.get_closest_point_to_segment(pad, start, end)) < FLOWER_RADIUS:
				clear = false
				break
			start = end
		if clear:
			return pad
	return Vector2.INF


# Alternate landings when a trunk blocks the closest bank. Polygon order
# breaks ties. The navigator checks the entire approach with its dry disc.
func shore_landings(clearance: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var start := _pond[-1]
	for end in _pond:
		var count := ceili(start.distance_to(end) / clearance)
		var offset := start.direction_to(end).orthogonal() * clearance
		for i in count:
			var shore := start.lerp(end, float(i) / count)
			var landing := shore + offset
			if Geometry2D.is_point_in_polygon(landing, _pond):
				landing = shore - offset
			points.append(landing)
		start = end
	return points


## Sweep a disc along the entire segment. The inset rectangle is convex, so
## only the pond needs an edge-by-edge distance test between dry endpoints.
func clears_segment(a: Vector2, b: Vector2, footprint: float) -> bool:
	if _pond.is_empty() or not is_finite(footprint) or footprint <= 0.0:
		return false
	var inset := _bounds.grow(-footprint)
	if not a.is_finite() or not b.is_finite() or not inset.has_point(a) or not inset.has_point(b):
		return false
	if not _pond_bounds.intersects(Rect2(a, Vector2.ZERO).expand(b).grow(footprint), true):
		return true
	if a == b:
		return refusal(a, footprint).is_empty()
	if Geometry2D.is_point_in_polygon(a, _pond):
		return false
	var start := _pond[-1]
	for end in _pond:
		var points := Geometry2D.get_closest_points_between_segments(a, b, start, end)
		if points[0].distance_squared_to(points[1]) <= footprint * footprint:
			return false
		start = end
	return true


## Electrical endpoints are already on dry ground. Include the closing edge.
func crosses_water(a: Vector2, b: Vector2) -> bool:
	if _pond.is_empty():
		return false
	var start := _pond[-1]
	for end in _pond:
		if Geometry2D.segment_intersects_segment(a, b, start, end) != null:
			return true
		start = end
	return false
