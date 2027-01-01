extends SceneTree

const WingPattern := preload("res://creatures/wing_pattern.gd")

var failures: Array[String] = []


func _initialize() -> void:
	create_timer(30.0).timeout.connect(func(): push_error("Lanternwing test timed out."); quit(1))
	call_deferred("_run")


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _open_world() -> Node:
	var world: Node = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	world._walking_seeds.set_physics_process(false)
	world._lanternwings.set_physics_process(false)
	world.get_node("Weather").set_process(false)
	return world


func _plant(world: Node, spot: Vector2, type: int) -> SacredPlant:
	world.get_node("Fairy").global_position = spot + Vector2(0, 60)
	world.inventory.set_count(type, 1)
	world._try_plant(spot, type)
	world._advance_lifecycles(world.growth_duration)
	return world._placements[-1]


func _fly(world: Node, seconds: float) -> void:
	for step in range(int(seconds * 10.0)):
		world._lanternwings._physics_process(0.1)


func _test_moth_rest() -> void:
	var world := _open_world()
	await physics_frame
	var creatures: Node2D = world._lanternwings
	var flowers: Array[SacredPlant] = []
	for index in range(6):
		var flower := _plant(world, Vector2(150 + index * 100, 150), ResourcePickup.ResourceType.FLOWER_SEED)
		flower.set_process(false)
		flowers.append(flower)
	var moth: Node2D = creatures.add_moth(Vector2(150, 100), Vector2(150, 100), WingPattern.numbers(0, [], 0, 0), true)
	flowers[0].charge = 1.0
	flowers[0]._process(1.0)
	var charged_save: Dictionary = world.capture_garden()
	_check(is_equal_approx(charged_save["plants"][1]["moth_rest_left"], 300.0), "saving an energised flower preserves a full rest if its light disappears on reopening")
	flowers[0].charge = 0.0
	_check(is_equal_approx(flowers[0].moth_rest_left, 300.0), "a flower rests for five minutes after its charge fades")
	flowers[0]._process(0.5)
	flowers[0]._process(0.5)
	_check(is_equal_approx(flowers[0].moth_rest_left, 300.0), "the five-minute rest starts after the flower finishes returning to normal")
	_check(not creatures._wants(moth, flowers[0]) and creatures._wants(moth, flowers[1]), "moths avoid a resting flower but can visit its neighbour")
	moth.errand = flowers[0]
	creatures._physics_process(0.1)
	_check(moth.errand != flowers[0] and flowers[0].carried_light == 0.0, "a moth abandons a delivery to a resting flower")
	flowers[1].carried_light = creatures.CARRIED_LIGHT
	world._web.spread_charge()
	_check(is_equal_approx(flowers[1].charge, creatures.CARRIED_LIGHT) and flowers[0].charge == 0.0 and flowers[2].charge == 0.0, "moth light energises only its destination, not linked flowers")
	moth.carrying = false
	_check(not creatures._wants(moth, flowers[1]), "moths do not sip light left by another moth")
	moth.carrying = true
	flowers[1].carried_light = 0.0
	world._web.spread_charge()
	var tree: SanctuaryTree = world.get_node("Tree")
	tree.global_position = flowers[0].global_position + Vector2(0, 40)
	tree.awaken()
	tree.charge = 1.0
	world._web.spread_charge()
	_check(flowers[0].charge > 0.05 and flowers[1].charge > 0.05, "lightning still energises resting flowers and spreads through threads")
	tree.charge = 0.0
	world._web.spread_charge()
	for index in range(1, flowers.size()):
		flowers[index].moth_rest_left = 0.0
	flowers[0]._process(120.0)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(saved) and is_equal_approx(saved["plants"][1]["moth_rest_left"], 180.0), "the remaining rest is saved")
	var invalid := saved.duplicate(true)
	invalid["plants"][1]["moth_rest_left"] = -1.0
	_check(not GardenSave.valid(invalid), "a negative flower rest is rejected")
	invalid["plants"][1]["moth_rest_left"] = 301.0
	_check(not GardenSave.valid(invalid), "a flower rest longer than five minutes is rejected")
	var old := saved.duplicate(true)
	for entry in old["plants"]:
		entry.erase("moth_rest_left")
	_check(GardenSave.valid(old), "gardens saved before flower rests remain valid")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(saved), "a garden with a resting flower reopens")
	var restored: SacredPlant = world._lifecycles[1].plant
	restored.set_process(false)
	_check(is_equal_approx(restored.moth_rest_left, 180.0), "the flower keeps its remaining rest after reopening")
	restored.charge = 1.0
	_check(restored.charge > 0.05, "lightning can energise a resting flower")
	restored.charge = 0.0
	_check(is_equal_approx(restored.moth_rest_left, 300.0), "a new charge starts a fresh rest when it fades")
	restored._process(300.0)
	creatures = world._lanternwings
	moth = creatures.moths[0]
	_check(creatures._wants(moth, restored), "moths may return after the full rest")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(old) and is_zero_approx(world._lifecycles[1].plant.moth_rest_left), "older gardens reopen without an invented rest")
	world.queue_free()
	await process_frame


