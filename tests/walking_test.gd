extends SceneTree

const Walker := preload("res://seeds/walker.gd")
const SeedRing := preload("res://seeds/seed_ring.gd")

var failures: Array[String] = []


func _initialize() -> void:
	create_timer(30.0).timeout.connect(func(): push_error("Walking test timed out."); quit(1))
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
	return world


func _test_forest_critters() -> void:
	var world := _open_world()
	var forest: Node2D = world.get_node("Pond/ForestLake")
	var critters: Node2D = forest._critters
	var pond: PondLife = world.get_node("Pond/PondLife")
	forest.set_process(false)
	critters.set_process(false)
	for spot in [Vector2(350, 350), Vector2(866, 350)]:
		var tree: SanctuaryTree = world.tree_scene.instantiate()
		tree.position = spot
		world.add_child(tree)
	forest._process(3.0)
	critters._process(0.1)
	_check(not critters._was_active, "pond creatures stay hidden while the pond sleeps")
	pond.wake(0.0, true)
	critters._process(0.1)
	_check(critters._was_active and critters._wait >= 19.9 and critters._wait <= 40.0, "an awake pond and two nearby trees invite creatures after a 20-40 second wait")
	critters._wait = 0.0
	critters._process(0.1)
	_check(critters._antic == critters.Antic.FROG, "the frog begins one antic")
	critters._process(critters.ANTIC_DURATION)
	_check(critters._antic == critters.Antic.NONE and not critters._frog_present and critters._wait >= 20.0 and critters._wait <= 40.0, "the frog leaves and the next antic waits")
	critters._wait = 0.0
	critters._process(0.1)
	_check(critters._antic == critters.Antic.FISH, "the fish takes the next turn")
	pond.sleep()
	critters._process(0.1)
	_check(not critters._was_active and critters._antic == critters.Antic.NONE and critters._frog_present, "sleeping stops an antic and resets the frog")
	pond.wake(0.0, true)
	forest._near_trees.pop_back()
	critters._process(0.1)
	_check(not critters._was_active, "one nearby tree is not enough for pond creatures")
	world.queue_free()
	await process_frame


func _add_walker(world: Node, spot: Vector2) -> ResourcePickup:
	var walker: ResourcePickup = world._create_pickup(ResourcePickup.ResourceType.FLOWER_SEED)
	world.add_child(walker)
	walker.global_position = spot
	world._walking_seeds.start(walker)
	return walker


func _visit(walking: WalkingSeeds, walker: ResourcePickup, flower: SacredPlant) -> void:
	walking._arrive_at_flower(walker, walking._walkers[walker], flower)


