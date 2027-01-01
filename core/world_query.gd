## The single place that answers facts about the clearing's world.
## Contract:
## - is_water(spot) and crosses_water(a, b) are the only water geometry. Water is the
##   pond's collision shapes; without a pond (not yet assigned, or detached) nothing is water.
## - is_clear(spot, radius, block_player) is the physics check for free ground: no body on
##   layer 1 and no water area on layer 2 overlaps a circle at spot. Unless block_player,
##   the clearing's player bodies are ignored. Spacing from planted things is the caller's check.
## - shade_trees() are the mature trees (group "shade_trees") of the whole SceneTree;
##   shading_trees(spot) and is_shaded(spot) are those whose shade_radius reaches spot.
## - tree_reaches(tree, spot) is how far a tree's charge and roots reach: within its
##   shade_radius and with no water between its roots and spot.
## - awake_trees() are this clearing's awake trees that are not being deleted;
##   awake_trees_anywhere() is the unfiltered group "awake_trees" of the whole SceneTree,
##   kept for callers that have always read it that way.
## - groves() is the clearing's TreeGroves; pond_influence() forwards to the light web.
## The clearing owns one query as `query`. WorldQuery.of(node) finds it for a direct child of
## a clearing; any other node gets a detached query (no water, no groves, no pond influence),
## which is what leaf nodes outside a clearing, as in tests, have always seen.
class_name WorldQuery
extends RefCounted

## The water; assigned by the clearing when it wires its parts together.
var pond: Area2D
var _anchor: Node2D
var _clearing: LegacyGardenClearing


func _init(anchor: Node2D) -> void:
	_anchor = anchor
	_clearing = anchor as LegacyGardenClearing


static func of(node: Node2D) -> WorldQuery:
	var clearing := node.get_parent() as LegacyGardenClearing
	return clearing.query if clearing != null else WorldQuery.new(node)


func is_water(spot: Vector2) -> bool:
	return crosses_water(spot - Vector2(2, 0), spot + Vector2(2, 0))


func crosses_water(from: Vector2, to: Vector2) -> bool:
	if not is_instance_valid(pond):
		return false
	var segment := SegmentShape2D.new()
	segment.a = from
	segment.b = to
	for owner_id in pond.get_shape_owners():
		if pond.is_shape_owner_disabled(owner_id):
			continue
		var water_transform := pond.global_transform * pond.shape_owner_get_transform(owner_id)
		for index in range(pond.shape_owner_get_shape_count(owner_id)):
			if segment.collide(Transform2D.IDENTITY, pond.shape_owner_get_shape(owner_id, index), water_transform):
				return true
	return false


func is_clear(spot: Vector2, radius: float, block_player: bool) -> bool:
	var circle := CircleShape2D.new()
	circle.radius = radius

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, spot)
	if not block_player and _clearing != null:
		query.exclude = _clearing.focus.excluded_bodies()

	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var space := _anchor.get_world_2d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return false

	# Layer 2: water areas.
	query.collision_mask = 2
	query.collide_with_bodies = false
	query.collide_with_areas = true
	return space.intersect_shape(query, 1).is_empty()


func shade_trees() -> Array[SanctuaryTree]:
	var trees: Array[SanctuaryTree] = []
	for node in _anchor.get_tree().get_nodes_in_group("shade_trees"):
		if node is SanctuaryTree:
			trees.append(node)
	return trees


func shading_trees(spot: Vector2) -> Array[SanctuaryTree]:
	var trees: Array[SanctuaryTree] = []
	for tree in shade_trees():
		if _shades(tree, spot):
			trees.append(tree)
	return trees


func is_shaded(spot: Vector2) -> bool:
	for node in _anchor.get_tree().get_nodes_in_group("shade_trees"):
		if node is SanctuaryTree and _shades(node, spot):
			return true
	return false


func tree_reaches(tree: SanctuaryTree, spot: Vector2) -> bool:
	return tree.global_position.distance_to(spot) <= tree.shade_radius and not crosses_water(tree.global_position, spot)


func awake_trees() -> Array[SanctuaryTree]:
	var trees: Array[SanctuaryTree] = []
	for tree in awake_trees_anywhere():
		if not tree.is_queued_for_deletion() and _anchor.is_ancestor_of(tree):
			trees.append(tree)
	return trees


func awake_trees_anywhere() -> Array[SanctuaryTree]:
	var trees: Array[SanctuaryTree] = []
	for node in _anchor.get_tree().get_nodes_in_group("awake_trees"):
		if node is SanctuaryTree:
			trees.append(node)
	return trees


## Null for a detached query.
func groves() -> TreeGroves:
	return TreeGroves.of(_clearing) if _clearing != null else null


## How strongly pond water reaches each flower; empty for a detached query.
func pond_influence() -> Dictionary:
	return _clearing._web._pond_influence() if _clearing != null else {}


func _shades(tree: SanctuaryTree, spot: Vector2) -> bool:
	return spot.distance_to(tree.global_position) <= tree.shade_radius