func _test_flock_rest() -> void:
	var world := _open_world()
	await physics_frame
	var creatures: Node2D = world._lanternwings
	var lonely: SanctuaryTree = world.get_node("Tree")
	lonely.global_position = Vector2(150, 160)
	var grove: SanctuaryTree = world.tree_scene.instantiate()
	grove.position = Vector2(600, 160)
	world.add_child(grove)
	var neighbour: SanctuaryTree = world.tree_scene.instantiate()
	neighbour.position = Vector2(700, 160)
	world.add_child(neighbour)
	var wings := WingPattern.numbers(0, [], 0, 0)
	var first: Node2D = creatures.add_moth(Vector2(150, 150), Vector2(150, 150), wings)
	var second: Node2D = creatures.add_moth(Vector2(150, 150), Vector2(150, 150), wings)
	var flock = creatures._flock
	flock.clock = flock.FLOCK_AWAKE
	flock.advance(0.0)
	_check(flock.roost == grove, "the flock prefers a grove over a nearer lone tree")
	flock.settle(first, 0, 30.0)
	flock.update_glow()
	_check(first.resting and first.global_position.distance_to(grove.global_position) < 50.0, "a moth rests near the trunk")
	_check(flock._halo == null or not flock._halo.visible, "one resting moth does not produce a group halo")
	flock.settle(second, 1, 30.0)
	flock.update_glow()
	_check(second.resting and flock._halo != null and flock._halo.visible, "two settled moths in a grove share a soft halo")
	grove.set_lake_framing(true, Vector2(608, 362))
	flock.update_glow()
	_check(not flock._halo.visible, "the halo disappears when the roost becomes lake framing")
	flock.advance(0.0)
	_check(flock.roost == neighbour, "the flock chooses another tree when its roost becomes lake framing")
	grove.set_lake_framing(false, Vector2(608, 362))
	flock.roost = grove
	flock.update_glow()
	second.resting = false
	flock.update_glow()
	_check(not flock._halo.visible, "the halo disappears when fewer than two moths remain")
	second.resting = true
	flock.update_glow()
	neighbour.queue_free()
	flock.update_glow()
	_check(not flock._halo.visible, "the halo disappears if the grove becomes a lone tree")
	flock.advance(89.0)
	_check(flock.roost == grove, "the flock stays in its rest window for at least 89 seconds")
	flock.advance(1.0)
	flock.update_glow()
	_check(flock.roost == null and not flock._halo.visible, "the 90-second rest ends and the halo disappears")
	first.global_position = lonely.global_position
	second.global_position = lonely.global_position
	flock.clock = flock.FLOCK_AWAKE
	flock.advance(0.0)
	_check(flock.roost == lonely, "without a grove the flock falls back to the nearest mature tree")
	flock.settle(first, 0, 30.0)
	flock.settle(second, 1, 30.0)
	flock.update_glow()
	_check(not flock._halo.visible, "resting beside a lone tree does not create a grove halo")
	world.queue_free()
	await process_frame


