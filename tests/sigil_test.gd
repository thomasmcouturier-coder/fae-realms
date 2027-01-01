extends SceneTree

var failures: Array[String] = []
var world: Node
var web: LightWeb


func _initialize() -> void:
	create_timer(40.0).timeout.connect(_on_timeout)
	call_deferred("_run")


func _on_timeout() -> void:
	push_error("Sigil test timed out.")
	quit(1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)


func _reset() -> void:
	if world != null:
		world.queue_free()
		await process_frame
	world = load("res://tests/legacy/clearing_v1.tscn").instantiate()
	root.add_child(world)
	web = world.get_node("LightWeb")
	await process_frame
	await physics_frame


func _grow(spot: Vector2, type := ResourcePickup.ResourceType.FLOWER_SEED) -> SacredPlant:
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
	world.inventory.set_count(ResourcePickup.ResourceType.MOON_SEED, 1 if type == ResourcePickup.ResourceType.MOON_SEED else 0)
	world.inventory.set_count(ResourcePickup.ResourceType.WOODLAND_SEED, 1 if type == ResourcePickup.ResourceType.WOODLAND_SEED else 0)
	world.get_node("Fairy").global_position = spot + Vector2(0, 60)
	await physics_frame
	await physics_frame
	var before: int = world._placements.size()
	world._try_plant(spot, type)
	_check(world._placements.size() == before + 1, "can plant at %s: %s" % [spot, world._message.text])
	if world._placements.size() == before:
		return null
	for state in world._lifecycles:
		state.drop_timer = 100000.0
	world._advance_lifecycles(world.growth_duration)
	return world._placements[-1]


func _test_pond_nexus(ring: Array) -> void:
	await _reset()
	var tree: SanctuaryTree = world.get_node("Tree")
	tree.global_position = Vector2(490, 155)
	for spot in ring:
		await _grow(spot, ResourcePickup.ResourceType.MOON_SEED)
	var loop := web.loops[0]
	await _grow(Vector2(610, 530), ResourcePickup.ResourceType.MOON_SEED)
	var branch := await _grow(Vector2(300, 260))
	var source: SacredPlant = world._placements[0]
	var slot := loop.members.find(source)
	var old_links := web.linked_members(source).duplicate()
	var old_warmth := web.pond_warmth()
	var moss: Array = web._ground._tufts[loop].map(func(tuft) -> Vector2: return tuft.spot)
	var events := []
	web.pond_encircled.connect(func(_members: Array[LightMember]) -> void: events.append("wake"))
	web.pond_ring_removed.connect(func() -> void: events.append("sleep"))
	loop.age = 20.0
	var nexus = world._walking_seeds.add_ring(source, 3, 3)
	nexus.arches = 3
	world._rewards.ring_struck(nexus)
	_check(nexus.nexus_open and nexus.flower == null, "the gateway absorbs its moonbell")
	_check(events.is_empty() and web.pond_is_encircled and world._pond_life.is_awake, "a nexus neither sleeps nor reawakens the pond")
	_check(loop.members[slot] == nexus and loop in web.loops and loop.age == 20.0, "the nexus takes the same place without restarting the loop")
	_check(web.linked_members(nexus) == old_links and web.neighbours_of(branch).is_empty(), "all old links conduct but the gateway is not a petal neighbour")
	_check(is_equal_approx(old_warmth, web.pond_warmth()), "the reflected sky keeps the moonbell's influence")
	tree.awaken()
	tree.charge = 1.0
	web.spread_charge()
	web.spread_water()
	_check(is_equal_approx(branch.water, web.pond_carried), "the nexus waters the branch outside the ring")
	_check(is_equal_approx(branch.charge, web.charge_carried ** 2), "charge flows through the nexus to the branch")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	_check(GardenSave.valid(saved), "a nexus in an adapted pond ring is saveable")
	var broken := saved.duplicate(true)
	broken.web.nexus_ring = 999
	_check(not GardenSave.valid(broken), "a missing nexus cannot enter the web")
	broken = saved.duplicate(true)
	broken.web.erase("nexus_ring")
	_check(not GardenSave.valid(broken), "a web cannot refer past the plants without a nexus")
	await _reset()
	_check(world.restore_garden(saved), "a nexus and the pond ring reopen together")
	nexus = world._walking_seeds.rings()[0]
	loop = web.loops.filter(func(item: LightWeb.LightLoop) -> bool: return not item.is_sigil)[0]
	_check(loop.members[slot] == nexus and is_equal_approx(web.pond_warmth(), old_warmth), "the restored nexus keeps its slot and sky")
	_check(web._ground._tufts[loop].map(func(tuft) -> Vector2: return tuft.spot) == moss, "the nexus preserves adapted moss positions")
	web.spread_water()
	web.spread_charge()
	branch = world._placements.back()
	_check(is_equal_approx(branch.water, web.pond_carried) and branch.charge > 0.0, "the restored nexus still conducts")
	var newcomer := await _grow(Vector2(250, 410))
	_check(nexus not in web.linked_members(newcomer), "a new flower cannot make a fresh link to the nexus")
	world.fairy.global_position = nexus.global_position
	var edge: Vector2 = nexus.global_position + Vector2(40, 0)
	world._try_remove_plant(edge)
	world._try_remove_plant(edge)
	_check(not web.pond_is_encircled and not world._pond_life.is_awake, "dismantling the only route opens the pond ring")
	var removed: Dictionary = world.capture_garden()
	_check(not removed.web.has("nexus_ring") and GardenSave.valid(removed), "an immediate save has no stale gateway links")