func _test_rings() -> void:
	var world := _open_world()
	await physics_frame
	world.get_node("Fairy").global_position = Vector2(200, 200)
	world._try_plant(Vector2(200, 100), ResourcePickup.ResourceType.FLOWER_SEED)
	world._advance_lifecycles(world.growth_duration)
	var flower: SacredPlant = world._placements[0]
	flower.charge = 1.0
	var walking: WalkingSeeds = world._walking_seeds
	var members: Array[ResourcePickup] = []
	for spot in [Vector2(181, 100), Vector2(219, 100), Vector2(200, 119)]:
		members.append(_add_walker(world, spot))
	await physics_frame
	for member in members:
		_visit(walking, member, flower)
	var ring: Node2D = walking.ring_at(flower)
	_check(ring != null and walking._gatherings.is_empty() and members.all(func(member: ResourcePickup) -> bool: return walking.ring_of(member) == ring), "a third seed turns the circle into a ring")
	if ring == null:
		world.queue_free()
		return
	flower.charge = 0.0
	walking.storm_passed()
	walking.storm_passed()
	walking._physics_process(60.0)
	_check(walking.ring_at(flower) == ring, "a ring outlasts the flower's charge and two storms")
	walking.storm_passed()
	_check(walking.ring_at(flower) == null and members.all(func(member: ResourcePickup) -> bool: return walking.ring_of(member) == null and is_instance_valid(member)), "an unstruck ring releases its seeds after the third storm")
	await process_frame

	flower.charge = 1.0
	for member in members:
		member.global_position = flower.global_position + Vector2(0, 19)
		walking._walkers[member].visited.clear()
		_visit(walking, member, flower)
	ring = walking.ring_at(flower)
	var outsider := _add_walker(world, Vector2(150, 130))
	walking.startle(flower.global_position + Vector2(0, -60))
	_check(walking._walkers[outsider].state == Walker.State.FLEEING and walking._walkers[members[0]].state != Walker.State.FLEEING, "ring seeds ignore lightning elsewhere while other walkers flee")

	var weather: Weather = world.get_node("Weather")
	var struck: Array = []
	weather.ring_struck.connect(func(target: Node2D) -> void: struck.append(target))
	weather._strike()
	_check(struck == [ring], "lightning can choose a seed ring")
	_check(members.all(func(member: ResourcePickup) -> bool: return walking._walkers[member].state == Walker.State.FLEEING) and ring.strength == 0, "a struck ring scatters its seeds")
	var struck_save: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(struck_save) and struck_save["rings"][0]["answer_pending"], "a strike stays pending in the save until its seeds come back")
	world.inventory.set_count(ResourcePickup.ResourceType.TWILIGHT_DEW, 1)
	world._try_use_dew(flower.global_position)
	struck_save = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(ring.gift and GardenSave.valid(struck_save), "a gift left before the seeds return can be saved")
	var unstruck := struck_save.duplicate(true)
	unstruck["rings"][0]["answer_pending"] = false
	_check(not GardenSave.valid(unstruck), "an unstruck ring cannot hold dew")
	var answers: Array = []
	walking.gods_answered.connect(func(_target: Node2D) -> void: answers.append(true))
	var farthest := 0.0
	for index in range(300):
		walking._physics_process(0.1)
		farthest = maxf(farthest, members[0].global_position.distance_to(flower.global_position))
		if not ring.answer_pending:
			break
	_check(farthest > 50.0 and answers.size() == 1 and ring.strength == 1, "frightened seeds run, return and strengthen the altar once")
	for index in range(6):
		walking.storm_passed()
	for member in members:
		world._on_seed_fairy_entered_pickup(member)
	walking._physics_process(0.1)
	_check(members.all(func(member: ResourcePickup) -> bool: return member.is_queued_for_deletion()) and walking.ring_at(flower) == ring, "ring seeds are collectible and the altar stays behind")
	var tree: SanctuaryTree = world.get_node("Tree")
	tree.undergrowth.sense([], [], func(_spot: Vector2) -> bool: return false)
	tree.undergrowth.spread = 1.0
	var hideouts: Array[Vector2] = walking._hideouts(tree.global_position + Vector2(0, 60))
	_check(not hideouts.is_empty() and hideouts.all(func(spot: Vector2) -> bool: return spot.distance_to(tree.global_position) < 140.0), "grown undergrowth offers hiding places")
	var broken := struck_save.duplicate(true)
	broken["rings"][0]["plant"] = 99
	_check(not GardenSave.valid(broken), "a ring around a missing flower is rejected")
	broken = struck_save.duplicate(true)
	broken["rings"] = []
	_check(not GardenSave.valid(broken), "a seed cannot belong to a missing ring")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(struck_save), "a garden with an altar reopens")
	walking = world._walking_seeds
	var restored: Array = walking.rings()
	_check(restored.size() == 1 and restored[0].answer_pending and walking._ring_members(restored[0]) == 3, "the altar and its seeds survive reopening")
	_check(restored[0].gift and world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 0, "the pending gift is still on the altar after reopening")
	flower = restored[0].flower
	var flower_seeds_before: int = world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED)
	world.get_node("Fairy").global_position = flower.global_position
	world._try_remove_plant(flower.global_position)
	world._try_remove_plant(flower.global_position)
	walking._physics_process(0.1)
	var detached_ring: SeedRing = walking.rings()[0]
	_check(detached_ring.anchor_detached and detached_ring.flower == null and walking._ring_members(detached_ring) == 3, "removing the altar flower leaves the altar and ring seeds")
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == flower_seeds_before + 1, "removing the altar flower returns its seed exactly once")
	_check(world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 1, "removing the flower returns the pending gift once")
	var detached_save: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(detached_save) and detached_save["rings"][0]["plant"] == -1, "a flowerless altar can be saved")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(detached_save), "a flowerless altar reopens")
	await physics_frame
	walking = world._walking_seeds
	var altar: SeedRing = walking.rings()[0]
	_check(altar.flower == null and walking._ring_members(altar) == 3, "the detached altar and its devoted seeds survive reopening")
	world.get_node("Fairy").global_position = altar.global_position
	world.inventory.set_count(ResourcePickup.ResourceType.TWILIGHT_DEW, 1)
	world._try_use_dew(altar.global_position)
	var seeds_before_dismantling: int = world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED)
	var altar_edge := altar.global_position + Vector2(30, 0)
	world._try_remove_plant(altar_edge)
	world._try_remove_plant(altar_edge)
	_check(walking.rings().is_empty() and walking._ring_members(altar) == 0, "removing the altar returns its ring seeds to inventory")
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == seeds_before_dismantling + 3, "dismantling returns every ring seed")
	_check(world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 1, "dismantling returns dew waiting on the altar")
	world.queue_free()
	await process_frame


