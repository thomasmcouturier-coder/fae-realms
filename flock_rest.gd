extends RefCounted

const Cocoon := preload("res://cocoon.gd")
const FLOCK_AWAKE: float = 50.0
const FLOCK_REST: float = 25.0

var creatures: Node2D
var clock: float = 0.0
var roost: SanctuaryTree


func _init(owner: Node2D) -> void:
	creatures = owner


func advance(delta: float) -> void:
	clock = fposmod(clock + delta, FLOCK_AWAKE + FLOCK_REST)
	if clock < FLOCK_AWAKE:
		roost = null
	elif not is_instance_valid(roost) or roost.is_queued_for_deletion():
		roost = _choose_roost()


func settle(moth: Node2D, index: int, delta: float) -> bool:
	if roost == null or moth.carrying or moth.errand != null or moth.pause > 0.0:
		return false
	moth.perch = Vector2.INF
	var row := index / 5
	var slot := roost.global_position + Cocoon.crown(roost) + Vector2((index % 5 - 2) * 14.0 + row * 7.0, -6.0 + row * 10.0 + (index % 2) * 5.0)
	moth.global_position = moth.global_position.move_toward(slot, creatures.FLY_SPEED * 0.6 * delta)
	moth.resting = moth.global_position.distance_to(slot) <= 1.0
	return true


func _choose_roost() -> SanctuaryTree:
	if creatures.moths.is_empty():
		return null
	var middle := Vector2.ZERO
	for moth in creatures.moths:
		middle += moth.global_position / creatures.moths.size()
	var nearest: SanctuaryTree = null
	for node in creatures.get_tree().get_nodes_in_group("garden_trees"):
		if not node is SanctuaryTree or not node.is_mature or node.is_queued_for_deletion() or not creatures.clearing.is_ancestor_of(node) or node.lake_framed():
			continue
		if nearest == null or node.global_position.distance_squared_to(middle) < nearest.global_position.distance_squared_to(middle):
			nearest = node
	return nearest
