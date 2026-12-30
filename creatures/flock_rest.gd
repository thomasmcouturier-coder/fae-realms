extends RefCounted

const FLOCK_AWAKE: float = 50.0
const FLOCK_REST: float = 90.0

var creatures: Node2D
var clock: float = 0.0
var roost: SanctuaryTree
var _halo: Sprite2D


func _init(owner: Node2D) -> void:
	creatures = owner


func advance(delta: float) -> void:
	clock = fposmod(clock + delta, FLOCK_AWAKE + FLOCK_REST)
	if clock < FLOCK_AWAKE:
		roost = null
	elif not is_instance_valid(roost) or roost.is_queued_for_deletion() or roost.lake_framed():
		roost = _choose_roost()


func settle(moth: Node2D, index: int, delta: float) -> bool:
	if roost == null or moth.carrying or moth.errand != null or moth.pause > 0.0:
		return false
	moth.perch = Vector2.INF
	var row := index / 5
	var slot := roost.global_position + Vector2((index % 5 - 2) * 14.0 + row * 7.0, -30.0 + row * 10.0 + (index % 2) * 5.0)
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
	var nearest_grove: SanctuaryTree = null
	var trees := _mature_trees()
	for tree in trees:
		if tree.lake_framed():
			continue
		if nearest == null or tree.global_position.distance_squared_to(middle) < nearest.global_position.distance_squared_to(middle):
			nearest = tree
		if _in_grove(tree, trees) and (nearest_grove == null or tree.global_position.distance_squared_to(middle) < nearest_grove.global_position.distance_squared_to(middle)):
			nearest_grove = tree
	return nearest_grove if nearest_grove != null else nearest


func _mature_trees() -> Array[SanctuaryTree]:
	var trees: Array[SanctuaryTree] = []
	for node in creatures.get_tree().get_nodes_in_group("garden_trees"):
		if node is SanctuaryTree and node.is_mature and not node.is_queued_for_deletion() and creatures.clearing.is_ancestor_of(node):
			trees.append(node)
	return trees


func _in_grove(tree: SanctuaryTree, trees: Array[SanctuaryTree]) -> bool:
	for other in trees:
		if other != tree and tree.global_position.distance_to(other.global_position) <= tree.shade_radius:
			return true
	return false


func update_glow() -> void:
	var settled: Array = creatures.moths.filter(func(moth: Node2D) -> bool: return is_instance_valid(moth) and not moth.is_queued_for_deletion() and moth.resting)
	if not is_instance_valid(roost) or roost.is_queued_for_deletion() or roost.lake_framed() or settled.size() < 2 or not _in_grove(roost, _mature_trees()):
		if is_instance_valid(_halo):
			_halo.hide()
		return
	if not is_instance_valid(_halo):
		_halo = Sprite2D.new()
		_halo.texture = LightWeb.make_mote_texture()
		_halo.scale = Vector2(3.2, 1.8)
		_halo.modulate = Color(1.0, 0.85, 0.5, 0.18)
		_halo.z_index = -1
		creatures.add_child(_halo)
	var middle := Vector2.ZERO
	for moth: Node2D in settled:
		middle += moth.global_position / settled.size()
	_halo.global_position = middle
	_halo.show()
