extends SceneTree

const PATH := "user://saving_test.json"

var failures: Array[String] = []


func _initialize() -> void:
	create_timer(30.0).timeout.connect(_on_timeout)
	call_deferred("_run")


func _on_timeout() -> void:
	push_error("Saving test timed out.")
	quit(1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _open_world() -> Node:
	var world: Node = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(world)
	return world


func _plant(world: Node, spot: Vector2, type: int) -> void:
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
	world.inventory.set_count(ResourcePickup.ResourceType.MOON_SEED, 1)
	world.inventory.set_count(ResourcePickup.ResourceType.TREE_SAPLING, 1)
	world.get_node("Fairy").global_position = spot + Vector2(0, 100)
	await physics_frame
	await physics_frame
	var before: int = world._placements.size()
	world._try_plant(spot, type)
	_check(world._placements.size() == before + 1, "can plant at %s: %s" % [spot, world._message.text])


func _grow(world: Node) -> void:
	for state in world._lifecycles:
		state.drop_timer = 100000.0
	world._advance_lifecycles(world.growth_duration)


func _pond_ring(world: Node) -> LightWeb.LightLoop:
	for loop in world._web.loops:
		if not loop.is_sigil:
			return loop
	return null


func _remove_files() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("saving_test"):
			DirAccess.remove_absolute("user://" + file)


func _run() -> void:
	const RED := ResourcePickup.ResourceType.FLOWER_SEED
	const MOON := ResourcePickup.ResourceType.MOON_SEED
	const TREE := ResourcePickup.ResourceType.TREE_SAPLING
	_remove_files()

	var world := _open_world()
	await process_frame
	_check(not world._is_saving, "a test never touches the player's garden")
	for spot in [Vector2(350, 370), Vector2(490, 255), Vector2(712, 250), Vector2(858, 385), Vector2(735, 480), Vector2(505, 472)]:
		await _plant(world, spot, MOON)
		_grow(world)
	await _plant(world, Vector2(200, 100), RED)
	_grow(world)
	var scattering = world._lifecycles[-1]
	scattering.drop_timer = 0.01
	world._lifecycles[1].drop_timer = 0.01
	world._advance_lifecycles(0.02)
	# Water leaves no room for this gift, so it keeps waiting.
	world._pending_rewards.append([ResourcePickup.ResourceType.TWILIGHT_DEW, Vector2(608, 362)])
	world.get_node("Tree").awaken()
	world.get_node("Tree").charge = 0.6
	world.get_node("Tree").undergrowth.spread = 0.5
	await _plant(world, Vector2(120, 400), TREE)
	await _plant(world, Vector2(290, 150), RED)
	world._advance_lifecycles(world.growth_duration * 0.4)
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 7)
	world._pond_life.moon_phase = 0.3
	_check(world._pond_life.is_awake and _pond_ring(world) != null, "the garden has an awake pond")
	_check(scattering.drops.size() == 1 and world._lifecycles[1].drops.size() == 1, "the garden has a loose and a ripe seed")
	var moss: int = world._web._ground.tuft_count(_pond_ring(world))
	var warmth: float = world._pond_life.warmth

	_check(GardenSave.write(PATH, world.capture_garden()), "the garden can be written")
	var before := JSON.stringify(GardenSave.read(PATH))
	var pickup_count: int = GardenSave.read(PATH)["pickups"].size()
	world.queue_free()
	await process_frame

	world = _open_world()
	_check(world.restore_garden(GardenSave.read(PATH)), "the garden can be opened")
	_check(GardenSave.write(PATH, world.capture_garden()), "the garden can be written again")
	_check(JSON.stringify(GardenSave.read(PATH)) == before, "saving and opening changes nothing")
	_check(world._pond_life.is_awake and is_equal_approx(world._pond_life.warmth, warmth), "the pond wakes with the same sky")
	_check(is_equal_approx(world._pond_life.moon_phase, 0.3), "the moon phase survives saving")
	_check(world._web._ground.tuft_count(_pond_ring(world)) == moss, "the same moss covers the ground")
	world._advance_lifecycles(0.02)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 7 and world._lifecycles[1].drops.size() == 1, "ripe seeds stay on their flowers")
	await process_frame
	_check(get_nodes_in_group("resource_pickups").size() == pickup_count, "no seed is lost or added")
	world.get_node("Fairy").global_position = Vector2(300, 560)
	await physics_frame
	await physics_frame
	world._advance_lifecycles(world.growth_duration)
	_check(world._lifecycles.all(func(state) -> bool: return state.is_mature), "young plants continue to grow")
	world.queue_free()
	await process_frame

	var older := GardenSave.read(PATH)
	older.erase("moon_phase")
	for entry in older["plants"]:
		entry.erase("undergrowth")
	world = _open_world()
	_check(world.restore_garden(older) and world.get_node("Tree").is_awake, "gardens from before undergrowth still open")
	_check(is_equal_approx(world._pond_life.moon_phase, 0.5), "old gardens start with a full moon")
	world.queue_free()
	await process_frame

	world = _open_world()
	world.max_drops_per_plant = 3
	var legacy_tree = world._lifecycles[0]
	for count in range(3):
		legacy_tree.drop_timer = 0.01
		world._advance_lifecycles(0.02)
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 0)
	var legacy_garden: Dictionary = world.capture_garden()
	_check(legacy_tree.drops.size() == 3, "an older garden can contain three uncollected saplings")
	world.queue_free()
	await process_frame
	world = _open_world()
	_check(world.restore_garden(legacy_garden), "an older garden opens with the new seed economy")
	legacy_tree = world._lifecycles[0]
	legacy_tree.drop_timer = 0.01
	world._advance_lifecycles(0.02)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 0 and legacy_tree.drops.size() == 3, "old inventory and excess drops are preserved without adding seeds")
	world.queue_free()
	await process_frame

	var malformed := GardenSave.read(PATH).duplicate(true)
	malformed["pickups"][0]["plant"] = 99999
	var primary_before := FileAccess.get_file_as_bytes(PATH)
	var backup_before := FileAccess.get_file_as_bytes(PATH + ".backup")
	_check(not GardenSave.write(PATH, malformed), "a save the reader would reject is refused")
	_check(FileAccess.get_file_as_bytes(PATH) == primary_before, "a rejected write leaves the primary intact")
	_check(FileAccess.get_file_as_bytes(PATH + ".backup") == backup_before, "a rejected write leaves the backup intact")
	_check(not FileAccess.file_exists(PATH + ".new"), "a rejected candidate is discarded")
	var invalid_file := FileAccess.open(PATH, FileAccess.WRITE)
	invalid_file.store_string(JSON.stringify(malformed))
	invalid_file.close()
	_check(JSON.stringify(GardenSave.read(PATH)) == before, "invalid nested data falls back to the backup")
	_check(not GardenSave.primary_is_valid(PATH), "recovery can be reported to the player")
	world = _open_world()
	world._save_path = PATH
	world._open_garden()
	_check(world._is_saving and "backup" in world._message.text, "opening a backup warns the player")
	world._is_saving = false
	world.queue_free()
	await process_frame
	_check(GardenSave.write(PATH, GardenSave.read(PATH)), "a recovered garden can be saved")
	_check(FileAccess.file_exists(PATH + ".damaged"), "the damaged primary is preserved")
	_check(JSON.stringify(GardenSave.read(PATH + ".backup")) == before, "saving after recovery preserves the good backup")
	var invalid_web := GardenSave.read(PATH).duplicate(true)
	invalid_web["web"]["threads"].append([99999, 0])
	_check(not GardenSave.valid(invalid_web), "invalid web references are rejected before restoration")
	var invalid_history := GardenSave.read(PATH).duplicate(true)
	invalid_history["web"]["loops"][0]["grove_history"] = [[0, 1, 2], [0, 1, 2, 99999]]
	_check(not GardenSave.valid(invalid_history), "invalid grove history is rejected before restoration")
	world = _open_world()
	var untouched: String = JSON.stringify(world.capture_garden())
	_check(not world.restore_garden(invalid_web), "invalid garden cannot be restored")
	_check(JSON.stringify(world.capture_garden()) == untouched, "invalid restoration does not change the live garden")
	world._is_saving = true
	world._save_path = PATH.path_join("missing/garden.json")
	world._on_new_garden_confirmed()
	_check(world._is_saving and JSON.stringify(world.capture_garden()) == untouched, "new garden does not proceed after a failed write")
	world._is_saving = false
	world.queue_free()
	await process_frame

	var damaged := FileAccess.open(PATH, FileAccess.WRITE)
	damaged.store_string("{ not a garden")
	damaged.close()
	_check(JSON.stringify(GardenSave.read(PATH)) == before, "the backup replaces a damaged file")
	DirAccess.remove_absolute(PATH + ".backup")
	_check(GardenSave.read(PATH).is_empty(), "a damaged file without backup is not opened")
	_check(GardenSave.set_aside(PATH, "unreadable"), "a damaged file can be put aside")
	_check(not GardenSave.exists(PATH) and FileAccess.file_exists("user://saving_test_unreadable.json"), "a damaged file is kept, not deleted")
	_remove_files()

	if failures.is_empty():
		print("Saving tests passed.")
		quit(0)
	else:
		print("%d saving test(s) failed." % failures.size())
		quit(1)
