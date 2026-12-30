## Where "the player" is in the clearing, and what that position allows.
## Contract: position() is the player's global position; reaches(spot) is true when a
## hands-on action at spot is allowed (exactly: not farther than reach()); reach() is that
## distance; excluded_bodies() lists physics bodies that placement queries may ignore;
## is_collector(body) is true for a body that collects a pickup by touching it;
## is_valid() is false while there is nothing to read; save_point() is the position to
## save (null when there is none) and restore_save_point(point) puts it back.
## The clearing owns one implementation as `focus`; nothing else reads the player directly.
## This base class is abstract: every method reports an error and returns a neutral value.
class_name PlayerFocus
extends RefCounted


func is_valid() -> bool:
	push_error("PlayerFocus.is_valid() is abstract.")
	return false


func position() -> Vector2:
	push_error("PlayerFocus.position() is abstract.")
	return Vector2.ZERO


func reaches(_spot: Vector2) -> bool:
	push_error("PlayerFocus.reaches() is abstract.")
	return false


func reach() -> float:
	push_error("PlayerFocus.reach() is abstract.")
	return 0.0


func excluded_bodies() -> Array[RID]:
	push_error("PlayerFocus.excluded_bodies() is abstract.")
	return []


func is_collector(_body: Node) -> bool:
	push_error("PlayerFocus.is_collector() is abstract.")
	return false


func save_point() -> Variant:
	push_error("PlayerFocus.save_point() is abstract.")
	return null


func restore_save_point(_point: Vector2) -> void:
	push_error("PlayerFocus.restore_save_point() is abstract.")
