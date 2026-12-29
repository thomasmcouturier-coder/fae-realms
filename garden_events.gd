extends RefCounted

var world: GardenClearing


func _init(clearing: GardenClearing) -> void:
	world = clearing


func connect_signals() -> void:
	world._lanternwings.storm_hatched.connect(func() -> void: world.get_tree().create_timer(world.ENDING_DELAY).timeout.connect(world._ending.show_moment))
	world._web.pond = world.pond
	world._web.fairy = world.fairy
	world._web.thread_formed.connect(world._on_thread_formed)
	world._web.sigil_formed.connect(world._rewards.sigil_formed)
	world._web.pond_encircled.connect(world._on_pond_encircled)
	world._web.pond_ring_removed.connect(world._pond_life.sleep)
	world._web.pond_light_changed.connect(world._on_pond_light_changed)
	world._pond_life.web = world._web
	world._pond_life.mirrored_area = world.planting_bounds
	world._walking_seeds.clearing = world
	world._walking_seeds.store = world._seed_store
	world._walking_seeds.delivered.connect(world._on_walking_seed_delivered)
	world._weather.storm_gathering.connect(func() -> void: world._message.text = "The sky grows dark. A storm is gathering.")
	world._weather.storm_started.connect(world._on_storm_started)
	world._weather.lightning_struck.connect(world._on_lightning_struck)
	world._weather.storm_ended.connect(world._walking_seeds.storm_passed)
	world._weather.ring_struck.connect(world._rewards.ring_struck)
	world._lanternwings.clearing = world
	world._weather.lanternwings = world._lanternwings
	world._weather.storm_started.connect(world._lanternwings.storm_started)
	world._weather.storm_ended.connect(world._rewards.gather_dew)
	world._weather.cocoon_struck.connect(world._lanternwings.wake)
	world._lanternwings.cocoon_spun.connect(func() -> void: world._message.text = "Three lanternwings wrap themselves in silk. Something peeps out. The next storm will wake it.")
	world._lanternwings.storm_hatched.connect(func() -> void: world._message.text = "The storm wakes the cocoon, and a very small storm climbs out of it!")
	world._walking_seeds.ring_formed.connect(func(_ring: Node2D) -> void: world._message.text = "Three seeds tread a ring around the flower. They seem to be waiting for the sky.")
	world._walking_seeds.gods_answered.connect(world._rewards.ring_answered)
	world._walking_seeds.altar_spacing_blocked.connect(func(_flower: SacredPlant) -> void: world._message.text = "This place is too close to another altar. The seeds continue to the store.")


func thread_formed(flower: SacredPlant) -> void:
	world._message.text = "A thread of light links your flowers."
	for other in world._web.neighbours_of(flower):
		if flower.shares_color_with(other):
			world._message.text = "Different flowers link, and begin to share their colours."
			return


func storm_started() -> void:
	if world.get_tree().get_nodes_in_group("awake_trees").is_empty():
		world._message.text = "Rain falls, and young plants grow faster. The trees are still asleep."
	else:
		world._message.text = "Rain falls, and young plants grow faster. The awake trees reach for the sky."


func lightning_struck(tree: SanctuaryTree) -> void:
	world._walking_seeds.startle(tree.global_position)
	if not world._pine_revealed:
		world._pine_revealed = true
		world._pending_rewards.append([ResourcePickup.ResourceType.PINE_SAPLING, tree.global_position])
		world._message.text = "Lightning stirs a pine sapling among the roots."
		return
	for node in world.get_children():
		if node is SacredPlant and node.is_mature and node.global_position.distance_to(tree.global_position) <= tree.shade_radius and not world._web._crosses_water(tree.global_position, node.global_position):
			world._message.text = "Lightning settles in the tree. Its charge flows to your flowers, and something stirs among the roots."
			return
	world._message.text = "Lightning settles in the tree. Something stirs among the roots. Flowers in its shade could share the charge."


func pond_encircled() -> void:
	world._pond_life.wake(world._web.pond_warmth())
	world._message.text = "The pond wakes, reflects %s and sends moisture along its flower links." % world._pond_life.sky_name()
	if not world.seeds_walk:
		world._wake_walking_seeds()
		world._message.text = "The pond wakes, and all around the garden your flower seeds grow little legs!"


func wake_walking_seeds() -> void:
	world.seeds_walk = true
	for lifecycle in world._lifecycles:
		for pickup: ResourcePickup in lifecycle.drops:
			if lifecycle.plant is SacredPlant and is_instance_valid(pickup) and not pickup.is_queued_for_deletion() and not pickup.walking and pickup.get_parent() == world:
				world._walking_seeds.start(pickup)


func pond_light_changed(warmth: float) -> void:
	var before := world._pond_life.sky_name()
	world._pond_life.warmth = warmth
	if world._pond_life.is_awake and world._pond_life.sky_name() != before:
		world._message.text = "Your flowers change the sky in the pond. It turns into %s." % world._pond_life.sky_name()