func _test_altar_spacing() -> void:
	var world := _open_world()
	await physics_frame
	var walking: WalkingSeeds = world._walking_seeds
	var first := world.plant_scene.instantiate() as SacredPlant
	first.is_mature = true
	first.charge = 1.0
	world.add_child(first)
	first.global_position = Vector2(200, 100)
	var altar := walking.add_ring(first, SeedRing.STORMS_TO_WAIT, 1)
	var blocked := []
	walking.altar_spacing_blocked.connect(func(flower: SacredPlant) -> void: blocked.append(flower))

	for distance in [215.0, 216.0]:
		var flower := world.plant_scene.instantiate() as SacredPlant
		flower.is_mature = true
		flower.charge = 1.0
		world.add_child(flower)
		flower.global_position = altar.global_position + Vector2(distance, 0)
		for index in range(3):
			var member := _add_walker(world, flower.global_position)
			walking._arrive_at_flower(member, walking._walkers[member], flower)
		if distance < SeedRing.MIN_ALTAR_DISTANCE:
			_check(walking.ring_at(flower) == null and blocked == [flower], "a nearby gathering cannot form another altar")
		else:
			_check(walking.ring_at(flower) != null, "altars can form once they are spaced far enough apart")
	world.queue_free()
	await process_frame


func _test_altar_limit() -> void:
	var world := _open_world()
	await physics_frame
	var walking: WalkingSeeds = world._walking_seeds
	for spot in [Vector2(100, 100), Vector2(400, 100), Vector2(700, 100)]:
		var flower := world.plant_scene.instantiate() as SacredPlant
		flower.is_mature = true
		world.add_child(flower)
		flower.global_position = spot
		walking.add_ring(flower, SeedRing.STORMS_TO_WAIT, 1)
	var waiting_flower := world.plant_scene.instantiate() as SacredPlant
	waiting_flower.is_mature = true
	world.add_child(waiting_flower)
	waiting_flower.global_position = Vector2(1000, 100)
	var waiting_ring := walking.add_ring(waiting_flower)
	var members: Array[ResourcePickup] = []
	for index in range(3):
		var member := _add_walker(world, waiting_ring.global_position)
		walking.join_ring(member, waiting_ring)
		members.append(member)

	world._rewards.ring_struck(waiting_ring)
	_check(
		walking.altar_count() == 3 and waiting_ring.strength == 0 and not waiting_ring.answer_pending
		and members.all(func(member: ResourcePickup) -> bool: return is_instance_valid(member) and walking.ring_of(member) == waiting_ring),
		"when three altars exist, lightning leaves new seed rings circling without answering them"
	)
	for storm in range(3):
		walking.storm_passed()
	_check(waiting_ring.is_queued_for_deletion() and members.all(func(member: ResourcePickup) -> bool: return is_instance_valid(member)), "an ignored seed ring releases its seeds safely after three storms")
	world.queue_free()
	await process_frame


func _return_ring_seeds(walking: WalkingSeeds, ring: SeedRing) -> void:
	for pickup in walking._walkers:
		if walking.ring_of(pickup) == ring:
			var walker: Walker = walking._walkers[pickup]
			walker.state = Walker.State.GATHERED
			walker.path.clear()
			pickup.global_position = ring.global_position
	walking._physics_process(0.1)


func _answer_ring(world: Node, walking: WalkingSeeds, ring: SeedRing, with_gift: bool = false) -> void:
	if with_gift:
		ring.gift = true
	world._rewards.ring_struck(ring)
	_return_ring_seeds(walking, ring)


