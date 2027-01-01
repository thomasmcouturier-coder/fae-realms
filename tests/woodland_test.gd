extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	create_timer(20.0).timeout.connect(func(): push_error("Woodland test timed out."); quit(1))
	call_deferred("_run")


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _state_for(world: Node, plant: Node2D):
	for state in world._lifecycles:
		if state.plant == plant:
			return state
	return null


func _run() -> void:
	var world = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(world)
	await process_frame
	_check(not world._is_saving, "test cannot autosave the player's garden")
	world.get_node("Fairy").global_position = Vector2(200, 200)
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
	world._try_plant(Vector2(200, 100), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world._placements.size() == 1, "test flower planted")
	if world._placements.is_empty():
		quit(1)
		return
	var flower: SacredPlant = world._placements[0]
	var state = _state_for(world, flower)
	world._advance_lifecycles(world.growth_duration)
	state.drop_timer = 100.0
	var tree: SanctuaryTree = world.get_node("Tree")
	tree.global_position = flower.global_position + Vector2(500, 0)
	flower.water = 1.0
	world._advance_woodland_seed(state, 5.0)
	_check(state.woodland_progress == 0.0, "water without shade does not start a seed")
	tree.global_position = flower.global_position + Vector2(60, 0)
	flower.water = 0.0
	world._advance_woodland_seed(state, 5.0)
	_check(state.woodland_progress == 0.0, "shade without water does not start a seed")
	flower.water = 0.5
	flower.charge = 0.0
	world._advance_woodland_seed(state, 6.0)
	_check(is_equal_approx(state.woodland_progress, 0.2), "water and shade start a seed without lightning")
	flower.water = 0.0
	world._advance_woodland_seed(state, 10.0)
	_check(is_equal_approx(state.woodland_progress, 0.2), "growth pauses without water")
	flower.water = 0.5
	tree.global_position = flower.global_position + Vector2(500, 0)
	world._advance_woodland_seed(state, 10.0)
	_check(is_equal_approx(state.woodland_progress, 0.2), "growth pauses without shade")
	tree.global_position = flower.global_position + Vector2(60, 0)
	flower.water = 0.5
	flower.charge = 1.0
	world._advance_woodland_seed(state, 6.0)
	_check(is_equal_approx(state.woodland_progress, 0.8), "lightning speeds resumed growth")
	state.drop_timer = 100.0
	world._advance_lifecycles(1.0)
	_check(is_equal_approx(state.drop_timer, 99.0), "lightning does not speed ordinary seeds")
	for i in range(world.max_drops_per_plant):
		world._ripen_seed(state)
	world._advance_lifecycles(2.0)
	_check(state.drops.size() == world.max_drops_per_plant and is_instance_valid(state.woodland_seed), "woodland seed ripens even when ordinary drops are capped")
	_check("Walk up to collect it" in world._message.text, "a seed waiting on the flower still prompts collection")
	var special = state.woodland_seed
	world._advance_woodland_seed(state, 100.0)
	_check(state.woodland_seed == special, "only one special seed ripens at a time")
	var ripe_save: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(ripe_save["pickups"].any(func(entry): return entry.get("special", false)), "ripe special seed is saved separately")
	world.queue_free()
	await process_frame

	world = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(world)
	_check(world.restore_garden(ripe_save), "garden with ripe woodland seed opens")
	flower = world._placements[0]
	state = _state_for(world, flower)
	_check(is_instance_valid(state.woodland_seed) and state.drops.size() == world.max_drops_per_plant, "both kinds of ripe seed restore")
	world._on_seed_fairy_entered_pickup(state.woodland_seed)
	_check(world.inventory.count(ResourcePickup.ResourceType.WOODLAND_SEED) == 1 and world._woodland_button.visible and state.woodland_progress == 0.0, "collection discovers seed and resets progress")
	world._on_woodland_button_pressed()
	_check(world._selected_resource == ResourcePickup.ResourceType.WOODLAND_SEED, "woodland seed can be selected")
	world.get_node("Fairy").global_position = Vector2(300, 240)
	world._try_plant(Vector2(300, 140), ResourcePickup.ResourceType.WOODLAND_SEED)
	_check(world._placements.size() == 2 and world.inventory.count(ResourcePickup.ResourceType.WOODLAND_SEED) == 0, "woodland seed plants a flower")
	var woodland: SacredPlant = world._placements[1]
	var woodland_state = _state_for(world, woodland)
	_check(woodland.seed_type == ResourcePickup.ResourceType.WOODLAND_SEED, "woodland flower has its own seed type")
	world._advance_lifecycles(world.growth_duration)
	world._ripen_seed(woodland_state)
	_check(woodland_state.drops[0].resource_type == ResourcePickup.ResourceType.WOODLAND_SEED, "woodland flower produces its own seeds")
	world._advance_woodland_seed(woodland_state, 100.0)
	_check(not is_instance_valid(woodland_state.woodland_seed), "woodland flower does not create an extra special seed")
	state.woodland_progress = 0.4
	var partial_save: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	world.queue_free()
	await process_frame

	world = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(world)
	_check(world.restore_garden(partial_save), "garden with partial progress opens")
	flower = world._placements[0]
	state = _state_for(world, flower)
	_check(is_equal_approx(state.woodland_progress, 0.4), "partial progress survives saving")
	_check(world._placements[1].seed_type == ResourcePickup.ResourceType.WOODLAND_SEED, "woodland flower survives saving")
	world._ripen_seed(state, true)
	world.get_node("Fairy").global_position = flower.global_position
	world._try_remove_plant(flower.global_position)
	_check(world.inventory.count(ResourcePickup.ResourceType.WOODLAND_SEED) == 1, "removing a plant preserves its ripe special seed")
	var older: Dictionary = partial_save.duplicate(true)
	older.erase("woodland_seeds")
	older.erase("knows_woodland")
	for entry in older["plants"]:
		entry.erase("woodland_progress")
	world.queue_free()
	await process_frame
	world = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(world)
	_check(world.restore_garden(older) and world.inventory.count(ResourcePickup.ResourceType.WOODLAND_SEED) == 0, "older saves without woodland fields open")
	world.seeds_walk = true
	state = _state_for(world, world._placements[0])
	state.woodland_progress = 1.0
	world.messages.say("A storm is gathering.")
	world._advance_lifecycles(0.01)
	_check(state.woodland_seed.walking and world._message.text == "A storm is gathering.", "a walking woodland seed leaves the current message alone")
	world.queue_free()
	if failures.is_empty():
		print("Woodland tests passed.")
		quit(0)
	else:
		print("%d woodland test(s) failed." % failures.size())
		quit(1)
