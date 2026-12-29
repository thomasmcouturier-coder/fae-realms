## The fairy's two hands-on actions: planting a seed and removing a plant.
extends RefCounted

const PlantGrowth := preload("res://plant_growth.gd")
const SeedRing := preload("res://seed_ring.gd")

var world: GardenClearing
## The grown tree or altar that was clicked once and awaits a second click.
var remove_asked: Node2D


func _init(clearing: GardenClearing) -> void:
	world = clearing


func plant(target_position: Vector2, resource_type: int) -> void:
	if not _pond_is_set_up():
		return

	var missing: String
	match resource_type:
		ResourcePickup.ResourceType.FLOWER_SEED:
			missing = "Collect a flower seed before planting a flower."
		ResourcePickup.ResourceType.TREE_SAPLING:
			missing = "Collect a sapling before planting a tree."
		ResourcePickup.ResourceType.PINE_SAPLING:
			missing = "A charged tree may reveal a pine sapling."
		ResourcePickup.ResourceType.MOON_SEED:
			missing = "Collect a moonbell seed before planting a moonbell."
		ResourcePickup.ResourceType.WOODLAND_SEED:
			missing = "Collect a woodland seed before planting it."
		_:
			world._report_error("Unknown planting resource.")
			return
	if world.inventory.count(resource_type) < 1:
		world._message.text = missing
		return

	var is_tree := _is_tree(resource_type)
	var radius := world.tree_radius if is_tree else world.plant_radius
	var bounds := world.planting_bounds
	if radius <= 0.0 or bounds.size.x <= 2.0 * radius or bounds.size.y <= 2.0 * radius:
		world._report_error("Planting radius and bounds must define a valid area.")
		return
	var why := refusal(target_position, resource_type)
	if not why.is_empty():
		world._message.text = why
		return

	var node := _instantiate_plant(scene_for(resource_type), resource_type, is_tree)
	if node == null:
		return
	make_young(node)
	world.add_child(node)
	node.global_position = target_position
	world.inventory.set_count(resource_type, world.inventory.count(resource_type) - 1)
	if node is SacredPlant:
		world._web.expect_flower(node)
	world._message.text = _planted_message(resource_type)
	world._placements.append(node)
	world._register_plant(node, resource_type, true)
	world._update_inventory_display()


func scene_for(resource_type: int) -> PackedScene:
	match resource_type:
		ResourcePickup.ResourceType.FLOWER_SEED:
			return world.plant_scene
		ResourcePickup.ResourceType.TREE_SAPLING:
			return world.tree_scene
		ResourcePickup.ResourceType.PINE_SAPLING:
			return world.pine_scene
		ResourcePickup.ResourceType.MOON_SEED:
			return world.moonbell_scene
		ResourcePickup.ResourceType.WOODLAND_SEED:
			return world.woodland_scene
	return null


## Why a seed cannot go on this spot, or nothing when it can.
func refusal(target_position: Vector2, resource_type: int) -> String:
	var radius := world.tree_radius if _is_tree(resource_type) else world.plant_radius
	if world.fairy.global_position.distance_to(target_position) > world.planting_reach:
		return "That spot is too far away. Move closer to plant."
	if not world.planting_bounds.grow(-radius).has_point(target_position):
		return "That spot is outside the planting area."
	if not world._is_clear(target_position, radius, false) or not world._pickup_position_is_clear(target_position, radius):
		return "There isn't enough space to plant there."
	return ""


func _is_tree(resource_type: int) -> bool:
	return resource_type in [ResourcePickup.ResourceType.TREE_SAPLING, ResourcePickup.ResourceType.PINE_SAPLING]


static func make_young(young: Node) -> void:
	young.is_mature = false
	if young is SanctuaryTree:
		young.get_node("TreeBody/CollisionShape2D").disabled = true


