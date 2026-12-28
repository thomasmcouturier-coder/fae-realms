extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	create_timer(10.0).timeout.connect(_on_timeout)
	call_deferred("_run")


func _on_timeout() -> void:
	push_error("Propagation test timed out.")
	quit(1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _state_for(world: Node, plant: Node2D):
	for lifecycle in world._lifecycles:
		if lifecycle.plant == plant:
			return lifecycle
	return null


func _run() -> void:
	var world = load("res://clearing.tscn").instantiate()
	if world.get_script() == null:
		push_error("Clearing script did not load.")
		quit(1)
		return
	root.add_child(world)
	await process_frame
	await physics_frame

	var fairy := world.get_node("Fairy") as CharacterBody2D
	var existing_tree := world.get_node("Tree") as SanctuaryTree
	var existing_state = _state_for(world, existing_tree)
	_check(existing_state != null and existing_state.is_mature, "existing tree starts mature")
	if existing_state == null:
		quit(1)
		return
	_check(world.drop_interval_min == 30.0 and world.drop_interval_max == 60.0 and world.max_drops_per_plant == 1, "ordinary seed supply uses the agreed slower rate and cap")
	_check(existing_state.drop_timer >= world.drop_interval_min and existing_state.drop_timer <= world.drop_interval_max, "drop time is within the configured random interval")

	existing_state.drop_timer = 0.01
	world._advance_lifecycles(0.02)
	_check(existing_state.drops.size() == 1, "mature tree produces a sapling")
	_check(existing_state.drop_timer >= world.drop_interval_min and existing_state.drop_timer <= world.drop_interval_max, "next drop uses the configured random interval")
	existing_state.drop_timer = 0.01
	world._advance_lifecycles(0.02)
	_check(existing_state.drops.size() == 1, "uncollected drops are capped per plant")
	_check(is_instance_valid(existing_tree), "producing saplings does not remove the tree")
	if existing_state.drops.size() != 1:
		quit(1)
		return

	for pickup in existing_state.drops:
		_check(pickup.resource_type == ResourcePickup.ResourceType.TREE_SAPLING, "tree produces tree saplings")
		_check(world.planting_bounds.has_point(pickup.global_position), "drop stays in the clearing")
		_check(world._is_clear(pickup.global_position, world.PICKUP_RADIUS, true), "drop avoids water and solid objects")

	var first_sapling: ResourcePickup = existing_state.drops[0]
	fairy.global_position = first_sapling.global_position
	await physics_frame
	await physics_frame
	await physics_frame
	_check(world.inventory.count(ResourcePickup.ResourceType.TREE_SAPLING) == 1, "walking over a dropped sapling collects it")
	existing_state.drop_timer = 0.01
	world._advance_lifecycles(0.02)
	_check(existing_state.drops.size() == 1, "collecting a drop makes room for another")
	existing_state.drop_timer = 100000.0

	fairy.global_position = Vector2(208, 284)
	await physics_frame
	await physics_frame
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
	world._try_plant(Vector2(300, 184), ResourcePickup.ResourceType.FLOWER_SEED)
	world._try_plant(Vector2(100, 284), ResourcePickup.ResourceType.TREE_SAPLING)
	_check(world._placements.size() == 2, "flower and collected tree sapling can be planted")
	if world._placements.size() != 2:
		quit(1)
		return

	var flower := world._placements[0] as SacredPlant
	var tree := world._placements[1] as SanctuaryTree
	var flower_state = _state_for(world, flower)
	var tree_state = _state_for(world, tree)
	if flower_state == null or tree_state == null:
		_check(false, "planted objects have lifecycles")
		quit(1)
		return
	_check(not flower.is_mature and not tree.is_mature, "planted objects begin immature")
	_check(flower_state.sprite.scale.length() < flower_state.full_scale.length(), "flower starts small")
	_check(tree_state.sprite.scale.length() < tree_state.full_scale.length(), "tree starts small")
	_check(not tree.is_in_group("shade_trees"), "growing tree does not yet cast shade")
	flower_state.drop_timer = 0.01
	tree_state.drop_timer = 0.01
	world._advance_lifecycles(world.growth_duration * 0.5)
	_check(flower_state.drops.is_empty() and tree_state.drops.is_empty(), "growing plants do not drop seeds")
	_check(flower_state.sprite.scale.length() > flower_state.full_scale.length() * 0.25, "flower visibly grows")
	flower_state.drop_timer = 100000.0
	tree_state.drop_timer = 100000.0

	fairy.global_position = tree.global_position
	await physics_frame
	await physics_frame
	world._advance_lifecycles(world.growth_duration)
	_check(flower.is_mature, "flower matures")
	_check(not tree.is_mature, "tree waits if the fairy occupies its trunk")
	_check((tree.get_node("TreeBody/CollisionShape2D") as CollisionShape2D).disabled, "growing tree cannot trap the fairy")

	fairy.global_position = Vector2(208, 284)
	await physics_frame
	await physics_frame
	world._advance_lifecycles(0.1)
	_check(tree.is_mature and tree.is_in_group("shade_trees"), "tree matures and casts shade after the space clears")
	_check(not (tree.get_node("TreeBody/CollisionShape2D") as CollisionShape2D).disabled, "mature tree has trunk collision")

	for count in range(2):
		flower_state.drop_timer = 0.01
		tree_state.drop_timer = 0.01
		world._advance_lifecycles(0.02)
		_check(flower_state.drops.size() == 1, "grown flower keeps one uncollected seed")
		_check(tree_state.drops.size() == 1, "grown tree keeps one uncollected sapling")
	if flower_state.drops.size() != 1 or tree_state.drops.size() != 1:
		quit(1)
		return
	_check(flower_state.drops[0].resource_type == ResourcePickup.ResourceType.FLOWER_SEED, "flower produces flower seeds")
	_check(tree_state.drops[0].resource_type == ResourcePickup.ResourceType.TREE_SAPLING, "new tree produces saplings")

	var flower_seed: ResourcePickup = flower_state.drops[0]
	fairy.global_position = flower_seed.global_position
	await physics_frame
	await physics_frame
	await physics_frame
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) >= 1, "walking over a dropped flower seed collects it")
	fairy.global_position = Vector2(230, 150)
	await physics_frame
	await physics_frame
	world._try_plant(Vector2(280, 100), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world._placements.size() == 3 and world._placements[2] is SacredPlant, "collected flower seed grows the same kind of flower")
	if world._placements.size() != 3:
		quit(1)
		return

	var next_flower := world._placements[2] as SacredPlant
	var next_state = _state_for(world, next_flower)
	world._advance_lifecycles(world.growth_duration)
	var original_bounds: Rect2 = world.planting_bounds
	world.planting_bounds = Rect2(next_flower.global_position - Vector2(10, 10), Vector2(20, 20))
	next_state.drop_timer = 0.01
	world._advance_lifecycles(0.02)
	_check(next_state.drops.is_empty() and next_state.drop_timer > 0.0, "a plant waits when no drop location is available")
	world.planting_bounds = original_bounds
	next_state.drop_timer = 0.01
	world._advance_lifecycles(0.02)
	_check(next_state.drops.size() == 1, "a plant can drop again when space becomes available")

	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("Propagation tests passed.")
		quit(0)
	else:
		print("%d propagation test(s) failed." % failures.size())
		quit(1)