func _run() -> void:
	const MOON := ResourcePickup.ResourceType.MOON_SEED
	const DEW := ResourcePickup.ResourceType.TWILIGHT_DEW
	const WOODLAND := ResourcePickup.ResourceType.WOODLAND_SEED

	await _reset()
	await _grow(Vector2(200, 100))
	_check(web.threads.is_empty() and not web.hint_is_active(), "one flower has no thread or hint")
	var second := await _grow(Vector2(300, 120))
	_check(web.threads.size() == 1 and web.hint_is_active(), "two nearby flowers link and hint")
	_check(second.borrowed_amount == 0.0 and world._placements[0].borrowed_amount == 0.0, "same-kind neighbours keep their colours")
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
	world._try_plant(Vector2(240, 180), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(not web.hint_is_active(), "hint rests while a fitting flower grows")
	_check(web.loops.is_empty(), "a growing flower does not complete a sigil")
	world._advance_lifecycles(world.growth_duration)
	_check(web.loops.size() == 1 and web.loops[0].is_sigil, "an irregular triangle becomes a sigil")
	_check(not world._moonbell_button.visible, "moonbells stay hidden until discovered")
	world.get_node("Fairy").global_position = Vector2(100, 400)
	await physics_frame
	await physics_frame
	await physics_frame
	var gifts := []
	for pickup in get_nodes_in_group("resource_pickups"):
		if pickup.resource_type == MOON:
			gifts.append(pickup)
	_check(gifts.size() == 1, "a sigil leaves exactly one moonbell seed")
	if gifts.size() == 1:
		world.inventory.set_count(ResourcePickup.ResourceType.MOON_SEED, 0)
		gifts[0]._on_body_entered(world.get_node("Fairy"))
		_check(world.inventory.count(ResourcePickup.ResourceType.MOON_SEED) == 1 and world._moonbell_button.visible, "collecting it reveals the moonbell")
	await _grow(Vector2(330, 200))
	_check(web.loops.size() == 1, "flowers in a sigil are not reused for another")
	second.queue_free()
	await process_frame
	await process_frame
	_check(web.loops.is_empty(), "removing a flower opens the sigil")

	await _reset()
	var first := await _grow(Vector2(200, 100))
	var first_state = world._lifecycles[-1]
	world.max_drops_per_plant = 3
	for count in range(2):
		first_state.drop_timer = 0.01
		world._advance_lifecycles(0.02)
	_check(first_state.drops.size() == 2, "an unsettled flower scatters seeds")
	world.max_drops_per_plant = 1
	await _grow(Vector2(300, 120))
	await _grow(Vector2(240, 180))
	world.get_node("Fairy").global_position = Vector2(100, 400)
	world._advance_lifecycles(0.02)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 2 and first_state.drops.is_empty(), "settling gathers loose seeds without losing any")
	_check(web._ground.tuft_count(web.loops[0]) > 0, "moss grows in a settled grove")
	for count in range(3):
		first_state.drop_timer = 0.01
		world._advance_lifecycles(0.02)
	_check(first_state.drops.size() == 1 and first.is_ancestor_of(first_state.drops[0]), "a settled flower holds only one ripe seed")
	first_state.drop_timer = 100000.0
	world.get_node("Fairy").global_position = first.global_position
	for count in range(3):
		await physics_frame
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 3, "walking up to the flower collects its ripe seed once")
	world._advance_lifecycles(0.02)
	first_state.drop_timer = 0.01
	world._advance_lifecycles(0.02)
	_check(first_state.drops.size() == 1, "another seed ripens after collecting")

	await _reset()
	await _grow(Vector2(150, 100))
	await _grow(Vector2(300, 100))
	_check(web.threads.is_empty(), "flowers beyond reach do not link")
	await _grow(Vector2(225, 103))
	_check(web.threads.size() == 2 and web.loops.is_empty(), "a line of flowers is not a sigil")
	var bell := await _grow(Vector2(225, 180), MOON)
	_check(web.neighbours_of(bell).size() == 3 and web.loops.size() == 1, "different kinds link and form a mixed sigil")
	_check(world._pending_rewards.size() == 1 and world._pending_rewards[0][0] == DEW, "a mixed sigil leaves one drop of dew")
	world.get_node("Fairy").global_position = Vector2(100, 400)
	for count in range(3):
		await physics_frame
	var dew := get_nodes_in_group("resource_pickups").filter(func(pickup: Node) -> bool: return pickup.resource_type == DEW)
	_check(dew.size() == 1, "the dew appears in the grove")
	dew[0]._on_body_entered(world.get_node("Fairy"))
	_check(world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 1 and world._dew_button.visible, "collecting dew reveals it")
	_check(bell.borrowed_amount > 0.0 and web.neighbours_of(bell)[0].borrowed_amount > 0.0, "linked kinds share colour")

	await _reset()
	var woodland := await _grow(Vector2(200, 100), WOODLAND)
	var moon := await _grow(Vector2(300, 100), MOON)
	var woodland_mask := woodland.petal_mask.get_image()
	var moon_mask := moon.petal_mask.get_image()
	_check(woodland_mask.get_pixel(100, 35).a > 0.3 and woodland_mask.get_pixel(40, 180).a < 0.01, "woodland colour mask reaches petals but not leaves")
	_check(woodland_mask.get_pixel(101, 62).a < 0.01, "woodland colour mask protects the flower centre")
	_check(moon_mask.get_pixel(122, 60).a > 0.3 and moon_mask.get_pixel(30, 180).a < 0.01, "moonbell colour mask reaches petals but not leaves")
	_check(web.neighbours_of(woodland).has(moon), "woodland and moonbell still link")
	_check(woodland.borrowed_amount == 0.0 and moon.borrowed_amount == 0.0, "incompatible flowers retain their colours")
	_check(woodland._company_scale > 1.0 and moon._company_scale > 1.0, "incompatible flowers still grow with company")
	_check(not "share their colours" in world._message.text, "incompatible flowers do not claim to share colours")
	var red := await _grow(Vector2(210, 180))
	var red_mask := red.petal_mask.get_image()
	_check(red_mask.get_pixel(80, 30).a > 0.3 and red_mask.get_pixel(30, 190).a < 0.01 and red_mask.get_pixel(80, 67).a < 0.01, "red flower colour mask protects its stem, leaves and centre")
	_check(web.loops.size() == 1 and world._pending_rewards.size() == 1 and world._pending_rewards[0][0] == DEW, "incompatible colours can still form a mixed sigil")
	_check(woodland.borrowed_amount > 0.0 and moon.borrowed_amount > 0.0 and red.borrowed_amount > 0.0, "both compatible pairs share colour")
	_check(red._borrowed_color.is_equal_approx(woodland.shared_petal_color), "nearest compatible neighbour influences colour")
	var saved_garden: Dictionary = world.capture_garden()
	await _reset()
	_check(world.restore_garden(saved_garden), "garden with mixed flowers restores")
	woodland = world._placements[0]
	moon = world._placements[1]
	red = world._placements[2]
	_check(woodland.borrowed_amount > 0.0 and moon.borrowed_amount > 0.0 and red._borrowed_color.is_equal_approx(woodland.shared_petal_color), "colour relationships restore from saved links")
	red.color_partners.erase(MOON)
	web._update_company()
	_check(moon.borrowed_amount == 0.0, "colour sharing requires mutual compatibility")
	red.queue_free()
	await process_frame
	await process_frame
	_check(woodland.borrowed_amount == 0.0 and moon.borrowed_amount == 0.0, "colour influence stops when the compatible flower is removed")

	await _reset()
	await _grow(Vector2(150, 100))
	await _grow(Vector2(330, 100), MOON)
	_check(web.threads.is_empty(), "a mixed link uses the shorter reach")

	await _reset()
	await _grow(Vector2(200, 100))
	await _grow(Vector2(250, 190), MOON)
	await _grow(Vector2(300, 110), MOON)
	_check(web.loops.size() == 1, "moonbells and a flower share a sigil")

	await _reset()
	await _grow(Vector2(200, 100))
	await _grow(Vector2(300, 100))
	await _grow(Vector2(250, 20), MOON)
	_check(web.loops.size() == 1, "a moonbell can complete a triangle")

	await _reset()
	await _grow(Vector2(608, 270), MOON)
	await _grow(Vector2(608, 455), MOON)
	_check(web.threads.is_empty(), "threads do not cross water")

	await _reset()
	for spot in [Vector2(150, 80), Vector2(350, 80), Vector2(250, 150)]:
		await _grow(spot, MOON)
	_check(web.loops.size() == 1 and world._pending_rewards.is_empty(), "a moonbell sigil glows without a seed gift")
	_check(not world._pond_life.is_awake, "a loop beside the pond does not wake it")

	await _reset()
	var ring := [Vector2(350, 370), Vector2(490, 255), Vector2(712, 250), Vector2(858, 385), Vector2(735, 480), Vector2(505, 472)]
	for index in range(ring.size()):
		_check(not world._pond_life.is_awake, "an open ring leaves the pond asleep")
		await _grow(ring[index], MOON)
	_check(world._pond_life.is_awake, "an irregular closed ring wakes the pond")
	_check(world._pond_life.warmth == 0.0 and world._pond_life.starlight() == 1.0, "moonbells bring a starry night to the pond")
	_check(web.loops.size() == 1 and web.loops[0].members.size() == 6, "light follows all six ring flowers")
	var shore_moss := 0
	var wet_moss := 0
	for tuft in web._ground._tufts[web.loops[0]]:
		if web._crosses_water(tuft.spot, tuft.spot + Vector2(1, 0)):
			wet_moss += 1
		if tuft.spot.distance_to(Vector2(608, 285)) < 20.0:
			shore_moss += 1
	_check(shore_moss > 0 and wet_moss == 0, "moss reaches the shore but not the water")
	var waterside := await _grow(Vector2(300, 260))
	var one_red: float = world._pond_life.warmth
	_check(one_red > 0.0 and one_red < 1.0 / 7.0, "a flower linked to the ring warms the sky a little less than one in it")
	var farther := await _grow(Vector2(200, 200))
	var isolated := await _grow(Vector2(100, 60))
	var warmth_with_farther: float = world._pond_life.warmth
	_check(warmth_with_farther > one_red, "another connected flower influences the sky")
	web.rain = 0.0
	web.spread_water()
	_check(is_equal_approx(waterside.water, web.pond_carried), "water reaches a linked flower and weakens along the thread")
	_check(is_equal_approx(farther.water, web.pond_carried * web.pond_carried), "water reaches a flower two links away")
	_check(isolated.water == 0.0, "an unconnected flower stays dry without rain")
	world._on_observe_button_pressed()
	world._try_plant(waterside.global_position, world.OBSERVE)
	_check("watered by the pond" in world._message.text and "not carrying tree energy" in world._message.text, "observing a watered flower explains its source")
	world._try_plant(isolated.global_position, world.OBSERVE)
	_check("dry" in world._message.text, "observing an isolated flower explains that it is dry")
	world._try_plant(world.pond.global_position, world.OBSERVE)
	_check("pond is awake" in world._message.text and "no new pond" in world._message.text, "observing the pond explains its moisture")
	world._weather.rain = 0.7
	world._physics_process(0.0)
	web.spread_water()
	_check(is_equal_approx(isolated.water, 0.7) and waterside.water > isolated.water, "rain waters isolated flowers without weakening pond water")
	world._observe(isolated.global_position)
	_check("watered by rain" in world._message.text, "observing a flower distinguishes rain from pond water")
	world._weather.rain = 0.0
	world._physics_process(0.0)
	web.spread_water()
	_check(isolated.water == 0.0 and waterside.water > 0.0, "pond water remains after rain stops")
	world.get_node("Fairy").global_position = waterside.global_position + Vector2(0, 60)
	world._try_plant(waterside.global_position, world.REMOVE_PLANT)
	web.spread_water()
	_check(web.pond_is_encircled and farther.water == 0.0, "removing a connecting flower cuts off its branch without closing the pond")
	world._pond_life.moon_phase = 0.25
	world._pond_life._process(world._pond_life.moon_cycle_duration * 0.25)
	_check(is_equal_approx(world._pond_life.moon_phase, 0.5), "the reflected moon advances through its phases")
	world._pond_life.cloud_cover = 1.0
	_check(world._pond_life.starlight() < 0.5, "storm clouds hide the stars")

	world._on_remove_button_pressed()
	var ring_flower: SacredPlant = world._placements[1]
	world.get_node("Fairy").global_position = Vector2(100, 100)
	world._try_plant(ring[0], world.REMOVE_PLANT)
	_check(world._pond_life.is_awake, "a distant plant is not removed")
	world.get_node("Fairy").global_position = ring[0] + Vector2(0, 100)
	var seeds_before: int = world.inventory.count(ResourcePickup.ResourceType.MOON_SEED)
	world._try_plant(ring[0], world.REMOVE_PLANT)
	_check(world.inventory.count(ResourcePickup.ResourceType.MOON_SEED) == seeds_before + 1, "removal returns the moonbell seed")
	_check(not web.pond_is_encircled and not world._pond_life.is_awake, "opening the pond ring puts it to sleep")
	web.rain = 0.0
	web.spread_water()
	_check(ring_flower.water == 0.0, "breaking the pond ring stops its water")
	var open_garden: Dictionary = world.capture_garden()
	await _reset()
	_check(world.restore_garden(open_garden), "an opened ring can be restored")
	_check(not world._pond_life.is_awake and not web.pond_is_encircled, "the pond stays asleep after restoring")
	await physics_frame
	await _grow(ring[0], MOON)
	_check(world._pond_life.is_awake and web.pond_is_encircled, "closing the ring wakes the pond again")
	world._pond_life.sleep()
	world._pond_life.wake(0.0)
	await create_timer(3.7).timeout
	for index in range(world._pond_life._lilies.size()):
		_check(world._pond_life._lilies[index].scale.is_equal_approx(world._pond_life._lily_scales[index]), "lilies finish growing after a quick sleep and wake")

	await _reset()
	var removed := await _grow(Vector2(200, 100))
	await _grow(Vector2(300, 120))
	await _grow(Vector2(240, 180))
	var state = world._lifecycles.filter(func(item) -> bool: return item.plant == removed)[0]
	state.drop_timer = 0.01
	world._advance_lifecycles(0.02)
	_check(state.drops.size() == 1 and removed.is_ancestor_of(state.drops[0]), "a ripe seed is ready before removal")
	world.get_node("Fairy").global_position = removed.global_position + Vector2(0, 60)
	var flowers_before: int = world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED)
	world._try_plant(removed.global_position, world.REMOVE_PLANT)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == flowers_before + 2, "removal returns both plant and ripe seed")
	_check(web.loops.is_empty() and web.threads.size() == 1, "removal opens the sigil and removes its threads")
	world._try_plant(Vector2(200, 100), world.REMOVE_PLANT)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == flowers_before + 2, "removing the same spot twice cannot duplicate seeds")

	await _reset()
	var scattering := await _grow(Vector2(200, 100))
	var scattering_state = world._lifecycles.filter(func(item) -> bool: return item.plant == scattering)[0]
	scattering_state.drop_timer = 0.01
	world._advance_lifecycles(0.02)
	_check(scattering_state.drops.size() == 1, "an unsettled flower has a loose seed")
	world.get_node("Fairy").global_position = scattering.global_position + Vector2(0, 60)
	world._try_plant(scattering.global_position, world.REMOVE_PLANT)
	var loose_garden: Dictionary = world.capture_garden()
	_check(loose_garden["pickups"].any(func(item: Dictionary) -> bool: return item["plant"] == -1), "a loose seed remains after its plant is removed")
	await _reset()
	_check(world.restore_garden(loose_garden), "a loose seed from a removed plant can be restored")
	await process_frame
	_check(world.capture_garden()["pickups"].any(func(item: Dictionary) -> bool: return item["plant"] == -1), "the loose seed survives reopening")

	await _reset()
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
	world.get_node("Fairy").global_position = Vector2(200, 160)
	await physics_frame
	world._try_plant(Vector2(200, 100), ResourcePickup.ResourceType.FLOWER_SEED)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 0, "planting a young flower consumes its seed")
	web.rain = 0.6
	web.spread_water()
	_check(is_equal_approx(world._placements[-1].water, 0.6), "rain also waters growing flowers")
	world._try_plant(Vector2(200, 100), world.REMOVE_PLANT)
	_check(world.inventory.count(ResourcePickup.ResourceType.FLOWER_SEED) == 1 and world._placements.is_empty(), "a young flower can be removed for its seed")

	await _reset()
	var original_tree: SanctuaryTree = world.get_node("Tree")
	world.get_node("Fairy").global_position = original_tree.global_position + Vector2(0, 100)
	world._try_plant(original_tree.global_position, world.REMOVE_PLANT)
	_check(not original_tree.is_queued_for_deletion() and world.inventory.count(ResourcePickup.ResourceType.TREE_SAPLING) == 0, "one click does not remove a grown tree")
	world._try_plant(original_tree.global_position, world.REMOVE_PLANT)
	_check(world.inventory.count(ResourcePickup.ResourceType.TREE_SAPLING) == 1, "the original tree returns a sapling")
	var no_tree: Dictionary = world.capture_garden()
	await _reset()
	_check(world.restore_garden(no_tree), "a garden without its original tree can be restored")
	await process_frame
	_check(world.get_node_or_null("Tree") == null, "the original tree does not return on reload")

	await _reset()
	for spot in ring.slice(0, 5):
		await _grow(spot, MOON)
	await _grow(Vector2(610, 485))
	await _grow(ring[5], MOON)
	_check(world._pond_life.warmth > 0.0 and world._pond_life.warmth < 0.5, "one red flower in a moonbell ring brings the first hint of dawn")

	await _reset()
	var mixed_ring := [Vector2(400, 300), Vector2(490, 255), Vector2(600, 240), Vector2(712, 250), Vector2(800, 300), Vector2(850, 385), Vector2(790, 460), Vector2(680, 485), Vector2(560, 480), Vector2(450, 455), Vector2(370, 385)]
	for index in range(mixed_ring.size()):
		await _grow(mixed_ring[index], MOON if index % 2 == 1 else ResourcePickup.ResourceType.FLOWER_SEED)
	_check(is_equal_approx(world._pond_life.warmth, 6.0 / 11.0), "every flower in a mixed ring counts, even beside longer threads")

	await _reset()
	for spot in ring:
		await _grow(spot, MOON)
	var pond_loop: LightWeb.LightLoop = web.loops.filter(func(loop: LightWeb.LightLoop) -> bool: return not loop.is_sigil)[0]
	pond_loop.age = 20.0
	var old_members := pond_loop.members.duplicate()
	var old_tufts: Array = web._ground._tufts[pond_loop].duplicate()
	var wake_events := [0]
	web.pond_encircled.connect(func(_members: Array[LightMember]) -> void: wake_events[0] += 1)
	var adopted := await _grow(Vector2(610, 530), MOON)
	_check(pond_loop.members.has(adopted) and pond_loop.members.size() == old_members.size() + 1, "a nearby flower joins an existing pond ring")
	_check(old_members.all(func(member: SacredPlant) -> bool: return member in pond_loop.members), "adapting a ring preserves its existing members")
	_check(pond_loop.age >= 20.0 and wake_events[0] == 0 and world._pond_life.is_awake, "ring adaptation does not restart or reawaken the pond")
	_check(world._pending_rewards.is_empty(), "ring adaptation does not repeat a discovery reward")
	_check(old_tufts.any(func(tuft) -> bool: return tuft in web._ground._tufts[pond_loop]), "ring adaptation preserves established moss")
	web.spread_water()
	_check(is_equal_approx(adopted.water, 1.0), "an adopted flower receives full pond moisture")
	var another := await _grow(Vector2(410, 290), MOON)
	_check(pond_loop.members.has(another) and pond_loop.members.size() == old_members.size() + 2, "another edge can adapt without rebuilding the ring")
	var adapted_tufts: Array = web._ground._tufts[pond_loop].map(func(tuft) -> Vector2: return tuft.spot)
	var adapted_garden: Dictionary = JSON.parse_string(JSON.stringify(world.capture_garden()))
	var ring_save: Dictionary = adapted_garden["web"]["loops"].filter(func(entry: Dictionary) -> bool: return not entry["is_sigil"])[0]
	var damaged_history: Array = ring_save["grove_history"].duplicate(true)
	damaged_history[-1][0] = -1
	var saved_nodes: Array[Node2D] = []
	for lifecycle in world._lifecycles:
		saved_nodes.append(lifecycle.plant)
	_check(not web._valid_grove_history(damaged_history, pond_loop.members, saved_nodes), "damaged ring history is rejected")
	await _reset()
	_check(world.restore_garden(adapted_garden), "an adapted ring can be restored")
	pond_loop = web.loops.filter(func(loop: LightWeb.LightLoop) -> bool: return not loop.is_sigil)[0]
	_check(pond_loop.members.size() == old_members.size() + 2, "adopted flowers remain ring members after loading")
	var restored_tufts: Array = web._ground._tufts[pond_loop].map(func(tuft) -> Vector2: return tuft.spot)
	_check(restored_tufts == adapted_tufts, "the adapted ring keeps its moss arrangement after loading")
	adopted = world._placements[-1]
	adopted.queue_free()
	await process_frame
	await process_frame
	_check(web.pond_is_encircled and world._pond_life.is_awake, "removing an adopted flower leaves the original ring intact")

	await _test_pond_nexus(ring)
	await _reset()
	var weather: Weather = world._weather
	var tree: SanctuaryTree = world.get_node("Tree")
	var near := await _grow(Vector2(900, 390))
	var linked := await _grow(Vector2(1010, 460))
	var chain_second := await _grow(Vector2(1110, 540))
	var chain_third := await _grow(Vector2(1130, 620))
	var chain_fourth := await _grow(Vector2(995, 635))
	var alone := await _grow(Vector2(200, 100))
	weather._start_phase(Weather.Phase.STORM)
	weather.advance(6.0)
	_check(not tree._is_filling, "lightning leaves a sleeping tree alone")
	world.inventory.set_count(ResourcePickup.ResourceType.TWILIGHT_DEW, 1)
	world._try_plant(Vector2(966, 150), DEW)
	_check(not tree.is_awake and world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 1, "a distant tree does not use up dew")
	world.get_node("Fairy").global_position = Vector2(966, 360)
	world._try_plant(Vector2(500, 100), DEW)
	_check(world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 1, "dew on empty ground is not used up")
	world._try_plant(Vector2(966, 150), DEW)
	_check(tree.is_awake and world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 0, "dew wakes a tree")
	world.inventory.set_count(ResourcePickup.ResourceType.TWILIGHT_DEW, 1)
	world._try_plant(Vector2(966, 150), DEW)
	_check(world.inventory.count(ResourcePickup.ResourceType.TWILIGHT_DEW) == 1, "an awake tree does not use up more dew")
	tree._process(60.0)
	_check(tree.undergrowth.spread == 0.0, "nothing grows around a tree before lightning")
	weather._strike_left = 0.0
	weather.advance(0.01)
	tree._process(2.0)
	web.spread_charge()
	_check(tree.charge > 0.9 and near.charge > 0.9, "lightning charges the tree and a flower in its shade")
	_check(is_equal_approx(linked.charge, near.charge * 0.3), "each link passes on 30 percent of tree charge")
	_check(is_equal_approx(chain_second.charge, linked.charge * 0.3) and is_equal_approx(chain_third.charge, chain_second.charge * 0.3) and chain_fourth.charge == 0.0, "tree charge fades along the chain and stops below the propagation cutoff")
	_check(alone.charge == 0.0, "charge does not reach an unconnected flower")
	world._observe(near.global_position)
	_check("in tree shade" in world._message.text and "carrying tree energy" in world._message.text and not "not carrying tree energy" in world._message.text, "observing a charged flower explains its shade and energy")
	world._observe(tree.global_position + Vector2(0, -180))
	_check("holds lightning" in world._message.text, "observing a charged tree explains its energy")
	tree._process(200.0)
	web.spread_charge()
	_check(tree.charge == 0.0 and near.charge == 0.0 and linked.charge == 0.0 and chain_third.charge == 0.0, "charge runs out")
	const FERN := Undergrowth.Kind.FERN
	const LILY := Undergrowth.Kind.LILY
	_check(tree.undergrowth.spread > 0.0, "growth stays after the charge is gone")
	tree.undergrowth.spread = 1.0
	var lilies := tree.undergrowth.count(LILY)
	_check(lilies > 0 and tree.undergrowth.count(FERN) > 0, "lilies grow near flower light and ferns in the dark")
	_check(tree.undergrowth.vines.size() == 1 and tree.undergrowth.vines[0].is_fed, "each fed flower adds one vine")
	web.remove_flower(near)
	web.spread_charge()
	_check(tree.undergrowth.count(LILY) < lilies and not tree.undergrowth.vines[0].is_fed, "growth responds when a flower is gone")
	weather.rain = 1.0
	world.inventory.set_count(ResourcePickup.ResourceType.FLOWER_SEED, 1)
	world.get_node("Fairy").global_position = Vector2(250, 250)
	await physics_frame
	await physics_frame
	world._try_plant(Vector2(200, 200), ResourcePickup.ResourceType.FLOWER_SEED)
	weather.rain = 1.0
	world._advance_lifecycles(world.growth_duration * 0.55)
	_check(world._placements[-1].is_mature, "rain helps young plants grow faster")
	for step in range(3):
		weather._phase_left = 0.0
		weather.advance(0.01)
	_check(weather.phase == Weather.Phase.GATHERING, "another storm gathers after a calm")

	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("Sigil tests passed.")
		quit(0)
	else:
		print("%d sigil test(s) failed." % failures.size())
		quit(1)