func _run() -> void:
	await _test_moth_rest()
	await _test_flock_rest()
	var world := _open_world()
	await physics_frame
	var flower := _plant(world, Vector2(200, 160), ResourcePickup.ResourceType.FLOWER_SEED)
	var walking: WalkingSeeds = world._walking_seeds
	var creatures: Node2D = world._lanternwings
	var weather: Weather = world.get_node("Weather")
	var tree: SanctuaryTree = world.get_node("Tree")
	tree.awaken()
	var ring: Node2D = walking.add_ring(flower)
	world.inventory.set_count(ResourcePickup.ResourceType.TWILIGHT_DEW, 4)
	world.get_node("Fairy").global_position = Vector2(200, 220)
	world._try_use_dew(flower.global_position)
	_check(not ring.gift and world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 4, "a ring the sky has not answered takes no gift")
	world._rewards.ring_struck(ring)
	_check(ring.strength == 1 and ring.arches == 0, "ungifted lightning forms an altar without raising an arch")

	for gift in range(3):
		world._try_use_dew(flower.global_position)
		world._try_use_dew(flower.global_position)
		weather._strike()
		_check(
			not ring.gift and ring.arches == gift + 1 and creatures.moths.size() == gift + 1 and not ring.nexus_open,
			"gift %d is struck before any tree, raising an arch and hatching a lanternwing without opening the gateway" % (gift + 1)
		)
	_check(world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 1, "each arch costs one dew")
	_check(creatures.moths[0].wings != creatures.moths[1].wings, "siblings have different wings")
	_check(WingPattern.numbers(flower.seed_type, [], 0, 0) == creatures.moths[0].wings, "the same circle gives the same wings")
	_check(WingPattern.texture(creatures.moths[0].wings).get_image().get_data() == WingPattern.texture(creatures.moths[0].wings).get_image().get_data(), "the same numbers draw the same pattern")
	_check(not ring.nexus_open and is_instance_valid(ring.flower), "three moths and three standing arches still need a later lightning strike")
	world._rewards.ring_struck(ring)
	_check(ring.nexus_open and ring.flower == null, "a later lightning strike opens the gateway and absorbs the altar flower")

	var extra_flower := _plant(world, Vector2(500, 160), ResourcePickup.ResourceType.FLOWER_SEED)
	var extra_ring := walking.add_ring(extra_flower)
	world._rewards.ring_struck(extra_ring)
	world._try_use_dew(extra_ring.global_position + Vector2(30, 0))
	weather._strike()
	_check(extra_ring.arches == 1 and creatures.moths.size() == 4, "a later altar gift can hatch another lanternwing while the nexus stays open")

	# A lone moth carries light from a fed flower to a dark one.
	var dark := _plant(world, Vector2(330, 160), ResourcePickup.ResourceType.FLOWER_SEED)
	flower = _plant(world, Vector2(260, 260), ResourcePickup.ResourceType.FLOWER_SEED)
	var moths: Array = creatures.moths.duplicate()
	creatures.moths = [moths[0]]
	var home: Vector2 = moths[0].global_position
	var farthest := 0.0
	for step in range(15):
		_fly(world, 1.0)
		farthest = maxf(farthest, moths[0].global_position.distance_to(home))
	_check(farthest > 70.0, "without lightning light a lanternwing wanders between flowers")
	flower.charge = 1.0
	_fly(world, 12.0)
	world._web.spread_charge()
	_check(dark.carried_light > 0.0 and dark.charge >= creatures.CARRIED_LIGHT, "a lanternwing lights a dark flower")
	_fly(world, creatures.CARRIED_TIME)
	flower.charge = 0.0
	moths[0].errand = null
	moths[0].carrying = false
	moths[0].pause = 0.0
	creatures.moths = moths
	creatures._flock.clock = creatures._flock.FLOCK_AWAKE
	_fly(world, 15.0)
	var flock_tree: SanctuaryTree = creatures._flock.roost
	_check(flock_tree != null and moths[0].resting and moths[0].global_position.distance_to(flock_tree.global_position) < 50.0, "after a while out, the flock rests together near a trunk")
	creatures._flock.clock = 0.0
	_fly(world, 1.0)
	_check(not moths[0].resting and creatures._flock.roost == null, "then it flies out again")
	creatures.moths = moths

	_check(creatures.cocoons.is_empty(), "no cocoon without a charged tree")
	tree.charge = 1.0
	_fly(world, 40.0)
	_check(creatures.cocoons.size() == 1 and creatures.moths.size() == 1, "three lanternwings spin a cocoon while the fourth keeps flying")
	if creatures.cocoons.is_empty():
		_finish()
		return
	var cocoon: Node2D = creatures.cocoons[0]
	_check(creatures.waking_cocoon() == null, "a new cocoon sleeps until the next storm")

	var spun: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(spun), "a garden with a cocoon and an open gateway can be saved")
	var broken := spun.duplicate(true)
	broken["cocoons"][0]["plant"] = 99
	_check(not GardenSave.valid(broken), "a cocoon on a missing tree is rejected")
	broken = spun.duplicate(true)
	broken["rings"][0]["arches"] = 4
	_check(not GardenSave.valid(broken), "an altar cannot have more than three arches")

	# Removing the tree or gateway returns its remaining special resources.
	var sleeping: Array = cocoon.wings
	world.get_node("Fairy").global_position = tree.global_position + Vector2(0, 50)
	world._try_remove_plant(tree.global_position)
	world._try_remove_plant(tree.global_position)
	_check(
		creatures.cocoons.is_empty() and creatures.moths.size() == 4
		and creatures.moths.any(func(moth: Node2D) -> bool: return moth.wings == sleeping[0]),
		"removing a cocooned tree frees the lanternwings"
	)
	world.get_node("Fairy").global_position = ring.global_position
	var portal_edge := ring.global_position + Vector2(40, 0)
	world._try_remove_plant(portal_edge)
	world._try_remove_plant(portal_edge)
	_check(world.inventory.count(ResourcePickup.ResourceType.FULGURITE) == 1 and ring.is_queued_for_deletion(), "dismantling the gateway returns a Fulgurite")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(spun), "a garden with a cocoon reopens")
	creatures = world._lanternwings
	weather = world.get_node("Weather")
	tree = world.get_node("Tree")
	ring = world._walking_seeds.rings()[0]
	_check(not ring.gift and ring.nexus_open and ring.arches == 3 and creatures.cocoons.size() == 1 and creatures.cocoons[0].tree == tree, "gateway, arches and cocoon survive reopening")
	creatures.storm_started()
	weather._strike()
	_check(creatures.cocoons.is_empty() and creatures.storms.size() == 1, "the next strike wakes a Drizzelknot")
	var storm: Node2D = creatures.storms[0]
	storm._whim.seed = 73
	_check(storm.parents == spun["cocoons"][0]["wings"], "it takes after its three parents")
	var fell_at: Vector2 = storm.global_position
	_fly(world, 6.0)
	_check(storm.global_position == fell_at and storm.is_stretching(), "it climbs out and stretches before roaming")
	var drizzled := false
	for second in range(90):
		_fly(world, 1.0)
		drizzled = drizzled or world._web.grown_flowers().any(func(plant: SacredPlant) -> bool: return plant.drizzled_left > 0.0)
	_check(drizzled, "then it floats to a flower and drizzles on it")
	var flowers: Array[SacredPlant] = world._web.grown_flowers()
	for plant in flowers:
		plant.drizzled_left = 20.0
	var roost := Vector2(260, 100)
	world.get_node("Fairy").global_position = roost - Vector2(-60, 10)
	storm._dawdle_left = 0.0
	var fastest := 0.0
	for step in range(600):
		var before: Vector2 = storm.global_position
		_fly(world, 0.1)
		fastest = maxf(fastest, before.distance_to(storm.global_position) / 0.1)
	_check(storm.global_position.distance_to(roost) <= 90.0, "with every flower recently watered, the Drizzelknot dawdles near the fairy instead of shuttling between them")
	_check(fastest <= storm.SPEED * 1.1, "it drifts calmly, never faster than its gentle pace")
	_check(flowers.all(func(plant: SacredPlant) -> bool: return plant.drizzled_left == 20.0), "the Drizzelknot does not restart rain on flowers it just watered")
	flowers[0].drizzled_left = 0.0
	_fly(world, 40.0)
	_check(flowers[0].drizzled_left > 0.0 and flowers[1].drizzled_left == 20.0, "the Drizzelknot returns once a flower dries")
	var old: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	old["mothmen"] = [{"spot": old["storms"][0]["spot"], "wings": old["storms"][0]["parents"][0]}]
	old.erase("storms")
	_check(GardenSave.valid(old), "a garden with the earlier mothman still loads")
	var hatched: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	world.queue_free()
	await process_frame
	world = _open_world()
	await physics_frame
	_check(world.restore_garden(hatched) and world._lanternwings.storms.size() == 1 and world._lanternwings.moths.size() == 4, "the Drizzelknot and all lanternwings survive reopening")
	world._ending.record(world._web.grown_flowers())
	world._ending.show_moment()
	world._ending.show_book()
	await world._ending.make_postcard()
	_check(world._ending.is_open() and world.get_node("Interface").visible, "the book and postcard open and give the garden back")
	creatures = world._lanternwings
	weather = world.get_node("Weather")
	tree = world.get_node("Tree")
	ring = world._walking_seeds.rings()[0]
	world.fairy.global_position = ring.global_position
	world.inventory.set_count(ResourcePickup.ResourceType.TWILIGHT_DEW, 4)
	world._try_use_dew(ring.global_position)
	_check(ring.nexus_open and not ring.gift and world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 4, "an open gateway refuses further dew without spending it")
	tree.charge = 1.0
	_fly(world, 40.0)
	_check(creatures.storms.size() == 1 and creatures.cocoons.is_empty() and creatures.moths.size() == 4, "a living Drizzelknot leaves the flock free to fly")

	var released_moth: Node2D = creatures.moths[0]
	world.fairy.global_position = released_moth.global_position
	world._try_remove_plant(released_moth.global_position)
	_check(released_moth.is_queued_for_deletion() and world.capture_garden()["lanternwings"].size() == 3, "Remove releases the clicked moth and leaves it out of the save")
	storm = creatures.storms[0]
	world.fairy.global_position = storm.global_position + Vector2(400, 0)
	world._try_remove_plant(storm.body_position())
	_check(creatures.storms.size() == 1, "Remove cannot release a cloud outside the fairy's reach")
	world.fairy.global_position = storm.global_position
	world._try_remove_plant(storm.body_position())
	_check(creatures.storms.size() == 1 and not storm.is_queued_for_deletion(), "the first click on a cloud only asks, so a stray click keeps it")
	world._try_remove_plant(storm.body_position())
	_check(storm.is_queued_for_deletion() and world.capture_garden()["storms"].is_empty(), "Remove hits the cloud body and leaves the cloud out of the save")
	tree.charge = 1.0
	_fly(world, 45.0)
	_check(creatures.cocoons.size() == 1 and creatures.moths.is_empty(), "once the cloud leaves, three moths spin a new cocoon")
	creatures.storm_started()
	weather._strike()
	_check(creatures.storms.size() == 1 and creatures.cocoons.is_empty() and creatures.moths.size() == 3, "a replacement hatches and its three parents return to the flock")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_plant(world, Vector2(180, 160), ResourcePickup.ResourceType.FLOWER_SEED)
	_plant(world, Vector2(260, 160), ResourcePickup.ResourceType.FLOWER_SEED)
	_plant(world, Vector2(220, 100), ResourcePickup.ResourceType.MOON_SEED)
	world._pending_rewards.clear()
	world._rewards.gather_dew()
	world._rewards.gather_dew()
	_check(world._pending_rewards.size() == 1 and world._pending_rewards[0][0] == ResourcePickup.ResourceType.TWILIGHT_DEW, "a mixed triangle gathers one dew after a storm, not a pile")
	world.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	if failures.is_empty():
		print("Lanternwing tests passed.")
		quit(0)
	else:
		print("%d lanternwing test(s) failed." % failures.size())
		quit(1)