func _test_nexus() -> void:
	var world := _open_world()
	await physics_frame
	var flower := world.plant_scene.instantiate() as SacredPlant
	flower.is_mature = true
	world.add_child(flower)
	flower.global_position = Vector2(300, 180)
	world._register_plant(flower, flower.seed_type, false)
	world._placements.append(flower)
	world._web.add_flower(flower)
	for spot in [Vector2(360, 180), Vector2(330, 230)]:
		var neighbour := world.plant_scene.instantiate() as SacredPlant
		neighbour.is_mature = true
		world.add_child(neighbour)
		neighbour.global_position = spot
		world._register_plant(neighbour, neighbour.seed_type, false)
		world._placements.append(neighbour)
		world._web.add_flower(neighbour)
	var walking: WalkingSeeds = world._walking_seeds
	var ring := walking.add_ring(flower)
	var members: Array[ResourcePickup] = []
	for index in range(3):
		var member := _add_walker(world, ring.global_position)
		walking.join_ring(member, ring)
		members.append(member)

	_answer_ring(world, walking, ring)
	_check(ring.strength == 1 and ring.arches == 0, "the first ungifted strike forms the lasting altar")
	_answer_ring(world, walking, ring)
	_check(ring.strength == 1 and ring.arches == 0, "later ungifted lightning does not advance the altar")
	_answer_ring(world, walking, ring, true)
	_check(ring.strength == 2 and ring.arches == 1, "a dew-backed answer grows the altar and raises its first arch")
	_answer_ring(world, walking, ring)
	_check(ring.strength == 2 and ring.arches == 1, "ungifted lightning between gifts makes no progress")

	ring.gift = true
	world._rewards.ring_struck(ring)
	var gifted_pending_save: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(
		ring.answer_pending and ring.answer_gifted and not ring.gift
		and gifted_pending_save["rings"][0]["answer_gifted"] and GardenSave.valid(gifted_pending_save),
		"a pending gift-backed strike is saved with its answer state"
	)
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(gifted_pending_save), "a pending gift-backed strike reopens")
	walking = world._walking_seeds
	ring = walking.rings()[0]
	_check(ring.answer_pending and ring.answer_gifted, "the restored seeds remember that dew backed the pending strike")
	_return_ring_seeds(walking, ring)
	_check(ring.strength == 3 and ring.arches == 2, "the restored gift-backed answer advances the altar")
	_answer_ring(world, walking, ring, true)
	_check(ring.strength == 3 and ring.arches == 3 and not ring.nexus_open, "the third dew gift completes all three arches but does not open the gateway")
	_answer_ring(world, walking, ring)
	_check(ring.nexus_open and ring.answered_strikes == 4 and ring.anchor_detached and ring.flower == null, "the fourth answered strike opens the gateway and absorbs the flower")
	_check(not world._web._formation_echoes.is_empty(), "absorbing the centre flower preserves its previous flower network as a quiet echo")
	_check(world._web.linked_members(ring).size() == 2 and world._web.loops.is_empty(), "away from the pond the nexus keeps both links but cannot sustain a sigil")

	var second_flower := world.plant_scene.instantiate() as SacredPlant
	second_flower.is_mature = true
	world.add_child(second_flower)
	second_flower.global_position = Vector2(560, 180)
	world._register_plant(second_flower, second_flower.seed_type, false)
	world._web.add_flower(second_flower)
	world._placements.append(second_flower)
	var waiting_ring := walking.add_ring(second_flower)
	waiting_ring.strength = 3
	waiting_ring.answered_strikes = 3
	waiting_ring.arches = 3
	walking.strike_ring(waiting_ring)
	_check(waiting_ring.strength == 3 and waiting_ring.answered_strikes == 3 and not waiting_ring.nexus_open, "a second altar stays at three stages while the territory nexus exists")
	var dew_before: int = world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW)
	world.inventory.set_count(ResourcePickup.ResourceType.TWILIGHT_DEW, dew_before + 1)
	world._try_use_dew(ring.global_position)
	_check(world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == dew_before + 1 and not ring.gift, "an open gateway refuses dew without consuming it")

	var opened_save: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(opened_save), "an open gateway with ring seeds can be saved")
	var false_sigil := opened_save.duplicate(true)
	false_sigil.web.loops.append({"is_sigil": true, "flowers": [1, 2, opened_save.plants.size()]})
	_check(not GardenSave.valid(false_sigil), "even a linked nexus cannot be a sigil flower")
	var closed_endpoint := opened_save.duplicate(true)
	closed_endpoint.web.nexus_ring = 1
	_check(not GardenSave.valid(closed_endpoint), "a closed altar cannot replace a flower in the web")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	# Before gateways conducted, saves held only their visual echoes.
	var legacy := opened_save.duplicate(true)
	legacy.web.erase("nexus_ring")
	legacy.web.threads = legacy.web.threads.filter(func(pair: Array) -> bool:
		return int(pair[0]) < legacy.plants.size() and int(pair[1]) < legacy.plants.size())
	_check(world.restore_garden(legacy) and world._walking_seeds.has_open_nexus(), "a legacy gateway opens without inventing links")
	_check(not world.capture_garden().web.has("nexus_ring"), "a legacy gateway keeps its original web")
	world.queue_free()
	await process_frame
	world = _open_world()
	await physics_frame
	# Old gardens can exceed the visual history limit. The latest trace survives.
	var echoes: Array = opened_save["web"]["echoes"]
	var old_echo: Dictionary = echoes.front().duplicate(true)
	old_echo["path"] = [[1, 1], [2, 2]]
	while echoes.size() <= LightWeb.MAX_FORMATION_ECHOES:
		echoes.push_front(old_echo)
	_check(world.restore_garden(opened_save), "an open gateway reopens")
	var kept: Array = world._web._formation_echoes
	_check(kept.size() == LightWeb.MAX_FORMATION_ECHOES and kept.back()["path"][0] != Vector2.ONE, "reopening retains the newest 128 echoes")
	_check(not world._web._formation_echoes.is_empty(), "the absorbed flower's network echo survives reopening")
	walking = world._walking_seeds
	ring = null
	waiting_ring = null
	for restored_ring in walking.rings():
		if restored_ring.nexus_open:
			ring = restored_ring
		else:
			waiting_ring = restored_ring
	_check(ring.nexus_open and ring.flower == null and walking._ring_members(ring) == 3, "the open gateway and its seeds survive reopening")
	_check(waiting_ring != null and waiting_ring.strength == 3, "the second altar stays closed after reopening")
	world.get_node("Fairy").global_position = ring.global_position
	var seed_count_before: int = world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED)
	var portal_edge := ring.global_position + Vector2(40, 0)
	world._try_remove_plant(portal_edge)
	world._try_remove_plant(portal_edge)
	_check(walking.rings().size() == 1 and world.inventory.count(ResourcePickup.ResourceType.FULGURITE) == 1, "dismantling the gateway returns one Fulgurite and frees the territory")
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == seed_count_before + 3, "dismantling the gateway returns its ring seeds, not the absorbed flower seed")
	walking.strike_ring(waiting_ring)
	_check(waiting_ring.nexus_open and waiting_ring.answered_strikes == 4, "the next lightning after removal opens the waiting altar")
	var second_portal_edge := waiting_ring.global_position + Vector2(40, 0)
	world.get_node("Fairy").global_position = waiting_ring.global_position
	world._try_remove_plant(second_portal_edge)
	world._try_remove_plant(second_portal_edge)
	_check(walking.rings().is_empty() and world.inventory.count(ResourcePickup.ResourceType.FULGURITE) == 2, "a later nexus can open after the first is dismantled")
	var dismantled_save: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(dismantled_save), "the Fulgurite inventory can be saved")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(dismantled_save) and world.inventory.count(ResourcePickup.ResourceType.FULGURITE) == 2, "Fulgurite crystals survive reopening")
	_check(world._fulgurite_count.get_parent().visible and world._fulgurite_count.text == "Fulgurite: 2", "Fulgurite crystals appear in the inventory")
	world.queue_free()
	await process_frame


