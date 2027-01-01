## The player is the Fairy node: the clearing's `fairy` export, read anew on every call,
## so that moving, replacing or freeing that node is noticed at once.
## Reach is the clearing's planting_reach; a spot exactly at that distance is still reached.
## Except is_valid(), the methods expect a valid Fairy, as direct access to it did.
class_name FairyFocus
extends PlayerFocus

var _clearing: LegacyGardenClearing


func _init(clearing: LegacyGardenClearing) -> void:
	_clearing = clearing


func is_valid() -> bool:
	return is_instance_valid(_clearing.fairy)


func position() -> Vector2:
	return _clearing.fairy.global_position


func reaches(spot: Vector2) -> bool:
	# The negation of the old refusal check `distance > reach`, kept literally.
	return not (position().distance_to(spot) > reach())


func reach() -> float:
	return _clearing.planting_reach


func excluded_bodies() -> Array[RID]:
	return [_clearing.fairy.get_rid()]


func is_collector(body: Node) -> bool:
	return body is Fairy


func save_point() -> Variant:
	return _clearing.fairy.global_position


func restore_save_point(point: Vector2) -> void:
	_clearing.fairy.global_position = point
