class_name TraitVector
extends RefCounted
## Slow-changing provenance. Electrical charge belongs to the material carrying it.

var storm: float
var dew: float
var shadow: float
var bloom: float


func _init(storm_value: float, dew_value: float, shadow_value: float, bloom_value: float) -> void:
	storm = storm_value
	dew = dew_value
	shadow = shadow_value
	bloom = bloom_value


func copy() -> TraitVector:
	return TraitVector.new(storm, dew, shadow, bloom)


func to_array() -> Array[float]:
	return [storm, dew, shadow, bloom]


func is_valid() -> bool:
	for value in to_array():
		if not is_finite(value) or value < 0.0 or value > 1.0:
			return false
	return true


## Check JSON types before conversion. A malformed trait must never silently become zero.
static func from_array(values: Variant) -> TraitVector:
	if not values is Array or values.size() != 4:
		return null
	for value in values:
		if not (value is float or value is int):
			return null
	var traits := TraitVector.new(values[0], values[1], values[2], values[3])
	return traits if traits.is_valid() else null
