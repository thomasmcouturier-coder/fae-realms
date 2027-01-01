extends RefCounted

var world: LegacyGardenClearing


func _init(clearing: LegacyGardenClearing) -> void:
	world = clearing


func create(resource_type: int) -> ResourcePickup:
	var node := world.PICKUP_SCENE.instantiate()
	var pickup := node as ResourcePickup
	if pickup == null:
		if node != null:
			node.free()
		world._report_error("The seed pickup scene needs the ResourcePickup script.")
		return null
	pickup.resource_type = resource_type as ResourcePickup.ResourceType
	for type in ResourcePickup.SPRITE_NAMES:
		pickup.get_node(ResourcePickup.SPRITE_NAMES[type]).visible = type == resource_type
	pickup.fairy_entered_pickup.connect(world._on_seed_fairy_entered_pickup)
	return pickup


func spawn(resource_type: int, center: Vector2, distance: float) -> ResourcePickup:
	var start := world._rng.randi_range(0, world.PICKUP_PLACEMENT_ATTEMPTS - 1)
	for attempt in range(world.PICKUP_PLACEMENT_ATTEMPTS):
		var angle := TAU * float((start + attempt) % world.PICKUP_PLACEMENT_ATTEMPTS) / float(world.PICKUP_PLACEMENT_ATTEMPTS)
		var drop_position := center + Vector2.from_angle(angle) * distance
		if not world.planting_bounds.grow(-world.PICKUP_RADIUS).has_point(drop_position):
			continue
		if not world._is_clear(drop_position, world.PICKUP_RADIUS, true) or not position_is_clear(drop_position, world.PICKUP_RADIUS):
			continue

		var pickup := create(resource_type)
		if pickup == null:
			return null
		world.add_child(pickup)
		pickup.global_position = drop_position
		return pickup
	return null


func position_is_clear(drop_position: Vector2, radius: float) -> bool:
	for node in world.get_tree().get_nodes_in_group("resource_pickups"):
		if node is ResourcePickup and not node.is_queued_for_deletion():
			if node.global_position.distance_to(drop_position) < radius + world.PICKUP_RADIUS:
				return false
	return true


func collect(pickup: ResourcePickup, quiet: bool = false) -> void:
	if pickup.is_queued_for_deletion():
		return
	var explanation := ""
	match pickup.resource_type:
		ResourcePickup.ResourceType.FLOWER_SEED:
			explanation = "Collected a flower seed."
		ResourcePickup.ResourceType.TREE_SAPLING:
			explanation = "Collected a tree sapling."
		ResourcePickup.ResourceType.MOON_SEED:
			explanation = "Collected a moonbell seed. Its light reaches far, perhaps even around the pond."
		ResourcePickup.ResourceType.TWILIGHT_DEW:
			explanation = "Collected twilight dew. A sleeping tree might like to drink it."
		ResourcePickup.ResourceType.WOODLAND_SEED:
			explanation = "Collected a woodland seed. Select it to grow a woodland flower."
		ResourcePickup.ResourceType.PINE_SAPLING:
			explanation = "Collected a pine sapling. Select Pine to plant it."
		ResourcePickup.ResourceType.FULGURITE:
			explanation = "Collected fulgurite, the first crystal the sky left in your garden."
		_:
			world._report_error("Pickup has an unknown resource type.")
			return
	if not quiet and not world._explained.has(pickup.resource_type):
		world._explained[pickup.resource_type] = true
		world.messages.say(explanation)
	for lifecycle in world._lifecycles:
		if lifecycle.woodland_seed == pickup:
			lifecycle.woodland_seed = null
			lifecycle.woodland_progress = 0.0
			lifecycle.plant.woodland_progress = 0.0
			break
	world._add_to_inventory(pickup.resource_type)
	pickup.queue_free()
	world._update_inventory_display()
