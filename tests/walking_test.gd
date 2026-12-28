extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	create_timer(30.0).timeout.connect(func(): push_error("Walking test timed out."); quit(1))
	call_deferred("_run")


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _open_world() -> Node:
	var world: Node = load("res://clearing.tscn").instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	world._walking_seeds.set_physics_process(false)
	return world


func _run() -> void:
	var world := _open_world()
	await physics_frame
	var fairy: Node2D = world.get_node("Fairy")
	var around_pond: PackedVector2Array = world._walking_seeds._route(Vector2(350, 362), Vector2(860, 362))
	var goes_around := false
	for point in around_pond:
		goes_around = goes_around or absf(point.y - 362.0) > 65.0
	_check(not around_pond.is_empty() and goes_around, "walking route goes around the pond")
	fairy.global_position = Vector2(200, 200)
	world._try_plant(Vector2(200, 100), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world._placements.size() == 1, "test flower can be planted")
	if world._placements.is_empty():
		quit(1)
		return
	var flower: SacredPlant = world._placements[0]
	var state = world._lifecycles[-1]
	world._advance_lifecycles(world.growth_duration)
	const AFTERGLOW := ResourcePickup.ResourceType.AFTERGLOW
	_check(world.inventory.count(AFTERGLOW) == GardenInventory.STARTING_AFTERGLOW, "a new garden starts with an afterglow reserve")
	world._try_walk_spell(flower.global_position)
	_check(state.walking_charm and world.inventory.count(AFTERGLOW) == GardenInventory.STARTING_AFTERGLOW - 1, "starting the spell costs one afterglow")
	world._try_walk_spell(flower.global_position)
	_check(not state.walking_charm and world.inventory.count(AFTERGLOW) == GardenInventory.STARTING_AFTERGLOW - 1, "stopping the spell is free")
	world.inventory.set_count(AFTERGLOW, 0)
	world._try_walk_spell(flower.global_position)
	_check(not state.walking_charm and world._message.text.contains("afterglow"), "without afterglow the spell explains where to find some")
	var spark: ResourcePickup = world._create_pickup(AFTERGLOW)
	world.add_child(spark)
	world.inventory.set_count(AFTERGLOW, GardenInventory.AFTERGLOW_CAPACITY)
	world._on_seed_fairy_entered_pickup(spark)
	_check(not spark.is_queued_for_deletion() and world.inventory.count(AFTERGLOW) == GardenInventory.AFTERGLOW_CAPACITY, "a full vessel leaves the spark waiting")
	world.inventory.set_count(AFTERGLOW, 1)
	world._on_seed_fairy_entered_pickup(spark)
	_check(spark.is_queued_for_deletion() and world.inventory.count(AFTERGLOW) == 2, "afterglow can be collected when there is room")
	world._try_walk_spell(flower.global_position)
	_check(state.walking_charm, "spell marks a mature flower")
	world._ripen_seed(state)
	world._advance_lifecycles(0.0)
	var seed: ResourcePickup = state.drops[0]
	_check(seed.walking and seed.get_parent() == world, "ripe seed starts walking independently")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(saved), "walking seed and spell produce a valid save")
	var legacy := saved.duplicate(true)
	legacy.erase("afterglow")
	_check(GardenSave.valid(legacy), "a garden saved before afterglow is still valid")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(legacy) and world.inventory.count(AFTERGLOW) == GardenInventory.STARTING_AFTERGLOW, "an older garden receives the starting afterglow reserve")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(saved), "walking seed garden reopens")
	state = world._lifecycles[-1]
	flower = state.plant
	seed = state.drops[0]
	_check(state.walking_charm and seed.walking and world.inventory.count(AFTERGLOW) == 1, "spell, walking seed and afterglow survive reopening")
	flower.charge = 1.0
	flower._process(3.0)
	_check(is_equal_approx(flower._shown_charge, 1.0), "tree energy visibly develops the flower")
	world._walking_seeds._physics_process(0.1)
	_check(world._walking_seeds._walkers[seed]["target"] == flower, "charged flower attracts a nearby walking seed")
	flower.charge = 0.0
	flower._process(3.0)
	_check(is_zero_approx(flower._shown_charge), "flower returns to its normal form when energy fades")
	world._walking_seeds._physics_process(0.1)
	_check(world._walking_seeds._walkers[seed]["target"] == null, "seed resumes delivery when attraction fades")
	var before: int = world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED)
	for index in range(500):
		world._walking_seeds._physics_process(0.2)
		if seed.is_queued_for_deletion():
			break
	_check(seed.is_queued_for_deletion() and world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == before + 1, "walking seed arrives exactly once")

	world._ripen_seed(state, true)
	world._advance_lifecycles(0.0)
	var special: ResourcePickup = state.woodland_seed
	_check(special.walking, "ripe woodland seeds can walk too")
	var special_save: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(special_save), "a walking special seed can be saved")
	fairy = world.get_node("Fairy")
	fairy.global_position = flower.global_position
	world._try_remove_plant(flower.global_position)
	_check(not special.is_queued_for_deletion() and world.inventory.count(ResourcePickup.ResourceType.WOODLAND_SEED) == 0, "removing its flower does not duplicate or destroy a walking seed")
	world._on_seed_fairy_entered_pickup(special)
	world._on_seed_fairy_entered_pickup(special)
	_check(world.inventory.count(ResourcePickup.ResourceType.WOODLAND_SEED) == 1, "a walking seed can be collected once by the fairy")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(special_save), "walking woodland seed reopens")
	state = world._lifecycles[-1]
	special = state.woodland_seed
	_check(is_instance_valid(special) and special.walking, "walking woodland seed remains associated with its flower")
	world._seed_store.global_position = Vector2(608, 362)
	for index in range(50):
		world._walking_seeds._physics_process(0.2)
	_check(is_instance_valid(special) and not special.is_queued_for_deletion() and world.inventory.count(ResourcePickup.ResourceType.WOODLAND_SEED) == 0, "blocked store leaves the seed recoverable")
	world._on_seed_fairy_entered_pickup(special)
	_check(world.inventory.count(ResourcePickup.ResourceType.WOODLAND_SEED) == 1 and is_zero_approx(state.woodland_progress), "manual recovery resets special seed progress")
	world.queue_free()
	await process_frame

	world = _open_world()
	var forest: Node2D = world.get_node("Pond/ForestLake")
	forest.set_process(false)
	var trees: Array[Node2D] = []
	for spot in [Vector2(350, 350), Vector2(866, 350), Vector2(608, 235), Vector2(608, 500)]:
		var tree: Node2D = load("res://pine.tscn" if spot.y == 500 else "res://tree.tscn").instantiate()
		tree.position = spot
		world.add_child(tree)
		trees.append(tree)
	var pine_sprite: Sprite2D = trees[-1].get_node("TreeSprite")
	var pine_texture := pine_sprite.texture
	var pine_scale := pine_sprite.scale
	var pine_position := pine_sprite.position
	forest._process(3.0)
	_check(is_equal_approx(forest.get_node("Shore").modulate.a, 1.0), "nearby trees create a forest lake")
	_check(pine_sprite.texture == pine_texture and pine_sprite.scale == pine_scale and pine_sprite.position == pine_position and pine_sprite.material == null, "foreground pine stays whole and opaque")
	_check(forest._deer_visibility() > 0.9 and forest._bird_visibility() > 0.5, "woodland wildlife is visible in a developed forest")
	trees[2].queue_free()
	trees[3].queue_free()
	await process_frame
	forest._process(3.0)
	_check(forest._near_trees.size() == 2 and forest._wildlife_strength() > 0.9 and forest._deer_visibility() > 0.9 and forest._bird_visibility() > 0.5, "wildlife remains visible with two nearby trees")
	forest._time = 20.0
	_check(is_zero_approx(forest._deer_visibility()) and forest._bird_visibility() > 0.0, "animals visit intermittently rather than permanently")
	for tree in trees:
		if is_instance_valid(tree):
			tree.queue_free()
	await process_frame
	forest._process(3.0)
	_check(is_zero_approx(forest.get_node("Shore").modulate.a) and is_zero_approx(forest._floor.modulate.a) and is_zero_approx(forest._wildlife_strength()), "forest lake and wildlife fade when the trees are removed")
	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("Walking seed tests passed.")
		quit(0)
	else:
		print("%d walking seed test(s) failed." % failures.size())
		quit(1)