## Red flowers alone can close the ring around the pond, which teaches seeds to walk.
func _check_lake_ring() -> void:
	var world := _open_world()
	await physics_frame
	var fairy: Node2D = world.get_node("Fairy")
	fairy.global_position = Vector2(150, 150)
	world._try_plant(Vector2(150, 90), ResourcePickup.ResourceType.FLOWER_SEED)
	world._advance_lifecycles(world.growth_duration)
	var state = world._lifecycles[-1]
	_check(world._try_spawn_pickup(ResourcePickup.ResourceType.FLOWER_SEED, Vector2(150, 90), 40.0) != null, "a loose seed lies by the flower")
	state.drops.append(world.get_tree().get_nodes_in_group("resource_pickups")[-1])
	var loose: ResourcePickup = state.drops[-1]
	_check(not world.seeds_walk and not loose.walking, "seeds lie still before the lake ring")
	for index in range(14):
		var spot := Vector2(608, 362) + Vector2.from_angle(TAU * index / 14.0) * Vector2(250, 112)
		world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
		fairy.global_position = spot + Vector2(0, 45 if spot.y > 362.0 else -45)
		await physics_frame
		await physics_frame
		world._try_plant(spot, ResourcePickup.ResourceType.FLOWER_SEED)
		world._advance_lifecycles(world.growth_duration)
	_check(world._web.pond_is_encircled, "fourteen red flowers close the ring around the pond (%d planted)" % (world._placements.size() - 1))
	_check(world.seeds_walk and loose.walking, "the lake ring wakes even the seeds already on the ground")
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 12)
	world._on_walking_seed_delivered(loose)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 13, "a full store still keeps a delivered seed")
	world.queue_free()
	await process_frame


