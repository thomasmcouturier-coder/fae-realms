extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	create_timer(20.0).timeout.connect(func(): push_error("Pine test timed out."); quit(1))
	call_deferred("_run")


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _open_world() -> Node:
	var world: Node = load("res://clearing.tscn").instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	return world


func _gifts(world: Node, type: int) -> int:
	return world._pending_rewards.filter(func(gift: Array) -> bool: return gift[0] == type).size()


func _run() -> void:
	const PINE := ResourcePickup.ResourceType.PINE_SAPLING
	const AFTERGLOW := ResourcePickup.ResourceType.AFTERGLOW
	var world := _open_world()
	await process_frame
	_check(not world._is_saving, "test does not touch the player's garden")
	var tree: SanctuaryTree = world.get_node("Tree")
	var weather: Weather = world.get_node("Weather")
	var struck: Array[SanctuaryTree] = []
	weather.lightning_struck.connect(func(target: SanctuaryTree) -> void: struck.append(target))
	weather._strike()
	_check(struck.is_empty() and weather._bolt.is_empty(), "no awake tree means no lightning or gift")

	var other: SanctuaryTree = world.tree_scene.instantiate()
	world.add_child(other)
	other.global_position = tree.global_position + Vector2(120, 0)
	tree.awaken()
	other.awaken()
	tree.charge = 0.7
	other.charge = 0.2
	weather._strike()
	_check(struck.size() == 1 and struck[0] == other and other._is_filling and not tree._is_filling, "lightning charges the least-charged awake tree")
	_check(not weather._bolt.is_empty() and weather._bolt[-1].is_equal_approx(weather.to_local(other.global_position) + Weather.TREE_TOP), "bolt ends at the chosen tree's crown")
	weather._strike()
	_check(_gifts(world, PINE) == 1 and _gifts(world, AFTERGLOW) == 2, "first strike queues one pine gift and every strike leaves afterglow")
	for index in range(world._pending_rewards.size() - 1, -1, -1):
		if world._pending_rewards[index][0] != PINE:
			world._pending_rewards.remove_at(index)
	other.queue_free()
	world._pending_rewards[0][1] = Vector2(-1000, -1000)
	world._give_sigil_rewards()
	_check(world._pending_rewards.size() == 1, "blocked gift remains pending")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(saved), "pending pine gift has valid save data")
	world.queue_free()
	await process_frame

	world = _open_world()
	await process_frame
	_check(world.restore_garden(saved), "pending pine gift reopens")
	_check(world._pine_revealed and world._pending_rewards.size() == 1, "discovery and pending gift survive reopening")
	tree = world.get_node("Tree")
	world._on_lightning_struck(tree)
	_check(_gifts(world, PINE) == 1 and _gifts(world, AFTERGLOW) == 1, "reopened garden does not duplicate discovery")
	for strike in range(5):
		world._on_lightning_struck(tree)
	_check(_gifts(world, AFTERGLOW) == world.MAX_SPARKS_PER_TREE, "an uncollected tree keeps only a few sparks")
	while _gifts(world, AFTERGLOW) > 1:
		world._pending_rewards.remove_at(world._pending_rewards.rfind_custom(func(gift: Array) -> bool: return gift[0] == AFTERGLOW))
	world._pending_rewards[0][1] = Vector2(230, 120)
	world._give_sigil_rewards()
	_check(_gifts(world, PINE) == 0, "gift appears when space is available")
	var gift: ResourcePickup
	for pickup in get_nodes_in_group("resource_pickups"):
		if pickup.resource_type == PINE and not pickup.is_queued_for_deletion():
			gift = pickup
			break
	_check(is_instance_valid(gift), "pine gift is collectible")
	if not is_instance_valid(gift):
		quit(1)
		return
	world._on_seed_fairy_entered_pickup(gift)
	world._on_seed_fairy_entered_pickup(gift)
	_check(world.inventory.count(ResourcePickup.ResourceType.PINE_SAPLING) == 1 and world._pine_button.visible, "collecting pine reveals its inventory button exactly once")
	world.get_node("Fairy").global_position = Vector2(250, 230)
	await physics_frame
	world._try_plant(Vector2(250, 130), PINE)
	_check(world.inventory.count(ResourcePickup.ResourceType.PINE_SAPLING) == 0 and not world._placements.is_empty(), "planting uses a pine sapling")
	var pine: SanctuaryTree = world._placements[-1]
	_check(pine.is_pine and not pine.is_mature, "planted pine starts young")
	world._advance_lifecycles(world.growth_duration)
	_check(pine.is_mature, "pine matures")
	var ground: Node2D = pine.get_node("PineGround")
	ground.set_process(false)
	await process_frame
	ground._process(4.0)
	_check(not ground._connected and is_zero_approx(ground._amount), "isolated pine has no ground cover")
	var flower: SacredPlant = load("res://plant.tscn").instantiate()
	flower.global_position = pine.global_position + Vector2(85, 0)
	world.add_child(flower)
	world._web.add_flower(flower)
	var total: int = ground._sprouts.size()
	ground._process(20.0)
	var early: int = ground.visible_count()
	_check(ground._connected and early > 0 and early < total, "pine ground cover starts with a few plants")
	ground._process(60.0)
	_check(ground.visible_count() > early and ground.visible_count() < total, "more woodland plants arrive over time")
	ground._process(ground.grow_duration)
	_check(is_equal_approx(ground._amount, 1.0) and ground.visible_count() == total, "the whole woodland floor grows eventually")
	world._web.remove_flower(flower)
	ground._process(20.0)
	_check(not ground._connected and ground.visible_count() > 0 and ground._amount < 1.0, "ground cover fades gradually when the connection is removed")
	ground._process(ground.fade_duration)
	_check(is_zero_approx(ground._amount), "ground cover fades away")
	world._web.add_flower(flower)
	ground._process(ground.grow_duration)
	_check(ground._connected and is_equal_approx(ground._amount, 1.0), "ground cover returns on reconnection")
	ground._amount = 0.4
	world._web.remove_flower(flower)
	flower.queue_free()
	pine.awaken()
	pine.charge = 0.6
	var lifecycle = world._lifecycles[-1]
	lifecycle.drop_timer = 0.01
	world._advance_lifecycles(0.02)
	_check(lifecycle.drops.size() == 1 and lifecycle.drops[0].resource_type == PINE, "mature pine produces its own saplings")
	saved = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(saved), "pine and sapling save is valid")
	world.queue_free()
	await process_frame
	world = _open_world()
	await process_frame
	_check(world.restore_garden(saved), "pine garden reopens")
	pine = world._placements[-1]
	_check(pine.is_pine and pine.is_awake and is_equal_approx(pine.charge, 0.6), "pine type, awakening and charge survive saving")
	_check(is_equal_approx(pine.get_node("PineGround")._amount, 0.4), "pine woodland floor keeps its growth after saving")
	world.get_node("Fairy").global_position = pine.global_position + Vector2(0, 100)
	world._try_remove_plant(pine.global_position)
	world._try_remove_plant(pine.global_position)
	_check(world.inventory.count(ResourcePickup.ResourceType.PINE_SAPLING) == 1, "removing a pine returns its sapling")
	var old_save: Dictionary = saved.duplicate(true)
	old_save.erase("pine_revealed")
	old_save.erase("pine_saplings")
	old_save.erase("knows_pine")
	_check(GardenSave.valid(old_save), "old gardens without pine fields stay valid")
	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("Pine tests passed.")
		quit(0)
	else:
		print("%d pine test(s) failed." % failures.size())
		quit(1)