func remove(target_position: Vector2) -> void:
	var creature: Node2D = world._lanternwings.removable_at(target_position)
	if creature != null:
		if world.fairy.global_position.distance_to(creature.global_position) > world.planting_reach:
			remove_asked = null
			world._message.text = "Move closer to let this creature go."
		elif creature in world._lanternwings.storms and remove_asked != creature:
			# A new cloud needs a whole cocoon, so one stray click keeps it.
			remove_asked = creature
			world._message.text = "The Drizzelknot would drift away for good. Click it again to let it go."
		else:
			remove_asked = null
			world._message.text = world._lanternwings.release_creature(creature)
		return
	var chosen := plant_at(target_position)
	var altar := world._walking_seeds.altar_at(target_position)
	if altar != null and (chosen == null or chosen.plant != altar.flower):
		_remove_altar(altar, target_position)
		return
	if chosen == null:
		world._message.text = "Select Remove, then click a plant or flying creature."
		return
	var chosen_plant := chosen.plant
	if world.fairy.global_position.distance_to(chosen_plant.global_position) > world.planting_reach:
		world._message.text = "Move closer to the plant's roots to remove it."
		return
	var ring := world._walking_seeds.ring_at(chosen_plant)
	var is_altar := ring != null and ring.is_lasting()
	# A centre-flower click removes only the flower; the stones remain.
	if is_altar and remove_asked != chosen_plant:
		remove_asked = chosen_plant
		world._message.text = "The flower's seed returns, and the altar remains. Click the flower again to remove it."
		return
	if chosen_plant is SanctuaryTree and chosen_plant.is_mature and remove_asked != chosen_plant:
		remove_asked = chosen_plant
		world._message.text = "This tree took a long time to grow. Click it again to remove it."
		return
	remove_asked = null
	_keep_ripe_seeds(chosen)
	if is_altar:
		world._walking_seeds.detach_flower(ring, true)
	world._add_to_inventory(chosen.resource_type)
	if ring != null and ring.gift:
		ring.gift = false
		world._add_to_inventory(ResourcePickup.ResourceType.TWILIGHT_DEW)
	var freed: bool = chosen_plant is SanctuaryTree and world._lanternwings.release(chosen_plant)
	world._lifecycles.erase(chosen)
	world._placements.erase(chosen_plant)
	var pond_was_awake := world._pond_life.is_awake
	# Removing it from the tree updates the light web before a save can run.
	world.remove_child(chosen_plant)
	chosen_plant.queue_free()
	world._message.text = "The plant is removed and its seed is returned."
	if freed:
		world._message.text = "The sapling returns to you, and the three lanternwings flutter free."
	if pond_was_awake and not world._pond_life.is_awake:
		world._message.text = "The seed returns to you. The pond rests as its ring opens."
	world._update_inventory_display()


func absorb_altar_flower(ring: SeedRing) -> void:
	if not is_instance_valid(ring.flower) or ring.flower.is_queued_for_deletion():
		return
	var lifecycle: PlantGrowth.Lifecycle
	for candidate in world._lifecycles:
		if candidate.plant == ring.flower:
			lifecycle = candidate
			break
	if lifecycle == null:
		world._report_error("The altar's centre flower has no garden lifecycle.")
		return
	_keep_ripe_seeds(lifecycle)
	world._web.preserve_flower_formation(ring.flower)
	world._walking_seeds.detach_flower(ring, false)
	_remove_lifecycle_plant(lifecycle)
	world._update_inventory_display()


func _remove_altar(ring: SeedRing, target_position: Vector2) -> void:
	if world.fairy.global_position.distance_to(ring.global_position) > world.planting_reach:
		remove_asked = null
		world._message.text = "Move closer to the altar to dismantle it."
		return
	if remove_asked != ring:
		remove_asked = ring
		world._message.text = "The altar would crumble. Its seeds and any waiting dew return; click its stones again to confirm."
		return

	remove_asked = null
	var lifecycle: PlantGrowth.Lifecycle
	if is_instance_valid(ring.flower) and not ring.flower.is_queued_for_deletion():
		for candidate in world._lifecycles:
			if candidate.plant == ring.flower:
				lifecycle = candidate
				break
		if lifecycle == null:
			world._report_error("The altar's centre flower has no garden lifecycle.")
			return
		_keep_ripe_seeds(lifecycle)
		if not ring.source_seed_returned and not ring.nexus_open:
			world._add_to_inventory(ring.source_type)
			ring.source_seed_returned = true
		_remove_lifecycle_plant(lifecycle)
	elif not ring.source_seed_returned and not ring.nexus_open and not ring.anchor_detached:
		world._add_to_inventory(ring.source_type)
		ring.source_seed_returned = true

	if ring.gift:
		world._add_to_inventory(ResourcePickup.ResourceType.TWILIGHT_DEW)
		ring.gift = false
	var was_nexus := ring.nexus_open
	if was_nexus:
		world._add_to_inventory(ResourcePickup.ResourceType.FULGURITE)
	world._walking_seeds.dismantle(ring)
	world._update_inventory_display()
	world._message.text = (
		"The gateway crumbles. Its ring seeds, waiting dew and one Fulgurite return to you."
		if was_nexus else
		"The altar crumbles. Its flower, ring seeds and any waiting dew return to you."
	)


