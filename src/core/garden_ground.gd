class_name GardenGround
extends RefCounted
## Fixed terrain for one clearing. All positions, including the pond, are in garden space.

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
			return 12.0
		"broadleaf":
			return 32.0
		_:
			return 0.0


func refusal(spot: Vector2, footprint: float) -> StringName:
	if _pond.is_empty() or footprint <= 0.0 or not is_finite(footprint):
		return &"invalid_ground"
	if not spot.is_finite() or not _bounds.grow(-footprint).has_point(spot):
		return &"outside_bounds"
	if Geometry2D.is_point_in_polygon(spot, _pond):
		return &"water"
	var start := _pond[-1]
	for end in _pond:
		var nearest := Geometry2D.get_closest_point_to_segment(spot, start, end)
		if spot.distance_squared_to(nearest) <= footprint * footprint:
			return &"water"
		start = end
	return &""
