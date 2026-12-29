extends RefCounted
## One gentle hint about what the garden could do next, worked out from its state.


static func text(world: Node) -> String:
	var creatures: Node2D = world._lanternwings
	if not creatures.storms.is_empty():
		return ""
	if not creatures.cocoons.is_empty():
		return "Something sleeps in the silk. A new storm will wake it."

	var awake: Array = world.get_tree().get_nodes_in_group("awake_trees").filter(func(tree: Node) -> bool: return world.is_ancestor_of(tree) and not tree.is_queued_for_deletion())
	if creatures.moths.size() >= creatures.COCOON_SIZE:
		return "Three lanternwings long to spin. Lightning in a tree would call them."

	var altar: Node2D = null
	var waiting: Node2D = null
	for ring in world._walking_seeds.rings():
		if ring.is_lasting() and (altar == null or ring.arches > altar.arches):
			altar = ring
		elif not ring.is_lasting():
			waiting = ring
	if altar != null:
		if altar.gift:
			return "Your gift waits on the altar for the next storm."
		if world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) > 0:
			return "The altar has room for another arch. Leave a drop of dew on it." if altar.arches < altar.MAX_ARCHES else "Leave dew on the stone circle to call another lanternwing."
		return "The altar likes dew. Different flowers in one triangle gather it after storms."
	if waiting != null:
		return "The seeds in their ring are waiting for the sky."
	if not awake.is_empty() and world.seeds_walk:
		return "Seeds love a flower lit by lightning. Grow flowers in the shade of the awake tree."

	if awake.is_empty() and world.seeds_walk:
		if world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) > 0:
			return "A sleeping tree might like to drink your dew. Click a grown tree."
		return "Different lights flow together. Try a red flower and a moonbell in one triangle."
	if not awake.is_empty() or not world._web.loops.is_empty():
		return "The pond is lonely. Grow flowers all the way around it, close enough to link."
	if world._web.grown_flowers().size() < 2:
		return "Flowers like company. Plant one close to another."
	return "Three flowers in a triangle make something gather between them."