func _remove_lifecycle_plant(lifecycle: PlantGrowth.Lifecycle) -> void:
	var plant := lifecycle.plant
	world._lifecycles.erase(lifecycle)
	world._placements.erase(plant)
	world.remove_child(plant)
	plant.queue_free()


func _pond_is_set_up() -> bool:
	var pond := world.pond
	var has_water_shape := false
	for owner_id in pond.get_shape_owners():
		if not pond.is_shape_owner_disabled(owner_id) and pond.shape_owner_get_shape_count(owner_id) > 0:
			has_water_shape = true
			break
	if not has_water_shape:
		world._report_error("Pond needs an enabled collision shape or collision polygon.")
		return false
	if not pond.monitorable or (pond.collision_layer & 2) == 0:
		world._report_error("Pond must be monitorable and use collision layer 2.")
		return false
	return true


func _instantiate_plant(scene: PackedScene, resource_type: int, is_tree: bool) -> Node2D:
	if scene == null or not scene.can_instantiate():
		world._report_error("Assign a valid scene for the selected plant.")
		return null
	var node := scene.instantiate()
	if node == null:
		world._report_error("The selected plant scene could not be created.")
		return null
	if not is_tree:
		if not node is SacredPlant or node.seed_type != resource_type or not (node.get_node_or_null("Plant/PlantSprite") is Sprite2D):
			node.free()
			world._report_error("The flower scene needs its SacredPlant script, matching seed type and PlantSprite.")
			return null
	else:
		var tree_body := node.get_node_or_null("TreeBody") as StaticBody2D
		var tree_shape := node.get_node_or_null("TreeBody/CollisionShape2D") as CollisionShape2D
		if not node is SanctuaryTree or not (node.get_node_or_null("TreeSprite") is Sprite2D) or tree_body == null or tree_shape == null or tree_shape.shape == null:
			node.free()
			world._report_error("The tree scene needs its SanctuaryTree script, TreeSprite and trunk collision.")
			return null
	return node as Node2D


func _planted_message(resource_type: int) -> String:
	match resource_type:
		ResourcePickup.ResourceType.MOON_SEED:
			return "Moonbell planted. Its light will reach far."
		ResourcePickup.ResourceType.WOODLAND_SEED:
			return "Woodland flower planted. It will grow its own seeds."
		ResourcePickup.ResourceType.PINE_SAPLING:
			return "Pine planted. A nearby grown flower may nurture its woodland floor."
		ResourcePickup.ResourceType.TREE_SAPLING:
			return "Tree planted. It will grow and drop saplings."
		_:
			return "Flower planted. It will grow and drop seeds."


## Flowers win over the trees behind them; otherwise the one drawn in front.
func plant_at(target_position: Vector2) -> PlantGrowth.Lifecycle:
	var chosen: PlantGrowth.Lifecycle
	for lifecycle in world._lifecycles:
		var candidate: Node2D = lifecycle.plant
		if not is_instance_valid(candidate) or candidate.is_queued_for_deletion():
			continue
		var hit := candidate.global_position.distance_to(target_position) <= world.plant_radius * 2.0
		if candidate is SanctuaryTree:
			var sprite := candidate.get_node("TreeSprite") as Sprite2D
			hit = hit or (candidate.is_drawn_at(target_position) if candidate.lake_framed() else sprite.get_rect().has_point(sprite.to_local(target_position)))
		if not hit:
			continue
		if chosen == null:
			chosen = lifecycle
		elif candidate is SacredPlant and chosen.plant is SanctuaryTree:
			chosen = lifecycle
		elif (candidate is SacredPlant) == (chosen.plant is SacredPlant) and candidate.global_position.y > chosen.plant.global_position.y:
			chosen = lifecycle
	return chosen


## Ripe seeds would otherwise disappear with their parent plant.
func _keep_ripe_seeds(lifecycle: PlantGrowth.Lifecycle) -> void:
	var ripe: Array[ResourcePickup] = lifecycle.drops.duplicate()
	if is_instance_valid(lifecycle.woodland_seed):
		ripe.append(lifecycle.woodland_seed)
	for pickup in ripe:
		if is_instance_valid(pickup) and not pickup.is_queued_for_deletion() and lifecycle.plant.is_ancestor_of(pickup):
			world._add_to_inventory(pickup.resource_type)
			pickup.remove_from_group("resource_pickups")
			pickup.queue_free()