func _run() -> void:
	await _test_forest_critters()
	var world := _open_world()
	await physics_frame
	var fairy: Node2D = world.get_node("Fairy")
	var around_pond: PackedVector2Array = world._walking_seeds._paths.route(Vector2(350, 362), Vector2(860, 362))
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
	world.seeds_walk = true
	world._ripen_seed(state)
	world._advance_lifecycles(0.0)
	var seed: ResourcePickup = state.drops[0]
	_check(seed.walking and seed.get_parent() == world, "ripe seed starts walking independently")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(saved), "a walking seed produces a valid save")
	# A garden from the time of the seed spell had a charm on the flower and no unlock.
	var legacy := saved.duplicate(true)
	legacy.erase("seeds_walk")
	legacy["afterglow"] = 3
	for plant in legacy["plants"]:
		if int(plant["type"]) == ResourcePickup.ResourceType.FLOWER_SEED:
			plant["walking_charm"] = true
	legacy["pending_gifts"].append({"type": ResourcePickup.ResourceType.RETIRED_AFTERGLOW, "spot": [300.0, 300.0]})
	_check(GardenSave.valid(legacy), "a garden saved with the seed spell is still valid")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(legacy) and world.seeds_walk and world._pending_rewards.is_empty(), "an older garden keeps its walking seeds and drops retired sparks")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	_check(world.restore_garden(saved), "walking seed garden reopens")
	state = world._lifecycles[-1]
	flower = state.plant
	seed = state.drops[0]
	_check(world.seeds_walk and seed.walking, "the unlock and the walking seed survive reopening")
	flower.charge = 1.0
	flower._process(3.0)
	_check(is_equal_approx(flower._shown_charge, 1.0), "tree energy visibly develops the flower")
	world._walking_seeds._physics_process(0.1)
	_check(world._walking_seeds._walkers[seed].target == flower, "charged flower attracts a nearby walking seed")
	flower.charge = 0.0
	flower._process(3.0)
	_check(is_zero_approx(flower._shown_charge), "flower returns to its normal form when energy fades")
	world._walking_seeds._physics_process(0.1)
	_check(world._walking_seeds._walkers[seed].target == null, "seed resumes delivery when attraction fades")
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

	await _check_lake_ring()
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
	await physics_frame
	fairy = world.get_node("Fairy")
	fairy.global_position = Vector2(200, 200)
	world._try_plant(Vector2(200, 100), ResourcePickup.ResourceType.FLOWER_SEED)
	world._try_plant(Vector2(280, 100), ResourcePickup.ResourceType.FLOWER_SEED)
	world._advance_lifecycles(world.growth_duration)
	flower = world._placements[0]
	var other_flower: SacredPlant = world._placements[1]
	flower.charge = 1.0
	other_flower.charge = 1.0
	var walkers: Array[ResourcePickup] = []
	for spot in [Vector2(185, 115), Vector2(215, 115), Vector2(255, 115)]:
		var walker: ResourcePickup = world._create_pickup(ResourcePickup.ResourceType.FLOWER_SEED)
		world.add_child(walker)
		walker.global_position = spot
		world._walking_seeds.start(walker)
		walkers.append(walker)
	var walking: WalkingSeeds = world._walking_seeds
	var first: Walker = walking._walkers[walkers[0]]
	var second: Walker = walking._walkers[walkers[1]]
	var third: Walker = walking._walkers[walkers[2]]
	walking._arrive_at_flower(walkers[0], first, flower)
	_check(walking._gatherings.is_empty(), "one seed visiting a flower does not create a gathering")
	walking._arrive_at_flower(walkers[1], second, flower)
	_check(walking._gatherings.has(flower) and first.flower == flower and second.flower == flower and second.state == Walker.State.GATHERED, "two overlapping visits form a gathering")
	walking._arrive_at_flower(walkers[2], third, other_flower)
	walking._physics_process(0.1)
	_check(third.target == flower and third.state == Walker.State.TRAVELLING, "a nearby gathering attracts a waiting seed away from another flower")
	var gathered_save: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(gathered_save), "gathered seeds save as ordinary walking pickups")
	walking._physics_process(WalkingSeeds.GATHERING_DURATION + 0.1)
	_check(walking._gatherings.is_empty() and first.state == Walker.State.TRAVELLING and second.state == Walker.State.TRAVELLING, "a temporary gathering releases its seeds")
	walking._arrive_at_flower(walkers[0], first, flower)
	walking._arrive_at_flower(walkers[1], second, flower)
	walking.startle(flower.global_position + Vector2(0, -50))
	_check(first.state == Walker.State.FLEEING and first.flower == null, "lightning can startle a seed out of its circle")
	walking._physics_process(0.1)
	_check(walking._gatherings.is_empty(), "a circle ends when all its seeds flee")
	world.queue_free()
	await process_frame
	world = _open_world()
	await physics_frame
	_check(world.restore_garden(gathered_save), "a garden saved during a gathering reopens")
	var restored_walkers: int = world._walking_seeds._walkers.size()
	_check(restored_walkers == 3 and world._walking_seeds._gatherings.is_empty(), "all seeds survive reopening and resume their journeys")
	world.queue_free()
	await process_frame

	await _test_rings()
	await _test_altar_spacing()
	await _test_altar_limit()
	await _test_nexus()

	world = _open_world()
	await physics_frame
	fairy = world.get_node("Fairy")
	fairy.global_position = Vector2(200, 200)
	world._try_plant(Vector2(200, 100), ResourcePickup.ResourceType.FLOWER_SEED)
	world._advance_lifecycles(world.growth_duration)
	flower = world._placements[0]
	flower.charge = 1.0
	walking = world._walking_seeds
	walkers.clear()
	for spot in [Vector2(170, 130), Vector2(230, 130)]:
		var walker: ResourcePickup = world._create_pickup(ResourcePickup.ResourceType.FLOWER_SEED)
		world.add_child(walker)
		walker.global_position = spot
		walking.start(walker)
		walkers.append(walker)
	await physics_frame
	for index in range(120):
		walking._physics_process(0.1)
		if walking._gatherings.has(flower):
			break
	_check(walking._gatherings.has(flower), "walking seeds can actually converge and form a gathering")
	var circle_start: Vector2 = walkers[0].global_position
	for index in range(20):
		walking._physics_process(0.1)
	_check(walkers[0].global_position.distance_to(circle_start) > 1.0, "gathered seeds visibly move around the flower")
	flower.charge = 0.0
	walking._physics_process(0.1)
	_check(walking._gatherings.is_empty() and walking._walkers[walkers[0]].state == Walker.State.TRAVELLING, "fading charge releases a gathering")
	world._on_seed_fairy_entered_pickup(walkers[0])
	_check(walkers[0].is_queued_for_deletion(), "a released seed remains collectible")
	world.queue_free()
	await process_frame

	world = _open_world()
	await physics_frame
	var lightning_tree: SanctuaryTree = world.get_node("Tree")
	lightning_tree.awaken()
	walking = world._walking_seeds
	walkers.clear()
	for spot in [Vector2(840, 220), Vector2(150, 100)]:
		var walker: ResourcePickup = world._create_pickup(ResourcePickup.ResourceType.FLOWER_SEED)
		world.add_child(walker)
		walker.global_position = spot
		walking.start(walker)
		walkers.append(walker)
	await physics_frame
	world._on_lightning_struck(lightning_tree)
	_check(walking._walkers[walkers[0]].state == Walker.State.FLEEING and walking._walkers[walkers[1]].state != Walker.State.FLEEING, "a strike startles nearby walking seeds, not distant ones")
	var escape_start: Vector2 = walkers[0].global_position
	for index in range(120):
		walking._physics_process(0.1)
		if walking._walkers[walkers[0]].state != Walker.State.FLEEING:
			break
	_check(walking._walkers[walkers[0]].state != Walker.State.FLEEING and walkers[0].global_position.distance_to(escape_start) > 20.0, "a startled seed runs away and resumes its journey")
	var teaser: Node2D = world._lanternwings.add_storm(walkers[1].global_position + Vector2(40, 0), [[1, 2, 3, 4], [2, 3, 4, 5], [3, 4, 5, 6]])
	teaser._zap_wait = 0.0
	_check(teaser.zap_ready(), "a Drizzelknot is ready for a little bolt now and then")
	world._lanternwings._clouds.zap_seed(teaser)
	_check(teaser._bolt_left > 0.0 and walking._walkers[walkers[1]].state == Walker.State.FLEEING, "its bolt makes a walking seed below it run off")
	_check(is_instance_valid(walkers[1]) and not walkers[1].is_queued_for_deletion() and not teaser.zap_ready(), "the seed is never lost, and the bolt waits before the next one")
	world._lanternwings.storms.erase(teaser)
	teaser.queue_free()
	world._on_seed_fairy_entered_pickup(walkers[0])
	_check(walkers[0].is_queued_for_deletion(), "a startled seed remains collectible")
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
	_check(trees[-1].lake_framed() and not pine_sprite.visible and pine_sprite.material == null, "foreground pine becomes an opaque shoreline form")
	_check(pine_sprite.texture == pine_texture and pine_sprite.scale == pine_scale and pine_sprite.position == pine_position, "framing does not alter the original pine artwork or growth")
	var ray_source: SanctuaryTree = forest._ray_tree
	_check(ray_source != null and not ray_source.lake_framed(), "one background or side tree is selected as the sunray source")
	forest._process(0.6)
	_check(forest._ray_tree == ray_source, "sunrays keep the same source while the forest is unchanged")
	for spot: Vector2 in [Vector2(220, 200), Vector2(290, 200)]:
		world.fairy.global_position = spot + Vector2(0, 60)
		world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
		world._try_plant(spot, ResourcePickup.ResourceType.FLOWER_SEED)
		world._advance_lifecycles(world.growth_duration)
	var dry: Array[SacredPlant] = world._web.grown_flowers()
	_check(dry.size() == 2, "the garden has two dry flower patches away from the pond")
	var storm: Node2D = world._lanternwings.add_storm(Vector2(265, 190), [[1, 2, 3, 4], [2, 3, 4, 5], [3, 4, 5, 6]])
	storm._whim.seed = 31
	_check(forest.sunlight_on(storm.cloud_spots()) == 0.0, "the Drizzelknot begins outside the sunrays")
	var rainbow_time := 0.0
	var longest_rainbow := 0.0
	for step in range(1800):
		world._lanternwings._physics_process(0.1)
		var above_water: bool = storm.body_position().distance_to(forest.global_position) < 110.0
		rainbow_time = rainbow_time + 0.1 if above_water and storm.sunlight > 0.0 and storm._rainbow > 0.2 else 0.0
		longest_rainbow = maxf(longest_rainbow, rainbow_time)
	_check(longest_rainbow >= 7.0, "even with dry flowers nearby, the Drizzelknot visits the pond and lingers in a sunbeam long enough for a rainbow")
	_check(dry.any(func(plant: SacredPlant) -> bool: return plant.drizzled_left > 0.0), "the Drizzelknot still visits a flower between pond detours")
	storm.queue_free()
	world._lanternwings.storms.clear()
	trees[-1].position = Vector2(100, 500)
	forest._process(0.6)
	_check(not trees[-1].lake_framed() and pine_sprite.visible and pine_sprite.texture == pine_texture, "moving a pine away restores its original appearance")
	trees[-1].position = Vector2(608, 500)
	forest._process(0.6)
	_check(trees[-1].lake_framed() and trees[-1].is_drawn_at(trees[-1].global_position), "the transformed pine remains selectable at its roots")
	trees[-1].position = Vector2(608, 425)
	forest._process(0.6)
	var frame_rect: Rect2 = trees[-1]._lake_frame._art_placement()
	_check(trees[-1].lake_framed() and frame_rect.size.y > 0.0 and is_zero_approx(frame_rect.end.y), "shoreline artwork remains visible and anchored at the trunk beside the water")
	trees[-1].position = Vector2(608, 500)
	forest._process(0.6)
	var sapling: SanctuaryTree = load("res://tree.tscn").instantiate()
	sapling.is_mature = false
	sapling.position = Vector2(515, 500)
	world.add_child(sapling)
	var sapling_sprite: Sprite2D = sapling.get_node("TreeSprite")
	sapling_sprite.scale = Vector2(0.15, 0.15)
	sapling_sprite.position = Vector2(0, -30)
	forest._process(0.6)
	_check(not sapling.lake_framed(), "a small sapling keeps its usual form before it overlaps water")
	sapling_sprite.scale = Vector2(0.6, 0.6)
	sapling_sprite.position = Vector2(0, -120)
	forest._process(0.6)
	_check(sapling.lake_framed() and not sapling_sprite.visible, "a growing broadleaf changes form when it would cover the water")
	sapling.awaken()
	_check(not sapling.is_awake, "a young tree cannot be awakened by the visual change")
	sapling.queue_free()
	_check(forest._deer_visibility() > 0.9 and forest._bird_visibility() > 0.5, "woodland wildlife is visible in a developed forest")
	trees[2].queue_free()
	trees[3].queue_free()
	await process_frame
	forest._time = 2.4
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
