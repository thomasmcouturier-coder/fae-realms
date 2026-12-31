class_name GardenGround
extends RefCounted
## Fixed terrain for one clearing. All positions, including the pond, are in garden space.

const FLOWER_RADIUS := 12.0

var _bounds: Rect2
var _pond: PackedVector2Array


func _init(bounds: Rect2, pond: PackedVector2Array) -> void:
	if not bounds.is_finite() or not bounds.has_area() or pond.size() < 3:
		return
	for point in pond:
		if not point.is_finite():
			return
	if Geometry2D.triangulate_polygon(pond).is_empty():
		return
	_bounds = bounds
	_pond = pond.duplicate()


static func radius(kind: String) -> float:
	match kind:
		"red", "moonbell":
			return FLOWER_RADIUS
		"broadleaf":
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
